import 'dart:io';
import 'dart:typed_data';

import '../../app/app_info.dart';
import '../../data/repositories/prompt_repository.dart';
import '../../data/repositories/prompt_version_repository.dart';
import '../../models/prompt.dart';
import '../../models/prompt_version.dart';
import 'device_file_saver.dart';
import 'image_storage_service.dart';
import 'prompt_docx_builder.dart';

class PromptExportException implements Exception {
  const PromptExportException(this.message);

  final String message;

  @override
  String toString() => message;
}

enum PromptExportStatus {
  exported,
  cancelled,
  empty,
}

class PromptExportResult {
  const PromptExportResult({
    required this.status,
    this.promptCount = 0,
    this.savedPath,
  });

  final PromptExportStatus status;
  final int promptCount;
  final String? savedPath;
}

class PromptExportService {
  PromptExportService({
    required PromptRepository promptRepository,
    required PromptVersionRepository versionRepository,
    required ImageStorageService imageStorage,
    DeviceFileSaver? fileSaver,
    PromptDocxBuilder? docxBuilder,
  })  : _promptRepository = promptRepository,
        _versionRepository = versionRepository,
        _imageStorage = imageStorage,
        _fileSaver = fileSaver ?? const FilePickerDeviceFileSaver(),
        _docxBuilder = docxBuilder ?? const PromptDocxBuilder();

  final PromptRepository _promptRepository;
  final PromptVersionRepository _versionRepository;
  final ImageStorageService _imageStorage;
  final DeviceFileSaver _fileSaver;
  final PromptDocxBuilder _docxBuilder;

  Future<PromptExportResult> exportAllToDocx() async {
    try {
      final List<Prompt> prompts = await _promptRepository.fetchAll();
      if (prompts.isEmpty) {
        return const PromptExportResult(status: PromptExportStatus.empty);
      }

      final Map<String, List<PromptVersion>> versionsByPromptId =
          await _versionRepository.fetchAllGroupedByPromptId();

      final List<ExportablePrompt> exportables = prompts
          .map(
            (Prompt prompt) => ExportablePrompt(
              prompt: prompt,
              versions: versionsByPromptId[prompt.id] ?? const <PromptVersion>[],
            ),
          )
          .toList(growable: false);

      final DateTime now = DateTime.now();
      final Uint8List docxBytes = await _docxBuilder.build(
        prompts: exportables,
        exportedAt: now,
        appName: AppInfo.name,
        loadImageBytes: _loadImageBytes,
      );

      final String fileName = _defaultFileName(now);
      final String? savedPath = await _fileSaver.saveDocx(
        fileName: fileName,
        bytes: docxBytes,
      );

      if (savedPath == null) {
        return PromptExportResult(
          status: PromptExportStatus.cancelled,
          promptCount: prompts.length,
        );
      }

      return PromptExportResult(
        status: PromptExportStatus.exported,
        promptCount: prompts.length,
        savedPath: savedPath,
      );
    } on PromptExportException {
      rethrow;
    } on Object {
      throw const PromptExportException('Could not export prompts to a DOCX file.');
    }
  }

  Future<Uint8List?> _loadImageBytes(String fileName) async {
    final File? file = _imageStorage.tryFileFor(fileName);
    if (file == null || !await file.exists()) {
      return null;
    }
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  String _defaultFileName(DateTime dateTime) {
    final String y = dateTime.year.toString().padLeft(4, '0');
    final String m = dateTime.month.toString().padLeft(2, '0');
    final String d = dateTime.day.toString().padLeft(2, '0');
    return 'prompter_export_$y-$m-$d.docx';
  }
}
