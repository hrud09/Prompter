import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

import 'document_block.dart';

class DocumentExtractionException implements Exception {
  const DocumentExtractionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DocumentTextExtractor {
  const DocumentTextExtractor();

  ExtractedDocument extract({
    required String fileName,
    required Uint8List bytes,
  }) {
    final String extension = p.extension(fileName);
    final PromptImportFormat? format = PromptImportFormat.fromExtension(
      extension,
    );
    if (format == null) {
      throw DocumentExtractionException(
        'Unsupported file format "$extension". Supported formats: DOCX, PDF, DOC, MD, TXT, TEXT.',
      );
    }
    if (bytes.isEmpty) {
      throw const DocumentExtractionException('The selected file is empty.');
    }

    return switch (format) {
      PromptImportFormat.docx => _extractDocx(fileName, bytes),
      PromptImportFormat.pdf => _extractPdf(fileName, bytes),
      PromptImportFormat.doc => _extractLegacyDoc(fileName, bytes),
      PromptImportFormat.md => _extractMarkdown(fileName, bytes),
      PromptImportFormat.txt => _extractPlainText(fileName, bytes),
    };
  }

  ExtractedDocument _extractDocx(String fileName, Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const DocumentExtractionException(
        'Could not open this DOCX file. Make sure it is a valid Word document.',
      );
    }

    final ArchiveFile? documentXmlFile = archive.findFile('word/document.xml');
    if (documentXmlFile == null) {
      throw const DocumentExtractionException(
        'This DOCX file is missing its document content.',
      );
    }

    final List<int> rawContent = documentXmlFile.content as List<int>;
    final String xmlString = utf8.decode(rawContent, allowMalformed: true);

    final XmlDocument document;
    try {
      document = XmlDocument.parse(xmlString);
    } on XmlException {
      throw const DocumentExtractionException(
        'Could not read the XML content inside this DOCX file.',
      );
    }

    final List<DocumentBlock> blocks = <DocumentBlock>[];
    for (final XmlElement paragraph in document.findAllElements('p', namespace: '*')) {
      final String style = _readParagraphStyle(paragraph).toLowerCase();
      final bool hasBorderDivider = _hasBottomBorderDivider(paragraph);
      final bool isListItem = _isListParagraph(paragraph);

      final String text = _readParagraphText(paragraph).trim();
      if (text.isEmpty) {
        if (hasBorderDivider) {
          blocks.add(
            const DocumentBlock(type: DocumentBlockType.divider, text: ''),
          );
        }
        continue;
      }

      final DocumentBlockType type;
      if (style == 'title') {
        type = DocumentBlockType.title;
      } else if (style == 'heading1' || style == 'heading 1' || style == '1') {
        type = DocumentBlockType.heading1;
      } else if (style == 'heading2' || style == 'heading 2' || style == '2') {
        type = DocumentBlockType.heading2;
      } else if (style == 'heading3' || style == 'heading 3' || style == '3') {
        type = DocumentBlockType.heading3;
      } else if (isListItem) {
        type = DocumentBlockType.listItem;
      } else {
        type = DocumentBlockType.paragraph;
      }

      blocks.add(DocumentBlock(type: type, text: text));
    }

    return ExtractedDocument(
      fileName: fileName,
      format: PromptImportFormat.docx,
      blocks: blocks,
    );
  }

  String _readParagraphStyle(XmlElement paragraph) {
    final Iterable<XmlElement> pPrs = paragraph.findElements('pPr', namespace: '*');
    for (final XmlElement pPr in pPrs) {
      for (final XmlElement pStyle in pPr.findElements('pStyle', namespace: '*')) {
        for (final XmlAttribute attr in pStyle.attributes) {
          if (attr.name.local == 'val') {
            return attr.value;
          }
        }
      }
    }
    return '';
  }

