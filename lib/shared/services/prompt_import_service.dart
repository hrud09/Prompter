import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

import '../../data/repositories/prompt_group_repository.dart';
import '../../data/repositories/prompt_repository.dart';
import '../../data/repositories/prompt_version_repository.dart';
import '../../models/prompt.dart';
import '../../models/prompt_group.dart';
import '../../models/prompt_version.dart';
import 'import/document_block.dart';
import 'import/document_text_extractor.dart';
import 'import/imported_prompt_draft.dart';
import 'import/prompt_document_parser.dart';
import 'import/prompt_import_sorter.dart';

class PromptImportException implements Exception {
  const PromptImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PickedImportFile {
  const PickedImportFile({required this.fileName, required this.bytes});

  final String fileName;
  final Uint8List bytes;
}

abstract class DeviceFileImporter {
  Future<PickedImportFile?> pickPromptFile();
}

class FilePickerDeviceFileImporter implements DeviceFileImporter {
  const FilePickerDeviceFileImporter();

  @override
  Future<PickedImportFile?> pickPromptFile() async {
    final List<PlatformFile> files = await FilePicker.pickFiles(
      dialogTitle: 'Import Prompts',
      type: FileType.custom,
      allowedExtensions: PromptImportFormat.supportedExtensions,
    );
    if (files.isEmpty) {
      return null;
    }
    final PlatformFile file = files.first;
    final Uint8List bytes = await file.xFile.readAsBytes();
    return PickedImportFile(fileName: file.name, bytes: bytes);
  }
}

class PromptImportCommitResult {
  const PromptImportCommitResult({
    required this.importedCount,
    required this.addedVersionsCount,
    required this.skippedCount,
    this.createdGroupName,
  });

  final int importedCount;
  final int addedVersionsCount;
  final int skippedCount;
  final String? createdGroupName;

  int get totalApplied => importedCount + addedVersionsCount;
}

class PromptImportService {
  PromptImportService({
    required PromptRepository promptRepository,
    required PromptVersionRepository versionRepository,
    required PromptGroupRepository groupRepository,
    DeviceFileImporter? fileImporter,
    DocumentTextExtractor? extractor,
    PromptDocumentParser? parser,
    PromptImportSorter? sorter,
    Uuid? uuid,
  }) : _promptRepository = promptRepository,
       _versionRepository = versionRepository,
       _groupRepository = groupRepository,
       _fileImporter = fileImporter ?? const FilePickerDeviceFileImporter(),
       _extractor = extractor ?? const DocumentTextExtractor(),
       _parser = parser ?? const PromptDocumentParser(),
       _sorter = sorter ?? const PromptImportSorter(),
       _uuid = uuid ?? const Uuid();

  final PromptRepository _promptRepository;
  final PromptVersionRepository _versionRepository;
  final PromptGroupRepository _groupRepository;
  final DeviceFileImporter _fileImporter;
  final DocumentTextExtractor _extractor;
  final PromptDocumentParser _parser;
  final PromptImportSorter _sorter;
  final Uuid _uuid;

  /// Opens the system file picker, extracts and parses the file, and returns
  /// a [SortedImportPlan], or `null` if the user cancelled.
  Future<SortedImportPlan?> pickAndAnalyzeFile() async {
    final PickedImportFile? picked;
    try {
      picked = await _fileImporter.pickPromptFile();
    } on PromptImportException {
      rethrow;
    } on Object {
      throw const PromptImportException('Could not open the file picker.');
    }
    if (picked == null) {
      return null;
    }
    return analyzeBytes(fileName: picked.fileName, bytes: picked.bytes);
  }

  /// Extracts, parses, and auto-sorts [bytes] against the current library.
  Future<SortedImportPlan> analyzeBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    try {
      final ExtractedDocument extracted = _extractor.extract(
        fileName: fileName,
        bytes: bytes,
      );
      final ParsedImportDocument parsed = _parser.parse(extracted);
      final List<PromptGroup> existingGroups = await _groupRepository.fetchAll();
      final List<Prompt> existingPrompts = await _promptRepository.fetchAll();

      return _sorter.sort(
        document: parsed,
        existingGroups: existingGroups,
        existingPrompts: existingPrompts,
      );
    } on DocumentExtractionException catch (error) {
      throw PromptImportException(error.message);
    } on PromptImportException {
      rethrow;
    } on Object {
      throw const PromptImportException(
        'Could not parse prompts from the selected file.',
      );
    }
  }

