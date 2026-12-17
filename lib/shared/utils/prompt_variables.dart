/// Finds and fills `{{variable}}` placeholders in prompt text.
class PromptVariables {
  const PromptVariables._();

  static final RegExp pattern = RegExp(r'\{\{\s*([^{}]+?)\s*\}\}');

  /// Unique variable names, in order of first appearance.
  static List<String> find(String text) {
    final List<String> names = <String>[];
    for (final RegExpMatch match in pattern.allMatches(text)) {
      final String name = match.group(1)!.trim();
      if (name.isNotEmpty && !names.contains(name)) {
        names.add(name);
      }
    }
    return names;
  }

  /// Replaces each placeholder with its value. Empty values keep the
  /// placeholder so nothing is silently lost.
  static String fill(String text, Map<String, String> values) {
    return text.replaceAllMapped(pattern, (Match match) {
      final String name = match.group(1)!.trim();
      final String value = (values[name] ?? '').trim();
      return value.isEmpty ? match.group(0)! : value;
    });
  }

  /// Rough token estimate (≈4 characters per token).
  static int estimateTokens(String text) => (text.trim().length / 4).ceil();
}
