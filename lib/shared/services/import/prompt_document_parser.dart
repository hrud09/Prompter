import 'package:path/path.dart' as p;

import '../../../models/custom_input.dart';
import 'document_block.dart';
import 'imported_prompt_draft.dart';

class PromptDocumentParser {
  const PromptDocumentParser();

  static final RegExp _leadingNumberRegex = RegExp(
    r'^(?:prompt\s+)?\d{1,3}[\.\)\:\-—–]\s*',
    caseSensitive: false,
  );

  static final RegExp _descriptionPrefixRegex = RegExp(
    r'^(?:short\s+description|description|summary|about)\s*:\s*(.+)$',
    caseSensitive: false,
  );

  static final RegExp _numberedSectionHeaderRegex = RegExp(
    r'^(?:(?:prompt\s+#?\d{1,3}|master\s+prompt\s+\d{1,3})\s*[:\-—–]\s*.+|\d{1,2}\.\s+[A-Z][^\n]{2,90})$',
    caseSensitive: false,
  );

  ParsedImportDocument parse(ExtractedDocument extracted) {
    final String fallbackName = _cleanFileName(extracted.fileName);
    if (extracted.blocks.isEmpty) {
      return ParsedImportDocument(
        fileName: extracted.fileName,
        format: extracted.format,
        suggestedGroupName: fallbackName,
        suggestedGroupDescription: '',
        prompts: const <ImportedPromptDraft>[],
        warnings: extracted.warnings,
      );
    }

    if (_looksLikePrompterExport(extracted.blocks)) {
      return _parsePrompterExport(extracted, fallbackName);
    }

    final bool hasHeading1 = extracted.blocks.any(
      (DocumentBlock b) => b.type == DocumentBlockType.heading1,
    );
    if (hasHeading1) {
      return _parseStructuredCollection(extracted, fallbackName);
    }

    return _parseHeuristicPlainDocument(extracted, fallbackName);
  }

  bool _looksLikePrompterExport(List<DocumentBlock> blocks) {
    final int checkCount = blocks.length < 6 ? blocks.length : 6;
    for (int i = 0; i < checkCount; i++) {
      final String text = blocks[i].text.toLowerCase();
      if (text.contains('prompt library export') ||
          (text.contains('exported on ') && text.contains('prompt'))) {
        return true;
      }
    }
    return false;
  }

