import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../../models/custom_input.dart';
import '../../models/prompt.dart';
import '../../models/prompt_group.dart';
import '../../models/prompt_version.dart';

typedef ExportImageLoader = Future<Uint8List?> Function(String fileName);

class ExportablePrompt {
  const ExportablePrompt({
    required this.prompt,
    required this.versions,
  });

  final Prompt prompt;
  final List<PromptVersion> versions;
}

class _EmbeddedMedia {
  const _EmbeddedMedia({
    required this.relId,
    required this.mediaPath,
    required this.bytes,
    required this.widthEmu,
    required this.heightEmu,
    required this.docPrId,
    required this.name,
  });

  final String relId;
  final String mediaPath;
  final Uint8List bytes;
  final int widthEmu;
  final int heightEmu;
  final int docPrId;
  final String name;
}

class PromptDocxBuilder {
  const PromptDocxBuilder();

  static const int _emuPerInch = 914400;
  static const int _maxImageWidthEmu = 5 * _emuPerInch; // 5.0 in
  static const int _maxImageHeightEmu = 4 * _emuPerInch; // 4.0 in
  static const int _defaultWidthEmu = 4 * _emuPerInch;
  static const int _defaultHeightEmu = 3 * _emuPerInch;

  static const Map<String, String> _supportedImageExtensions = <String, String>{
    '.png': 'png',
    '.jpg': 'jpeg',
    '.jpeg': 'jpeg',
    '.gif': 'gif',
    '.bmp': 'bmp',
  };