  /// Persists the selected drafts into SQLite, creating a new group if needed.
  Future<PromptImportCommitResult> commitImport({
    required List<ImportedPromptDraft> drafts,
    required DuplicateImportPolicy duplicatePolicy,
    String? targetExistingGroupId,
    String? newGroupName,
    String newGroupDescription = '',
  }) async {
    final DateTime now = DateTime.now();
    String? resolvedGroupId = targetExistingGroupId;
    String? createdGroupName;

    if (resolvedGroupId == null &&
        newGroupName != null &&
        newGroupName.trim().isNotEmpty) {
      final String trimmedName = newGroupName.trim();
      final PromptGroup newGroup = PromptGroup(
        id: _uuid.v4(),
        name: trimmedName,
        description: newGroupDescription.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await _groupRepository.save(newGroup);
      resolvedGroupId = newGroup.id;
      createdGroupName = trimmedName;
    }

    int importedCount = 0;
    int addedVersionsCount = 0;
    int skippedCount = 0;

    final Map<String, PromptGroup> existingGroupsByName =
        <String, PromptGroup>{};
    for (final PromptGroup g in await _groupRepository.fetchAll()) {
      existingGroupsByName[g.name.trim().toLowerCase()] = g;
    }

    for (final ImportedPromptDraft draft in drafts) {
      if (!draft.selected) {
        continue;
      }

      if (draft.isDuplicate) {
        switch (duplicatePolicy) {
          case DuplicateImportPolicy.skip:
            skippedCount++;
            continue;
          case DuplicateImportPolicy.addVersion:
            final String targetId = draft.duplicateOfPromptId!;
            final List<PromptVersion> existingVersions =
                await _versionRepository.fetchForPrompt(targetId);
            int nextIndex = existingVersions.length;
            final List<PromptVersion> newVersions = <PromptVersion>[];
            for (final ImportedVersionDraft v in draft.versions) {
              newVersions.add(
                PromptVersion(
                  id: _uuid.v4(),
                  promptId: targetId,
                  label: 'v${nextIndex + 1}',
                  orderIndex: nextIndex,
                  promptText: v.promptText,
                  customInputs: v.customInputs,
                  createdAt: now,
                  updatedAt: now,
                ),
              );
              nextIndex++;
            }
            if (newVersions.isNotEmpty) {
              await _versionRepository.saveAll(newVersions);
              addedVersionsCount++;
            }
            continue;
          case DuplicateImportPolicy.keepBoth:
            break;
        }
      }

      final String promptId = _uuid.v4();
      final Prompt prompt = Prompt(
        id: promptId,
        title: draft.title.trim().isEmpty
            ? 'Untitled Prompt'
            : draft.title.trim(),
        description: draft.description.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await _promptRepository.save(prompt);

      final List<PromptVersion> versions = <PromptVersion>[];
      for (int i = 0; i < draft.versions.length; i++) {
        final ImportedVersionDraft v = draft.versions[i];
        versions.add(
          PromptVersion(
            id: _uuid.v4(),
            promptId: promptId,
            label: v.label.trim().isEmpty ? 'v${i + 1}' : v.label.trim(),
            orderIndex: i,
            promptText: v.promptText,
            customInputs: v.customInputs,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      if (versions.isNotEmpty) {
        await _versionRepository.saveAll(versions);
      }

      final Set<String> groupIdsToAssign = <String>{};
      if (resolvedGroupId != null) {
        groupIdsToAssign.add(resolvedGroupId);
      }
      // Preserve per-prompt groups from Prompter export files if present.
      for (final String name in draft.groupNames) {
        final String key = name.trim().toLowerCase();
        if (key.isEmpty) {
          continue;
        }
        PromptGroup? group = existingGroupsByName[key];
        if (group == null) {
          group = PromptGroup(
            id: _uuid.v4(),
            name: name.trim(),
            createdAt: now,
            updatedAt: now,
          );
          await _groupRepository.save(group);
          existingGroupsByName[key] = group;
        }
        groupIdsToAssign.add(group.id);
      }

      if (groupIdsToAssign.isNotEmpty) {
        await _groupRepository.setGroupsForPrompt(promptId, groupIdsToAssign);
      }

      importedCount++;
    }

    return PromptImportCommitResult(
      importedCount: importedCount,
      addedVersionsCount: addedVersionsCount,
      skippedCount: skippedCount,
      createdGroupName: createdGroupName,
    );
  }
}
