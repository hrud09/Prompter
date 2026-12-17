import 'package:flutter/material.dart';

import '../../../shared/services/image_picker_service.dart';
import '../../../shared/widgets/app_sheet.dart';

Future<PromptImageSource?> showImageSourceSheet(
  BuildContext context, {
  required String title,
  required bool allowCamera,
}) {
  return showActionSheet<PromptImageSource>(
    context,
    title: title,
    actions: <SheetAction<PromptImageSource>>[
      const SheetAction<PromptImageSource>(
        value: PromptImageSource.gallery,
        label: 'Choose from library',
        icon: Icons.photo_library_outlined,
      ),
      if (allowCamera)
        const SheetAction<PromptImageSource>(
          value: PromptImageSource.camera,
          label: 'Take photo',
          icon: Icons.photo_camera_outlined,
        ),
    ],
  );
}