  bool _isListParagraph(XmlElement paragraph) {
    for (final XmlElement pPr in paragraph.findElements('pPr', namespace: '*')) {
      if (pPr.findElements('numPr', namespace: '*').isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool _hasBottomBorderDivider(XmlElement paragraph) {
    for (final XmlElement pPr in paragraph.findElements('pPr', namespace: '*')) {
      for (final XmlElement pBdr in pPr.findElements('pBdr', namespace: '*')) {
        if (pBdr.findElements('bottom', namespace: '*').isNotEmpty ||
            pBdr.findElements('top', namespace: '*').isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  String _readParagraphText(XmlElement paragraph) {
    final StringBuffer buffer = StringBuffer();
    for (final XmlNode node in paragraph.descendants) {
      if (node is XmlElement) {
        final String local = node.name.local;
        if (local == 't') {
          buffer.write(node.innerText);
        } else if (local == 'tab') {
          buffer.write('\t');
        } else if (local == 'br' || local == 'cr') {
          buffer.write('\n');
        }
      }
    }
    return buffer.toString();
  }

  ExtractedDocument _extractPdf(String fileName, Uint8List bytes) {
    final PdfDocument document;
    try {
      document = PdfDocument(inputBytes: bytes);
    } on Object {
      throw const DocumentExtractionException(
        'Could not open this PDF file. Make sure it is not encrypted or corrupted.',
      );
    }

    try {
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      final String extracted = extractor.extractText();
      final List<DocumentBlock> blocks = _parsePlainLines(extracted);
      final List<String> warnings = <String>[];
      if (blocks.isEmpty) {
        warnings.add(
          'No selectable text was found in this PDF. Scanned image-only PDFs are not supported.',
        );
      }
      return ExtractedDocument(
        fileName: fileName,
        format: PromptImportFormat.pdf,
        blocks: blocks,
        warnings: warnings,
      );
    } finally {
      document.dispose();
    }
  }

  ExtractedDocument _extractLegacyDoc(String fileName, Uint8List bytes) {
    final String extracted = _extractReadableTextFromLegacyDoc(bytes);
    final List<DocumentBlock> blocks = _parsePlainLines(extracted);
    final List<String> warnings = <String>[
      'Legacy .doc files use best-effort text extraction. For the cleanest results, save as .docx.',
    ];
    if (blocks.isEmpty) {
      throw const DocumentExtractionException(
        'Could not extract readable text from this legacy .doc file. Try converting it to .docx.',
      );
    }
    return ExtractedDocument(
      fileName: fileName,
      format: PromptImportFormat.doc,
      blocks: blocks,
      warnings: warnings,
    );
  }

  String _extractReadableTextFromLegacyDoc(Uint8List bytes) {
    // Try UTF-16LE runs first (standard for Word 97-2003), then ASCII runs.
    final List<String> utf16Runs = _extractUtf16LeRuns(bytes);
    final List<String> asciiRuns = _extractAsciiRuns(bytes);

    final int utf16Len = utf16Runs.fold<int>(0, (int s, String r) => s + r.length);
    final int asciiLen = asciiRuns.fold<int>(0, (int s, String r) => s + r.length);
    final List<String> chosen = utf16Len >= asciiLen ? utf16Runs : asciiRuns;

    return chosen
        .where((String run) => !_isOleMetadataNoise(run))
        .join('\n')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
  }

  List<String> _extractUtf16LeRuns(Uint8List bytes) {
    final List<String> runs = <String>[];
    final StringBuffer current = StringBuffer();

    void flush() {
      final String text = current.toString().trim();
      if (text.length >= 6 && _hasEnoughLetters(text)) {
        runs.add(text);
      }
      current.clear();
    }

    for (int i = 0; i + 1 < bytes.length; i += 2) {
      final int codeUnit = bytes[i] | (bytes[i + 1] << 8);
      if (codeUnit == 0x000D || codeUnit == 0x000A) {
        current.write('\n');
      } else if (codeUnit == 0x0009 ||
          (codeUnit >= 0x0020 && codeUnit <= 0x007E) ||
          (codeUnit >= 0x00A0 && codeUnit <= 0x024F) ||
          (codeUnit >= 0x2010 && codeUnit <= 0x2026)) {
        current.writeCharCode(codeUnit);
      } else {
        flush();
      }
    }
    flush();
    return runs;
  }

  List<String> _extractAsciiRuns(Uint8List bytes) {
    final List<String> runs = <String>[];
    final StringBuffer current = StringBuffer();

    void flush() {
      final String text = current.toString().trim();
      if (text.length >= 8 && _hasEnoughLetters(text)) {
        runs.add(text);
      }
      current.clear();
    }

    for (final int byte in bytes) {
      if (byte == 0x0D || byte == 0x0A) {
        current.write('\n');
      } else if (byte == 0x09 || (byte >= 0x20 && byte <= 0x7E)) {
        current.writeCharCode(byte);
      } else {
        flush();
      }
    }
    flush();
    return runs;
  }

  bool _hasEnoughLetters(String text) {
    int letters = 0;
    for (int i = 0; i < text.length; i++) {
      final int c = text.codeUnitAt(i);
      if ((c >= 65 && c <= 90) || (c >= 97 && c <= 122)) {
        letters++;
      }
    }
    return letters >= 4 && letters / text.length >= 0.45;
  }

  bool _isOleMetadataNoise(String text) {
    final String lower = text.toLowerCase();
    const List<String> noiseTokens = <String>[
      'root entry',
      'worddocument',
      '1table',
      '0table',
      'summaryinformation',
      'documentsummaryinformation',
      'microsoft word',
      'normal.dotm',
      'times new roman',
      'calibri',
    ];
    return noiseTokens.any(lower.contains);
  }

  ExtractedDocument _extractMarkdown(String fileName, Uint8List bytes) {
    final String raw = _decodeText(bytes);
    final List<String> lines = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
    final List<DocumentBlock> blocks = <DocumentBlock>[];

    bool inCodeFence = false;
    final StringBuffer codeBuffer = StringBuffer();

    for (final String rawLine in lines) {
      final String trimmed = rawLine.trim();

      if (trimmed.startsWith('```')) {
        if (inCodeFence) {
          final String codeText = codeBuffer.toString().trim();
          if (codeText.isNotEmpty) {
            blocks.add(
              DocumentBlock(type: DocumentBlockType.paragraph, text: codeText),
            );
          }
          codeBuffer.clear();
          inCodeFence = false;
        } else {
          inCodeFence = true;
        }
        continue;
      }

      if (inCodeFence) {
        if (codeBuffer.isNotEmpty) {
          codeBuffer.writeln();
        }
        codeBuffer.write(rawLine);
        continue;
      }

      if (trimmed.isEmpty) {
        continue;
      }

      if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
        blocks.add(
          const DocumentBlock(type: DocumentBlockType.divider, text: ''),
        );
        continue;
      }

      final RegExpMatch? headingMatch = RegExp(r'^(#{1,6})\s+(.+)$').firstMatch(
        trimmed,
      );
      if (headingMatch != null) {
        final int level = headingMatch.group(1)!.length;
        final String headingText = headingMatch.group(2)!.trim();
        final DocumentBlockType type = switch (level) {
          1 => blocks.isEmpty ? DocumentBlockType.title : DocumentBlockType.heading1,
          2 => DocumentBlockType.heading1,
          3 => DocumentBlockType.heading2,
          _ => DocumentBlockType.heading3,
        };
        blocks.add(DocumentBlock(type: type, text: headingText));
        continue;
      }

      final RegExpMatch? bulletMatch = RegExp(r'^[-*+]\s+(.+)$').firstMatch(
        trimmed,
      );
      if (bulletMatch != null) {
        blocks.add(
          DocumentBlock(
            type: DocumentBlockType.listItem,
            text: bulletMatch.group(1)!.trim(),
          ),
        );
        continue;
      }

      blocks.add(DocumentBlock(type: DocumentBlockType.paragraph, text: trimmed));
    }

    if (inCodeFence && codeBuffer.isNotEmpty) {
      blocks.add(
        DocumentBlock(
          type: DocumentBlockType.paragraph,
          text: codeBuffer.toString().trim(),
        ),
      );
    }

    return ExtractedDocument(
      fileName: fileName,
      format: PromptImportFormat.md,
      blocks: blocks,
    );
  }

  ExtractedDocument _extractPlainText(String fileName, Uint8List bytes) {
    final String raw = _decodeText(bytes);
    return ExtractedDocument(
      fileName: fileName,
      format: PromptImportFormat.txt,
      blocks: _parsePlainLines(raw),
    );
  }

  List<DocumentBlock> _parsePlainLines(String raw) {
    final List<String> lines = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n');
    final List<DocumentBlock> blocks = <DocumentBlock>[];

    for (final String rawLine in lines) {
      final String trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      if (RegExp(r'^(-{3,}|={3,}|\*{3,}|_{3,})$').hasMatch(trimmed)) {
        blocks.add(
          const DocumentBlock(type: DocumentBlockType.divider, text: ''),
        );
        continue;
      }
      final RegExpMatch? bulletMatch = RegExp(r'^[•\-\*]\s+(.+)$').firstMatch(
        trimmed,
      );
      if (bulletMatch != null) {
        blocks.add(
          DocumentBlock(
            type: DocumentBlockType.listItem,
            text: bulletMatch.group(1)!.trim(),
          ),
        );
        continue;
      }
      blocks.add(DocumentBlock(type: DocumentBlockType.paragraph, text: trimmed));
    }

    return blocks;
  }

  String _decodeText(Uint8List bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }
}