  ParsedImportDocument _parsePrompterExport(
    ExtractedDocument extracted,
    String fallbackName,
  ) {
    final List<ImportedPromptDraft> drafts = <ImportedPromptDraft>[];
    String? currentTitle;
    String currentDescription = '';
    List<String> currentGroups = <String>[];
    List<ImportedVersionDraft> currentVersions = <ImportedVersionDraft>[];

    String? activeVersionLabel;
    final List<String> activePromptLines = <String>[];
    final List<CustomInput> activeCustomInputs = <CustomInput>[];
    String section = 'none'; // description | prompt | custom_inputs | none

    void flushVersion() {
      if (activeVersionLabel == null && activePromptLines.isEmpty) {
        return;
      }
      final String body = activePromptLines.join('\n').trim();
      if (body.isNotEmpty) {
        currentVersions.add(
          ImportedVersionDraft(
            label: activeVersionLabel ?? 'v1',
            promptText: body,
            customInputs: List<CustomInput>.unmodifiable(activeCustomInputs),
          ),
        );
      }
      activeVersionLabel = null;
      activePromptLines.clear();
      activeCustomInputs.clear();
    }

    void flushPrompt() {
      flushVersion();
      if (currentTitle == null) {
        return;
      }
      if (currentVersions.isNotEmpty) {
        drafts.add(
          ImportedPromptDraft(
            id: 'import_${drafts.length}',
            title: currentTitle!,
            description: currentDescription.trim(),
            versions: List<ImportedVersionDraft>.unmodifiable(currentVersions),
            groupNames: List<String>.unmodifiable(currentGroups),
          ),
        );
      }
      currentTitle = null;
      currentDescription = '';
      currentGroups = <String>[];
      currentVersions = <ImportedVersionDraft>[];
      section = 'none';
    }

    for (final DocumentBlock block in extracted.blocks) {
      if (block.type == DocumentBlockType.title ||
          block.type == DocumentBlockType.divider) {
        continue;
      }
      if (block.type == DocumentBlockType.heading1) {
        flushPrompt();
        currentTitle = _stripLeadingNumber(block.text);
        section = 'meta';
        continue;
      }
      if (currentTitle == null) {
        continue;
      }

      final String text = block.text.trim();
      if (section == 'meta' && text.contains('Created:') && text.contains('Updated:')) {
        final RegExpMatch? groupsMatch = RegExp(
          r'Groups:\s*([^|]+)',
        ).firstMatch(text);
        if (groupsMatch != null) {
          currentGroups = groupsMatch
              .group(1)!
              .split(',')
              .map((String s) => s.trim())
              .where((String s) => s.isNotEmpty)
              .toList();
        }
        continue;
      }

      if (block.type == DocumentBlockType.heading2) {
        final String lower = text.toLowerCase();
        if (lower == 'description') {
          section = 'description';
          continue;
        }
        if (lower.startsWith('version')) {
          flushVersion();
          final RegExpMatch? labelMatch = RegExp(
            r'^version\s*[:\-—–]?\s*(.+)$',
            caseSensitive: false,
          ).firstMatch(text);
          activeVersionLabel = labelMatch?.group(1)?.trim() ?? 'v${currentVersions.length + 1}';
          section = 'prompt';
          continue;
        }
        if (lower == 'prompt') {
          section = 'prompt';
          continue;
        }
      }

      if (block.type == DocumentBlockType.heading3) {
        final String lower = text.toLowerCase();
        if (lower == 'prompt' || lower == 'prompt text') {
          section = 'prompt';
          continue;
        }
        if (lower.contains('custom input')) {
          section = 'custom_inputs';
          continue;
        }
        if (lower.contains('image')) {
          section = 'none';
          continue;
        }
      }

      if (section == 'description') {
        currentDescription = currentDescription.isEmpty
            ? text
            : '$currentDescription\n$text';
      } else if (section == 'custom_inputs') {
        final int colonIdx = text.indexOf(':');
        if (colonIdx > 0) {
          activeCustomInputs.add(
            CustomInput(
              name: text.substring(0, colonIdx).trim(),
              value: text.substring(colonIdx + 1).trim(),
            ),
          );
        }
      } else if (section == 'prompt') {
        activePromptLines.add(
          block.type == DocumentBlockType.listItem ? '- $text' : text,
        );
      }
    }

    flushPrompt();

    return ParsedImportDocument(
      fileName: extracted.fileName,
      format: extracted.format,
      suggestedGroupName: fallbackName,
      suggestedGroupDescription: '',
      prompts: drafts,
      warnings: extracted.warnings,
      isPrompterExport: true,
    );
  }

