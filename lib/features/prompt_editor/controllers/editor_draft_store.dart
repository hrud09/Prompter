import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Text of an unsaved new prompt, kept so an accidental close or crash
/// doesn't lose work. Images aren't included.
class EditorDraft {
  const EditorDraft({
    required this.title,
    required this.description,
    required this.promptText,
  });

  factory EditorDraft.fromJson(Map<String, Object?> json) => EditorDraft(
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    promptText: json['promptText'] as String? ?? '',
  );

  final String title;
  final String description;
  final String promptText;

  bool get isEmpty =>
      title.trim().isEmpty &&
      description.trim().isEmpty &&
      promptText.trim().isEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
    'title': title,
    'description': description,
    'promptText': promptText,
  };
}

class EditorDraftStore {
  const EditorDraftStore._();

  static const String _key = 'editor.newPromptDraft';

  static Future<EditorDraft?> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key);
      if (raw == null) {
        return null;
      }
      final EditorDraft draft = EditorDraft.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
      return draft.isEmpty ? null : draft;
    } on Object {
      return null;
    }
  }

  static Future<void> save(EditorDraft draft) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (draft.isEmpty) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, jsonEncode(draft.toJson()));
      }
    } on Object {
      // Drafts are best-effort.
    }
  }

  static Future<void> clear() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } on Object {
      // Drafts are best-effort.
    }
  }
}