  Future<Uint8List> build({
    required List<ExportablePrompt> prompts,
    required DateTime exportedAt,
    String appName = 'Prompter',
    ExportImageLoader? loadImageBytes,
  }) async {
    final List<_EmbeddedMedia> mediaItems = <_EmbeddedMedia>[];
    final StringBuffer body = StringBuffer();

    // Document header
    body.write(_paragraph(
      '$appName — Prompt Library Export',
      style: 'Title',
      spaceAfter: 80,
    ));
    final String promptCountLabel =
        prompts.length == 1 ? '1 prompt' : '${prompts.length} prompts';
    body.write(_paragraph(
      'Exported on ${_formatDateTime(exportedAt)}  •  $promptCountLabel',
      colorHex: '64748B',
      fontSizeHalfPt: 20,
      spaceAfter: 240,
    ));

    for (int i = 0; i < prompts.length; i++) {
      final ExportablePrompt item = prompts[i];
      final Prompt prompt = item.prompt;
      final String title =
          prompt.title.trim().isEmpty ? 'Untitled Prompt' : prompt.title.trim();

      if (i > 0) {
        body.write(_dividerParagraph());
      }

      // Prompt title
      body.write(_paragraph(
        '${i + 1}. $title',
        style: 'Heading1',
        spaceBefore: i == 0 ? 120 : 200,
        spaceAfter: 80,
      ));

      // Metadata line: groups + dates
      final List<String> metaParts = <String>[];
      if (prompt.groups.isNotEmpty) {
        final String groupNames =
            prompt.groups.map((PromptGroup g) => g.name).join(', ');
        metaParts.add('Groups: $groupNames');
      }
      metaParts.add('Created: ${_formatDateTime(prompt.createdAt)}');
      metaParts.add('Updated: ${_formatDateTime(prompt.updatedAt)}');
      body.write(_paragraph(
        metaParts.join('  |  '),
        colorHex: '64748B',
        fontSizeHalfPt: 18,
        spaceAfter: 120,
      ));

      // Description
      if (prompt.description.trim().isNotEmpty) {
        body.write(_paragraph(
          'Description',
          bold: true,
          colorHex: '334155',
          fontSizeHalfPt: 20,
          spaceAfter: 40,
        ));
        body.write(_multilineParagraph(
          prompt.description.trim(),
          spaceAfter: 140,
        ));
      }

      // Versions
      if (item.versions.isEmpty) {
        body.write(_paragraph(
          'No versions saved for this prompt.',
          italic: true,
          colorHex: '64748B',
          spaceAfter: 120,
        ));
      } else {
        for (final PromptVersion version in item.versions) {
          final String versionLabel =
              version.label.trim().isEmpty ? 'Version ${version.orderIndex + 1}' : version.label.trim();
          body.write(_paragraph(
            'Version: $versionLabel',
            style: 'Heading2',
            spaceBefore: 160,
            spaceAfter: 60,
          ));
          body.write(_paragraph(
            'Updated: ${_formatDateTime(version.updatedAt)}',
            colorHex: '64748B',
            fontSizeHalfPt: 18,
            spaceAfter: 100,
          ));

          // Prompt text
          body.write(_paragraph(
            'Prompt Text',
            bold: true,
            colorHex: '334155',
            fontSizeHalfPt: 20,
            spaceAfter: 40,
          ));
          if (version.promptText.trim().isEmpty) {
            body.write(_paragraph(
              '(Empty)',
              italic: true,
              colorHex: '94A3B8',
              spaceAfter: 120,
            ));
          } else {
            body.write(_promptTextBox(version.promptText));
          }

          // Custom inputs
          final List<CustomInput> nonEmptyInputs = version.customInputs
              .where((CustomInput input) => !input.isEmpty)
              .toList(growable: false);
          if (nonEmptyInputs.isNotEmpty) {
            body.write(_paragraph(
              'Custom Inputs',
              bold: true,
              colorHex: '334155',
              fontSizeHalfPt: 20,
              spaceBefore: 100,
              spaceAfter: 60,
            ));
            body.write(_customInputsTable(nonEmptyInputs));
          }

          // Reference images
          if (version.referenceImages.isNotEmpty) {
            await _appendImagesSection(
              body: body,
              heading: 'Reference Images',
              fileNames: version.referenceImages,
              mediaItems: mediaItems,
              loadImageBytes: loadImageBytes,
            );
          }

          // Output images
          if (version.outputImages.isNotEmpty) {
            await _appendImagesSection(
              body: body,
              heading: 'Output Images',
              fileNames: version.outputImages,
              mediaItems: mediaItems,
              loadImageBytes: loadImageBytes,
            );
          }
        }
      }
    }

    final Archive archive = Archive();
    _addUtf8File(archive, '[Content_Types].xml', _contentTypesXml());
    _addUtf8File(archive, '_rels/.rels', _rootRelsXml());
    _addUtf8File(archive, 'word/styles.xml', _stylesXml());
    _addUtf8File(archive, 'word/_rels/document.xml.rels', _documentRelsXml(mediaItems));
    _addUtf8File(archive, 'word/document.xml', _documentXml(body.toString()));

    for (final _EmbeddedMedia media in mediaItems) {
      archive.addFile(
        ArchiveFile('word/${media.mediaPath}', media.bytes.length, media.bytes),
      );
    }

    final List<int> encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  Future<void> _appendImagesSection({
    required StringBuffer body,
    required String heading,
    required List<String> fileNames,
    required List<_EmbeddedMedia> mediaItems,
    required ExportImageLoader? loadImageBytes,
  }) async {
    body.write(_paragraph(
      heading,
      bold: true,
      colorHex: '334155',
      fontSizeHalfPt: 20,
      spaceBefore: 120,
      spaceAfter: 60,
    ));

    for (final String fileName in fileNames) {
      final String ext = p.extension(fileName).toLowerCase();
      final String? normalizedExt = _supportedImageExtensions[ext];
      Uint8List? bytes;
      if (normalizedExt != null && loadImageBytes != null) {
        try {
          bytes = await loadImageBytes(fileName);
        } on Object {
          bytes = null;
        }
      }

      if (bytes == null || bytes.isEmpty || normalizedExt == null) {
        body.write(_paragraph(
          '• $fileName (image not embedded)',
          italic: true,
          colorHex: '64748B',
          fontSizeHalfPt: 18,
          spaceAfter: 60,
        ));
        continue;
      }

      final int index = mediaItems.length + 1;
      final String relId = 'rId${index + 1}'; // rId1 is styles.xml
      final String mediaPath = 'media/image$index.$normalizedExt';
      final (int widthEmu, int heightEmu) = _computeImageDimensionsEmu(bytes);
      final _EmbeddedMedia media = _EmbeddedMedia(
        relId: relId,
        mediaPath: mediaPath,
        bytes: bytes,
        widthEmu: widthEmu,
        heightEmu: heightEmu,
        docPrId: index,
        name: p.basename(fileName),
      );
      mediaItems.add(media);
      body.write(_imageParagraph(media));
    }
  }

  (int, int) _computeImageDimensionsEmu(Uint8List bytes) {
    final (int, int)? pixelSize = _parseImageDimensions(bytes);
    if (pixelSize == null || pixelSize.$1 <= 0 || pixelSize.$2 <= 0) {
      return (_defaultWidthEmu, _defaultHeightEmu);
    }

    // Assume 96 DPI as baseline, then clamp to max width/height preserving aspect ratio.
    const double emuPerPixel = _emuPerInch / 96.0;
    double width = pixelSize.$1 * emuPerPixel;
    double height = pixelSize.$2 * emuPerPixel;

    if (width > _maxImageWidthEmu) {
      final double scale = _maxImageWidthEmu / width;
      width *= scale;
      height *= scale;
    }
    if (height > _maxImageHeightEmu) {
      final double scale = _maxImageHeightEmu / height;
      width *= scale;
      height *= scale;
    }

    return (width.round(), height.round());
  }

  (int, int)? _parseImageDimensions(Uint8List bytes) {
    // PNG: 8-byte signature + IHDR chunk (width at 16..19, height at 20..23)
    if (bytes.length >= 24 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      final ByteData data = ByteData.sublistView(bytes);
      return (data.getUint32(16, Endian.big), data.getUint32(20, Endian.big));
    }

    // GIF: "GIF87a" or "GIF89a", width at 6..7, height at 8..9 (little-endian)
    if (bytes.length >= 10 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      final ByteData data = ByteData.sublistView(bytes);
      return (data.getUint16(6, Endian.little), data.getUint16(8, Endian.little));
    }

    // BMP: "BM", width at 18..21, height at 22..25 (little-endian)
    if (bytes.length >= 26 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      final ByteData data = ByteData.sublistView(bytes);
      final int w = data.getInt32(18, Endian.little).abs();
      final int h = data.getInt32(22, Endian.little).abs();
      return (w, h);
    }

    // JPEG: scan SOF0/SOF2 markers
    if (bytes.length >= 4 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      int offset = 2;
      while (offset + 9 < bytes.length) {
        if (bytes[offset] != 0xFF) {
          break;
        }
        final int marker = bytes[offset + 1];
        if (marker == 0xD9 || marker == 0xDA) {
          break;
        }
        final int length = (bytes[offset + 2] << 8) | bytes[offset + 3];
        if (length < 2) {
          break;
        }
        final bool isSof = marker == 0xC0 ||
            marker == 0xC1 ||
            marker == 0xC2 ||
            marker == 0xC3;
        if (isSof && offset + 8 < bytes.length) {
          final int height = (bytes[offset + 5] << 8) | bytes[offset + 6];
          final int width = (bytes[offset + 7] << 8) | bytes[offset + 8];
          return (width, height);
        }
        offset += 2 + length;
      }
    }

    return null;
  }

  void _addUtf8File(Archive archive, String path, String content) {
    final List<int> bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }

  String _contentTypesXml() => '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="png" ContentType="image/png"/>
  <Default Extension="jpeg" ContentType="image/jpeg"/>
  <Default Extension="jpg" ContentType="image/jpeg"/>
  <Default Extension="gif" ContentType="image/gif"/>
  <Default Extension="bmp" ContentType="image/bmp"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''';

  String _rootRelsXml() => '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';

  String _documentRelsXml(List<_EmbeddedMedia> mediaItems) {
    final StringBuffer rels = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..writeln(
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
      )
      ..writeln(
        '  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>',
      );
    for (final _EmbeddedMedia media in mediaItems) {
      rels.writeln(
        '  <Relationship Id="${media.relId}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="${media.mediaPath}"/>',
      );
    }
    rels.write('</Relationships>');
    return rels.toString();
  }

  String _stylesXml() => '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>
        <w:color w:val="0F172A"/>
        <w:sz w:val="22"/>
        <w:szCs w:val="22"/>
      </w:rPr>
    </w:rPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
    <w:pPr><w:spacing w:after="100" w:line="276" w:lineRule="auto"/></w:pPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Title">
    <w:name w:val="Title"/>
    <w:basedOn w:val="Normal"/>
    <w:rPr>
      <w:b/>
      <w:color w:val="0F172A"/>
      <w:sz w:val="44"/>
      <w:szCs w:val="44"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading1">
    <w:name w:val="heading 1"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr><w:keepNext/></w:pPr>
    <w:rPr>
      <w:b/>
      <w:color w:val="1D4ED8"/>
      <w:sz w:val="32"/>
      <w:szCs w:val="32"/>
    </w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading2">
    <w:name w:val="heading 2"/>
    <w:basedOn w:val="Normal"/>
    <w:pPr><w:keepNext/></w:pPr>
    <w:rPr>
      <w:b/>
      <w:color w:val="1E293B"/>
      <w:sz w:val="26"/>
      <w:szCs w:val="26"/>
    </w:rPr>
  </w:style>
</w:styles>''';

  String _documentXml(String bodyContent) => '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document
  xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"
  xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
  xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
  xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
  xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">
  <w:body>
$bodyContent
    <w:sectPr>
      <w:pgSz w:w="12240" w:h="15840"/>
      <w:pgMar w:top="1080" w:right="1080" w:bottom="1080" w:left="1080"/>
    </w:sectPr>
  </w:body>
</w:document>''';

  String _paragraph(
    String text, {
    String? style,
    bool bold = false,
    bool italic = false,
    String? colorHex,
    int? fontSizeHalfPt,
    int? spaceBefore,
    int? spaceAfter,
  }) {
    final StringBuffer pPr = StringBuffer();
    if (style != null) {
      pPr.write('<w:pStyle w:val="$style"/>');
    }
    if (spaceBefore != null || spaceAfter != null) {
      pPr.write('<w:spacing');
      if (spaceBefore != null) pPr.write(' w:before="$spaceBefore"');
      if (spaceAfter != null) pPr.write(' w:after="$spaceAfter"');
      pPr.write('/>');
    }

    final StringBuffer rPr = StringBuffer();
    if (bold) rPr.write('<w:b/>');
    if (italic) rPr.write('<w:i/>');
    if (colorHex != null) rPr.write('<w:color w:val="$colorHex"/>');
    if (fontSizeHalfPt != null) {
      rPr.write('<w:sz w:val="$fontSizeHalfPt"/><w:szCs w:val="$fontSizeHalfPt"/>');
    }

    final String pPrXml = pPr.isEmpty ? '' : '<w:pPr>$pPr</w:pPr>';
    final String rPrXml = rPr.isEmpty ? '' : '<w:rPr>$rPr</w:rPr>';
    return '<w:p>$pPrXml<w:r>$rPrXml<w:t xml:space="preserve">${_escapeXml(text)}</w:t></w:r></w:p>';
  }

  String _multilineParagraph(String text, {int spaceAfter = 100}) {
    final List<String> lines = text.replaceAll('\r\n', '\n').split('\n');
    final StringBuffer runs = StringBuffer();
    for (int i = 0; i < lines.length; i++) {
      if (i > 0) {
        runs.write('<w:br/>');
      }
      runs.write('<w:t xml:space="preserve">${_escapeXml(lines[i])}</w:t>');
    }
    return '<w:p><w:pPr><w:spacing w:after="$spaceAfter"/></w:pPr><w:r>$runs</w:r></w:p>';
  }

  String _promptTextBox(String promptText) {
    final List<String> lines = promptText.replaceAll('\r\n', '\n').split('\n');
    final StringBuffer runs = StringBuffer();
    for (int i = 0; i < lines.length; i++) {
      if (i > 0) {
        runs.write('<w:br/>');
      }
      runs.write('<w:t xml:space="preserve">${_escapeXml(lines[i])}</w:t>');
    }
    return '<w:p>'
        '<w:pPr>'
        '<w:shd w:val="clear" w:color="auto" w:fill="F8FAFC"/>'
        '<w:pBdr>'
        '<w:top w:val="single" w:sz="4" w:space="6" w:color="E2E8F0"/>'
        '<w:bottom w:val="single" w:sz="4" w:space="6" w:color="E2E8F0"/>'
        '<w:left w:val="single" w:sz="12" w:space="8" w:color="2563EB"/>'
        '<w:right w:val="single" w:sz="4" w:space="6" w:color="E2E8F0"/>'
        '</w:pBdr>'
        '<w:ind w:left="120" w:right="120"/>'
        '<w:spacing w:before="60" w:after="140"/>'
        '</w:pPr>'
        '<w:r>$runs</w:r>'
        '</w:p>';
  }

  String _customInputsTable(List<CustomInput> inputs) {
    final StringBuffer rows = StringBuffer();
    rows.write(_tableRow(
      left: 'Input Name',
      right: 'Value',
      isHeader: true,
    ));
    for (final CustomInput input in inputs) {
      rows.write(_tableRow(
        left: input.name,
        right: input.value,
        isHeader: false,
      ));
    }
    return '<w:tbl>'
        '<w:tblPr>'
        '<w:tblW w:w="10080" w:type="dxa"/>'
        '<w:tblBorders>'
        '<w:top w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '<w:bottom w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '<w:left w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '<w:right w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
        '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
        '</w:tblBorders>'
        '<w:tblCellMar>'
        '<w:top w:w="80" w:type="dxa"/>'
        '<w:bottom w:w="80" w:type="dxa"/>'
        '<w:left w:w="120" w:type="dxa"/>'
        '<w:right w:w="120" w:type="dxa"/>'
        '</w:tblCellMar>'
        '</w:tblPr>'
        '<w:tblGrid><w:gridCol w:w="3200"/><w:gridCol w:w="6880"/></w:tblGrid>'
        '$rows'
        '</w:tbl>';
  }

  String _tableRow({
    required String left,
    required String right,
    required bool isHeader,
  }) {
    final String shading =
        isHeader ? '<w:shd w:val="clear" w:color="auto" w:fill="EFF6FF"/>' : '';
    final String boldTag = isHeader ? '<w:b/>' : '';
    return '<w:tr>'
        '<w:tc><w:tcPr><w:tcW w:w="3200" w:type="dxa"/>$shading</w:tcPr>'
        '<w:p><w:pPr><w:spacing w:after="0"/></w:pPr>'
        '<w:r><w:rPr>$boldTag</w:rPr><w:t xml:space="preserve">${_escapeXml(left)}</w:t></w:r>'
        '</w:p></w:tc>'
        '<w:tc><w:tcPr><w:tcW w:w="6880" w:type="dxa"/>$shading</w:tcPr>'
        '<w:p><w:pPr><w:spacing w:after="0"/></w:pPr>'
        '<w:r><w:rPr>$boldTag</w:rPr><w:t xml:space="preserve">${_escapeXml(right)}</w:t></w:r>'
        '</w:p></w:tc>'
        '</w:tr>';
  }

  String _imageParagraph(_EmbeddedMedia media) {
    final String safeName = _escapeXml(media.name);
    return '<w:p>'
        '<w:pPr><w:spacing w:before="60" w:after="120"/></w:pPr>'
        '<w:r>'
        '<w:drawing>'
        '<wp:inline distT="0" distB="0" distL="0" distR="0">'
        '<wp:extent cx="${media.widthEmu}" cy="${media.heightEmu}"/>'
        '<wp:docPr id="${media.docPrId}" name="$safeName"/>'
        '<a:graphic>'
        '<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic>'
        '<pic:nvPicPr>'
        '<pic:cNvPr id="${media.docPrId}" name="$safeName"/>'
        '<pic:cNvPicPr/>'
        '</pic:nvPicPr>'
        '<pic:blipFill>'
        '<a:blip r:embed="${media.relId}"/>'
        '<a:stretch><a:fillRect/></a:stretch>'
        '</pic:blipFill>'
        '<pic:spPr>'
        '<a:xfrm>'
        '<a:off x="0" y="0"/>'
        '<a:ext cx="${media.widthEmu}" cy="${media.heightEmu}"/>'
        '</a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
        '</pic:spPr>'
        '</pic:pic>'
        '</a:graphicData>'
        '</a:graphic>'
        '</wp:inline>'
        '</w:drawing>'
        '</w:r>'
        '</w:p>';
  }

  String _dividerParagraph() => '<w:p>'
      '<w:pPr>'
      '<w:pBdr><w:bottom w:val="single" w:sz="6" w:space="4" w:color="CBD5E1"/></w:pBdr>'
      '<w:spacing w:before="160" w:after="160"/>'
      '</w:pPr>'
      '</w:p>';

  String _escapeXml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _formatDateTime(DateTime dateTime) {
    final DateTime local = dateTime.toLocal();
    final String y = local.year.toString().padLeft(4, '0');
    final String m = local.month.toString().padLeft(2, '0');
    final String d = local.day.toString().padLeft(2, '0');
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }
}