  ParsedImportDocument _parseStructuredCollection(
    ExtractedDocument extracted,
    String fallbackName,
  ) {
    String suggestedGroupName = fallbackName;
    final List<String> introLines = <String>[];
    final List<ImportedPromptDraft> drafts = <ImportedPromptDraft>[];

    bool seenFirstPrompt = false;
    String? currentTitle;
    String currentDescription = '';
    final List<String> currentBodyLines = <String>[];

    void flushPrompt() {
      if (currentTitle == null) {
        return;
      }
      final String body = currentBodyLines.join('\n').trim();
      if (body.isNotEmpty) {
        drafts.add(
          ImportedPromptDraft(
            id: 'import_${drafts.length}',
            title: currentTitle!,
            description: currentDescription.trim(),
            versions: <ImportedVersionDraft>[
              ImportedVersionDraft(label: 'v1', promptText: body),
            ],
          ),
        );
      }
      currentTitle = null;
      currentDescription = '';
      currentBodyLines.clear();
    }

    for (final DocumentBlock block in extracted.blocks) {
      if (block.type == DocumentBlockType.divider) {
        continue;
      }

      if (!seenFirstPrompt) {
        if (block.type == DocumentBlockType.title) {
          suggestedGroupName = block.text.trim();
          continue;
        }
        if (block.type == DocumentBlockType.heading1) {
          seenFirstPrompt = true;
          currentTitle = _stripLeadingNumber(block.text);
          continue;
        }
        introLines.add(block.text.trim());
        continue;
      }

      if (block.type == DocumentBlockType.heading1) {
        flushPrompt();
        currentTitle = _stripLeadingNumber(block.text);
        continue;
      }

      final String text = block.text.trim();
      if (block.type == DocumentBlockType.heading2 &&
          (text.toLowerCase() == 'prompt' || text.toLowerCase() == 'prompt text')) {
        continue;
      }

      if (currentBodyLines.isEmpty && currentDescription.isEmpty) {
        final RegExpMatch? descMatch = _descriptionPrefixRegex.firstMatch(text);
        if (descMatch != null) {
          currentDescription = descMatch.group(1)!.trim();
          continue;
        }
      }

      if (block.type == DocumentBlockType.listItem) {
        currentBodyLines.add('- $text');
      } else {
        currentBodyLines.add(text);
      }
    }

    flushPrompt();

    return ParsedImportDocument(
      fileName: extracted.fileName,
      format: extracted.format,
      suggestedGroupName: suggestedGroupName.isEmpty
          ? fallbackName
          : suggestedGroupName,
      suggestedGroupDescription: introLines.isEmpty ? '' : introLines.first,
      prompts: drafts,
      warnings: extracted.warnings,
    );
  }

