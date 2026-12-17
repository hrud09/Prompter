import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_library/models/custom_input.dart';
import 'package:prompt_library/models/prompt.dart';
import 'package:prompt_library/models/prompt_group.dart';
import 'package:prompt_library/models/prompt_version.dart';
import 'package:prompt_library/shared/services/prompt_docx_builder.dart';

/// Minimal valid 1x1 PNG bytes.
final Uint8List _tinyPngBytes = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void main() {
  const PromptDocxBuilder builder = PromptDocxBuilder();

  test('builds valid OOXML archive with prompts, versions, inputs, and XML escaping', () async {
    final DateTime now = DateTime(2026, 6, 15, 14, 30);
    final PromptGroup group = PromptGroup(
      id: 'g1',
      name: 'Art & Design',
      createdAt: now,
      updatedAt: now,
    );
    final Prompt prompt = Prompt(
      id: 'p1',
      title: 'Portrait <v1> & Lighting',
      description: 'Studio portrait "setup"',
      createdAt: now,
      updatedAt: now,
      groups: <PromptGroup>[group],
    );
    final PromptVersion v1 = PromptVersion(
      id: 'v1',
      promptId: 'p1',
      label: 'Initial',
      orderIndex: 0,
      promptText: 'Line 1\nLine 2 & <tag>',
      customInputs: const <CustomInput>[
        CustomInput(name: 'Aspect Ratio', value: '16:9'),
        CustomInput(name: 'Style', value: 'Cinematic'),
      ],
      referenceImages: const <String>['ref.png', 'missing.png'],
      outputImages: const <String>['out.png'],
      createdAt: now,
      updatedAt: now,
    );

    final Uint8List bytes = await builder.build(
      prompts: <ExportablePrompt>[
        ExportablePrompt(prompt: prompt, versions: <PromptVersion>[v1]),
      ],
      exportedAt: now,
      loadImageBytes: (String fileName) async {
        if (fileName == 'ref.png' || fileName == 'out.png') {
          return _tinyPngBytes;
        }
        return null;
      },
    );

    final Archive archive = ZipDecoder().decodeBytes(bytes);
    final Map<String, ArchiveFile> filesByName = <String, ArchiveFile>{
      for (final ArchiveFile file in archive.files) file.name: file,
    };

    expect(filesByName.containsKey('[Content_Types].xml'), isTrue);
    expect(filesByName.containsKey('_rels/.rels'), isTrue);
    expect(filesByName.containsKey('word/document.xml'), isTrue);
    expect(filesByName.containsKey('word/styles.xml'), isTrue);
    expect(filesByName.containsKey('word/_rels/document.xml.rels'), isTrue);
    expect(filesByName.containsKey('word/media/image1.png'), isTrue);
    expect(filesByName.containsKey('word/media/image2.png'), isTrue);

    final String documentXml = utf8.decode(
      filesByName['word/document.xml']!.content as List<int>,
    );
    expect(documentXml, contains('Portrait &lt;v1&gt; &amp; Lighting'));
    expect(documentXml, contains('Art &amp; Design'));
    expect(documentXml, contains('Studio portrait &quot;setup&quot;'));
    expect(documentXml, contains('Line 1'));
    expect(documentXml, contains('<w:br/>'));
    expect(documentXml, contains('Line 2 &amp; &lt;tag&gt;'));
    expect(documentXml, contains('Aspect Ratio'));
    expect(documentXml, contains('16:9'));
    expect(documentXml, contains('missing.png (image not embedded)'));

    final String relsXml = utf8.decode(
      filesByName['word/_rels/document.xml.rels']!.content as List<int>,
    );
    expect(relsXml, contains('Target="media/image1.png"'));
    expect(relsXml, contains('Target="media/image2.png"'));
  });
}
