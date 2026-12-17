import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

abstract class DeviceFileSaver {
  /// Opens a save dialog on the device and writes [bytes] to the chosen location.
  /// Returns the saved file path if saved, or `null` if the user cancelled.
  Future<String?> saveDocx({
    required String fileName,
    required Uint8List bytes,
  });
}

class FilePickerDeviceFileSaver implements DeviceFileSaver {
  const FilePickerDeviceFileSaver();

  @override
  Future<String?> saveDocx({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final Uri? savedUri = await FilePicker.saveFile(
      dialogTitle: 'Export Prompts',
      fileName: fileName,
      bytes: bytes,
    );
    return savedUri?.toString();
  }
}