  ParsedImportDocument _parseHeuristicPlainDocument(
    ExtractedDocument extracted,
    String fallbackName,
  ) {
    final List<DocumentBlock> blocks = extracted.blocks;

    // 1. Try splitting by numbered/prompt headers (e.g. "01. Title", "Prompt 1: Title").
    final List<int> headerIndices = <int>[];
    for (int i = 0; i < blocks.length; i++) {
      final DocumentBlock block = blocks[i];
      if (block.type == DocumentBlockType.paragraph &&
          _numberedSectionHeaderRegex.hasMatch(block.text.trim())) {
        headerIndices.add(i);
      }
    }

    if (headerIndices.length >= 2) {
      String groupName = fallbackName;
      String groupDescription = '';
      if (headerIndices.first > 0) {
        final String firstLine = blocks.first.text.trim();
        if (firstLine.length <= 80 && !firstLine.endsWith('.')) {
          groupName = firstLine;
          if (headerIndices.first > 1) {
            groupDescription = blocks[1].text.trim();
          }
        }
      }

      final List<ImportedPromptDraft> drafts = <ImportedPromptDraft>[];
      for (int h = 0; h < headerIndices.length; h++) {
        final int start = headerIndices[h];
        final int end =
            h + 1 < headerIndices.length ? headerIndices[h + 1] : blocks.length;
        final String title = _stripLeadingNumber(blocks[start].text);
        String description = '';
        final List<String> bodyLines = <String>[];

        for (int i = start + 1; i < end; i++) {
          final DocumentBlock b = blocks[i];
          if (b.type == DocumentBlockType.divider) {
            continue;
          }
          final String text = b.text.trim();
          if (text.toLowerCase() == 'prompt' ||
              text.toLowerCase() == 'prompt text') {
            continue;
          }
          if (bodyLines.isEmpty && description.isEmpty) {
            final RegExpMatch? descMatch = _descriptionPrefixRegex.firstMatch(
              text,
            );
            if (descMatch != null) {
              description = descMatch.group(1)!.trim();
              continue;
            }
          }
          bodyLines.add(b.type == DocumentBlockType.listItem ? '- $text' : text);
        }

        final String body = bodyLines.join('\n').trim();
        if (body.isNotEmpty) {
          drafts.add(
            ImportedPromptDraft(
              id: 'import_${drafts.length}',
              title: title,
              description: description,
              versions: <ImportedVersionDraft>[
                ImportedVersionDraft(label: 'v1', promptText: body),
              ],
            ),
          );
        }
      }

      if (drafts.isNotEmpty) {
        return ParsedImportDocument(
          fileName: extracted.fileName,
          format: extracted.format,
          suggestedGroupName: groupName,
          suggestedGroupDescription: groupDescription,
          prompts: drafts,
          warnings: extracted.warnings,
        );
      }
    }

    // 2. Try splitting by horizontal dividers ("---", "===").
    final List<List<DocumentBlock>> dividerSections = <List<DocumentBlock>>[];
    List<DocumentBlock> currentSection = <DocumentBlock>[];
    for (final DocumentBlock block in blocks) {
      if (block.type == DocumentBlockType.divider) {
        if (currentSection.isNotEmpty) {
          dividerSections.add(currentSection);
          currentSection = <DocumentBlock>[];
        }
      } else {
        currentSection.add(block);
      }
    }
    if (currentSection.isNotEmpty) {
      dividerSections.add(currentSection);
    }

    if (dividerSections.length >= 2) {
      final List<ImportedPromptDraft> drafts = <ImportedPromptDraft>[];
      for (int s = 0; s < dividerSections.length; s++) {
        final List<DocumentBlock> sec = dividerSections[s];
        final String firstLine = sec.first.text.trim();
        final bool firstIsTitle =
            sec.length > 1 && firstLine.length <= 90 && !firstLine.endsWith('.');
        final String title = firstIsTitle
            ? _stripLeadingNumber(firstLine)
            : '$fallbackName ${s + 1}';
        final List<DocumentBlock> rest = firstIsTitle ? sec.sublist(1) : sec;
        String description = '';
        final List<String> bodyLines = <String>[];
        for (final DocumentBlock b in rest) {
          final String text = b.text.trim();
          if (bodyLines.isEmpty && description.isEmpty) {
            final RegExpMatch? descMatch = _descriptionPrefixRegex.firstMatch(
              text,
            );
            if (descMatch != null) {
              description = descMatch.group(1)!.trim();
              continue;
            }
          }
          bodyLines.add(b.type == DocumentBlockType.listItem ? '- $text' : text);
        }
        final String body = bodyLines.join('\n').trim();
        if (body.isNotEmpty) {
          drafts.add(
            ImportedPromptDraft(
              id: 'import_${drafts.length}',
              title: title,
              description: description,
              versions: <ImportedVersionDraft>[
                ImportedVersionDraft(label: 'v1', promptText: body),
              ],
            ),
          );
        }
      }

      if (drafts.isNotEmpty) {
        return ParsedImportDocument(
          fileName: extracted.fileName,
          format: extracted.format,
          suggestedGroupName: fallbackName,
          suggestedGroupDescription: '',
          prompts: drafts,
          warnings: extracted.warnings,
        );
      }
    }

    // 3. Fallback: import the entire file as a single prompt.
    final String body = blocks
        .where((DocumentBlock b) => b.type != DocumentBlockType.divider)
        .map(
          (DocumentBlock b) =>
              b.type == DocumentBlockType.listItem ? '- ${b.text}' : b.text,
        )
        .join('\n')
        .trim();

    return ParsedImportDocument(
      fileName: extracted.fileName,
      format: extracted.format,
      suggestedGroupName: fallbackName,
      suggestedGroupDescription: '',
      prompts: body.isEmpty
          ? const <ImportedPromptDraft>[]
          : <ImportedPromptDraft>[
              ImportedPromptDraft(
                id: 'import_0',
                title: fallbackName,
                description: '',
                versions: <ImportedVersionDraft>[
                  ImportedVersionDraft(label: 'v1', promptText: body),
                ],
              ),
            ],
      warnings: extracted.warnings,
    );
  }

  String _stripLeadingNumber(String raw) {
    final String cleaned = raw.trim().replaceFirst(_leadingNumberRegex, '').trim();
    return cleaned.isEmpty ? raw.trim() : cleaned;
  }

  String _cleanFileName(String fileName) {
    final String base = p.basenameWithoutExtension(fileName);
    final String spaced = base
        .replaceAll(RegExp(r'[_\-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return spaced.isEmpty ? 'Imported Prompts' : spaced;
  }
}
