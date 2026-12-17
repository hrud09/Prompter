import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_library/models/custom_input.dart';
import 'package:prompt_library/models/prompt.dart';
import 'package:prompt_library/models/prompt_group.dart';
import 'package:prompt_library/models/prompt_version.dart';
import 'package:prompt_library/shared/services/import/document_block.dart';
import 'package:prompt_library/shared/services/import/document_text_extractor.dart';
import 'package:prompt_library/shared/services/import/imported_prompt_draft.dart';
import 'package:prompt_library/shared/services/import/prompt_document_parser.dart';
import 'package:prompt_library/shared/services/import/prompt_import_sorter.dart';
import 'package:prompt_library/shared/services/prompt_docx_builder.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  const DocumentTextExtractor extractor = DocumentTextExtractor();
  const PromptDocumentParser parser = PromptDocumentParser();
  const PromptImportSorter sorter = PromptImportSorter();

  group('Photorealistic_Image_Prompts.docx sample', () {
    test('extracts all 9 prompts with group name, titles, descriptions, and bodies', () {
      final File sample = File(
        'Resources/Prompts Docs/Photorealistic_Image_Prompts.docx',
      );
      expect(sample.existsSync(), isTrue);

      final ExtractedDocument extracted = extractor.extract(
        fileName: 'Photorealistic_Image_Prompts.docx',
        bytes: sample.readAsBytesSync(),
      );
      final ParsedImportDocument parsed = parser.parse(extracted);

      expect(parsed.format, PromptImportFormat.docx);
      expect(parsed.suggestedGroupName, 'Photorealistic Image Prompts');
      expect(parsed.prompts.length, 9);

      expect(parsed.prompts[0].title, 'Unique Human Model');
      expect(
        parsed.prompts[0].description,
        contains('Create a new, original photorealistic human model'),
      );
      expect(
        parsed.prompts[0].primaryPromptText,
        contains('MASTER PROMPT 01'),
      );

      expect(parsed.prompts[1].title, 'Outfit Transfer — Modest');
      expect(parsed.prompts[2].title, 'Outfit + Wearing Style');
    });
  });

  group('Format extractors & parser', () {
    test('parses Markdown file with headings and descriptions', () {
      const String md = '''
# Marketing Copy Prompts

A collection of copywriting prompts.

## 01. Product Launch Email
Short description: Announce a new product launch cleanly.
### Prompt
Write a concise launch email for {{product_name}}.

## 02. Landing Page Hero
Description: Craft a punchy hero headline.
Write 5 hero headlines for {{audience}}.
''';
      final ExtractedDocument extracted = extractor.extract(
        fileName: 'marketing.md',
        bytes: Uint8List.fromList(utf8.encode(md)),
      );
      final ParsedImportDocument parsed = parser.parse(extracted);

      expect(parsed.format, PromptImportFormat.md);
      expect(parsed.suggestedGroupName, 'Marketing Copy Prompts');
      expect(parsed.prompts.length, 2);
      expect(parsed.prompts[0].title, 'Product Launch Email');
      expect(
        parsed.prompts[0].description,
        'Announce a new product launch cleanly.',
      );
      expect(
        parsed.prompts[0].primaryPromptText,
        'Write a concise launch email for {{product_name}}.',
      );
      expect(parsed.prompts[1].title, 'Landing Page Hero');
    });

    test('parses plain text (.txt / .text) with numbered prompts', () {
      const String txt = '''
Coding Prompts

01. Code Reviewer
Short description: Review a pull request for bugs.
Review the following diff and list any edge cases.

02. Test Generator
Write unit tests covering happy and error paths.
''';
      final ExtractedDocument extracted = extractor.extract(
        fileName: 'coding_prompts.text',
        bytes: Uint8List.fromList(utf8.encode(txt)),
      );
      final ParsedImportDocument parsed = parser.parse(extracted);

      expect(parsed.format, PromptImportFormat.txt);
      expect(parsed.suggestedGroupName, 'Coding Prompts');
      expect(parsed.prompts.length, 2);
      expect(parsed.prompts[0].title, 'Code Reviewer');
      expect(parsed.prompts[1].title, 'Test Generator');
    });

    test('extracts text from generated PDF file', () async {
      final PdfDocument pdf = PdfDocument();
      final PdfPage page = pdf.pages.add();
      page.graphics.drawString(
        '01. Portrait Lighting\nShort description: Studio lighting setup.\nGenerate a studio portrait with soft key light.',
        PdfStandardFont(PdfFontFamily.helvetica, 12),
      );
      final List<int> bytes = await pdf.save();
      pdf.dispose();

      final ExtractedDocument extracted = extractor.extract(
        fileName: 'portrait_prompts.pdf',
        bytes: Uint8List.fromList(bytes),
      );
      final ParsedImportDocument parsed = parser.parse(extracted);

      expect(parsed.format, PromptImportFormat.pdf);
      expect(parsed.prompts.isNotEmpty, isTrue);
      expect(
        parsed.prompts.first.primaryPromptText,
        contains('studio portrait'),
      );
    });

    test('round-trips Prompter DOCX export', () async {
      final DateTime now = DateTime(2026, 12, 17, 8, 0);
      final PromptGroup group = PromptGroup(
        id: 'g1',
        name: 'Photography',
        createdAt: now,
        updatedAt: now,
      );
      final Prompt prompt = Prompt(
        id: 'p1',
        title: 'Golden Hour Portrait',
        description: 'Warm sunset lighting portrait',
        createdAt: now,
        updatedAt: now,
        groups: <PromptGroup>[group],
      );
      final PromptVersion version = PromptVersion(
        id: 'v1',
        promptId: 'p1',
        label: 'v1',
        orderIndex: 0,
        promptText: 'Capture a warm golden hour portrait at 85mm f/1.4.',
        customInputs: const <CustomInput>[
          CustomInput(name: 'lens', value: '85mm'),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final Uint8List docxBytes = await const PromptDocxBuilder().build(
        prompts: <ExportablePrompt>[
          ExportablePrompt(
            prompt: prompt,
            versions: <PromptVersion>[version],
          ),
        ],
        exportedAt: now,
      );

      final ExtractedDocument extracted = extractor.extract(
        fileName: 'prompter_export.docx',
        bytes: docxBytes,
      );
      final ParsedImportDocument parsed = parser.parse(extracted);

      expect(parsed.isPrompterExport, isTrue);
      expect(parsed.prompts.length, 1);
      expect(parsed.prompts.first.title, 'Golden Hour Portrait');
      expect(parsed.prompts.first.groupNames, contains('Photography'));
      expect(
        parsed.prompts.first.primaryPromptText,
        contains('golden hour portrait'),
      );
    });
  });

  group('PromptImportSorter', () {
    test('matches existing group and detects duplicate prompts', () {
      final DateTime now = DateTime(2026, 12, 17);
      final PromptGroup existingGroup = PromptGroup(
        id: 'g1',
        name: 'Photorealistic Image Prompts',
        createdAt: now,
        updatedAt: now,
      );
      final Prompt existingPrompt = Prompt(
        id: 'p1',
        title: 'Unique Human Model',
        description: 'desc',
        createdAt: now,
        updatedAt: now,
      );

      const ParsedImportDocument doc = ParsedImportDocument(
        fileName: 'Photorealistic_Image_Prompts.docx',
        format: PromptImportFormat.docx,
        suggestedGroupName: 'Photorealistic Image Prompts',
        suggestedGroupDescription: 'desc',
        prompts: <ImportedPromptDraft>[
          ImportedPromptDraft(
            id: 'import_0',
            title: 'Unique Human Model',
            description: 'desc',
            versions: <ImportedVersionDraft>[
              ImportedVersionDraft(label: 'v1', promptText: 'body 1'),
            ],
          ),
          ImportedPromptDraft(
            id: 'import_1',
            title: 'Brand New Prompt',
            description: '',
            versions: <ImportedVersionDraft>[
              ImportedVersionDraft(label: 'v1', promptText: 'body 2'),
            ],
          ),
        ],
      );

      final SortedImportPlan plan = sorter.sort(
        document: doc,
        existingGroups: <PromptGroup>[existingGroup],
        existingPrompts: <Prompt>[existingPrompt],
      );

      expect(plan.matchedGroup?.id, 'g1');
      expect(plan.proposedNewGroupName, isNull);
      expect(plan.duplicateCount, 1);
      expect(plan.prompts[0].isDuplicate, isTrue);
      expect(plan.prompts[0].duplicateOfPromptId, 'p1');
      expect(plan.prompts[1].isDuplicate, isFalse);
    });
  });
}
