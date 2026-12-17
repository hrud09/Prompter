import 'package:flutter/foundation.dart';

enum PromptImportFormat {
  docx('DOCX'),
  pdf('PDF'),
  doc('DOC'),
  md('Markdown'),
  txt('Text');

  const PromptImportFormat(this.label);

  final String label;

  static const List<String> supportedExtensions = <String>[
    'docx',
    'pdf',
    'doc',
    'txt',
    'text',
    'md',
  ];

  static PromptImportFormat? fromExtension(String extension) {
    final String normalized = extension.trim().toLowerCase().replaceFirst(
      RegExp(r'^\.'),
      '',
    );
    return switch (normalized) {
      'docx' => PromptImportFormat.docx,
      'pdf' => PromptImportFormat.pdf,
      'doc' => PromptImportFormat.doc,
      'md' || 'markdown' => PromptImportFormat.md,
      'txt' || 'text' => PromptImportFormat.txt,
      _ => null,
    };
  }
}

enum DocumentBlockType {
  title,
  heading1,
  heading2,
  heading3,
  paragraph,
  listItem,
  divider,
}

@immutable
class DocumentBlock {
  const DocumentBlock({
    required this.type,
    required this.text,
  });

  final DocumentBlockType type;
  final String text;
}

@immutable
class ExtractedDocument {
  const ExtractedDocument({
    required this.fileName,
    required this.format,
    required this.blocks,
    this.warnings = const <String>[],
  });

  final String fileName;
  final PromptImportFormat format;
  final List<DocumentBlock> blocks;
  final List<String> warnings;
}
