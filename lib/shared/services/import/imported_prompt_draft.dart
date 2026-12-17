import 'package:flutter/foundation.dart';

import '../../../models/custom_input.dart';
import '../../../models/prompt_group.dart';
import 'document_block.dart';

@immutable
class ImportedVersionDraft {
  const ImportedVersionDraft({
    required this.label,
    required this.promptText,
    this.customInputs = const <CustomInput>[],
  });

  final String label;
  final String promptText;
  final List<CustomInput> customInputs;

  ImportedVersionDraft copyWith({
    String? label,
    String? promptText,
    List<CustomInput>? customInputs,
  }) {
    return ImportedVersionDraft(
      label: label ?? this.label,
      promptText: promptText ?? this.promptText,
      customInputs: customInputs ?? this.customInputs,
    );
  }
}

@immutable
class ImportedPromptDraft {
  const ImportedPromptDraft({
    required this.id,
    required this.title,
    required this.description,
    required this.versions,
    this.groupNames = const <String>[],
    this.selected = true,
    this.duplicateOfPromptId,
    this.duplicateOfPromptTitle,
  });

  final String id;
  final String title;
  final String description;
  final List<ImportedVersionDraft> versions;
  final List<String> groupNames;
  final bool selected;
  final String? duplicateOfPromptId;
  final String? duplicateOfPromptTitle;

  bool get isDuplicate => duplicateOfPromptId != null;

  String get primaryPromptText =>
      versions.isEmpty ? '' : versions.first.promptText;

  ImportedPromptDraft copyWith({
    String? title,
    String? description,
    List<ImportedVersionDraft>? versions,
    List<String>? groupNames,
    bool? selected,
    String? duplicateOfPromptId,
    String? duplicateOfPromptTitle,
  }) {
    return ImportedPromptDraft(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      versions: versions ?? this.versions,
      groupNames: groupNames ?? this.groupNames,
      selected: selected ?? this.selected,
      duplicateOfPromptId: duplicateOfPromptId ?? this.duplicateOfPromptId,
      duplicateOfPromptTitle:
          duplicateOfPromptTitle ?? this.duplicateOfPromptTitle,
    );
  }
}

@immutable
class ParsedImportDocument {
  const ParsedImportDocument({
    required this.fileName,
    required this.format,
    required this.suggestedGroupName,
    required this.suggestedGroupDescription,
    required this.prompts,
    this.warnings = const <String>[],
    this.isPrompterExport = false,
  });

  final String fileName;
  final PromptImportFormat format;
  final String suggestedGroupName;
  final String suggestedGroupDescription;
  final List<ImportedPromptDraft> prompts;
  final List<String> warnings;
  final bool isPrompterExport;
}

enum DuplicateImportPolicy {
  skip('Skip duplicates'),
  addVersion('Add as new version'),
  keepBoth('Import as new');

  const DuplicateImportPolicy(this.label);

  final String label;
}

@immutable
class SortedImportPlan {
  const SortedImportPlan({
    required this.document,
    required this.prompts,
    this.matchedGroup,
    this.proposedNewGroupName,
    this.proposedNewGroupDescription = '',
  });

  final ParsedImportDocument document;
  final List<ImportedPromptDraft> prompts;
  final PromptGroup? matchedGroup;
  final String? proposedNewGroupName;
  final String proposedNewGroupDescription;

  int get duplicateCount =>
      prompts.where((ImportedPromptDraft p) => p.isDuplicate).length;
}
