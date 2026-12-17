import '../../../models/prompt.dart';
import '../../../models/prompt_group.dart';
import 'imported_prompt_draft.dart';

class PromptImportSorter {
  const PromptImportSorter();

  SortedImportPlan sort({
    required ParsedImportDocument document,
    required List<PromptGroup> existingGroups,
    required List<Prompt> existingPrompts,
  }) {
    final PromptGroup? matchedGroup = _matchGroup(
      document.suggestedGroupName,
      existingGroups,
    );

    final Map<String, Prompt> byNormalizedTitle = <String, Prompt>{};
    final Map<String, Prompt> byNormalizedBody = <String, Prompt>{};
    for (final Prompt existing in existingPrompts) {
      final String normTitle = _normalize(existing.title);
      if (normTitle.isNotEmpty) {
        byNormalizedTitle.putIfAbsent(normTitle, () => existing);
      }
      final String? previewText = existing.previewVersion?.promptText;
      if (previewText != null) {
        final String normBody = _normalize(previewText);
        if (normBody.length >= 24) {
          byNormalizedBody.putIfAbsent(normBody, () => existing);
        }
      }
    }

    final List<ImportedPromptDraft> taggedPrompts = document.prompts
        .map((ImportedPromptDraft draft) {
          final Prompt? match =
              byNormalizedTitle[_normalize(draft.title)] ??
              byNormalizedBody[_normalize(draft.primaryPromptText)];
          if (match == null) {
            return draft;
          }
          return draft.copyWith(
            duplicateOfPromptId: match.id,
            duplicateOfPromptTitle: match.title,
          );
        })
        .toList(growable: false);

    return SortedImportPlan(
      document: document,
      prompts: taggedPrompts,
      matchedGroup: matchedGroup,
      proposedNewGroupName:
          matchedGroup == null && document.suggestedGroupName.trim().isNotEmpty
              ? document.suggestedGroupName.trim()
              : null,
      proposedNewGroupDescription: document.suggestedGroupDescription.trim(),
    );
  }

  PromptGroup? _matchGroup(
    String suggestedName,
    List<PromptGroup> existingGroups,
  ) {
    final String normalizedTarget = _normalize(suggestedName);
    if (normalizedTarget.isEmpty) {
      return null;
    }

    // 1. Exact case-insensitive match.
    for (final PromptGroup group in existingGroups) {
      if (_normalize(group.name) == normalizedTarget) {
        return group;
      }
    }

    // 2. High token overlap match (e.g. "Photorealistic Prompts" vs "Photorealistic Image Prompts").
    final Set<String> targetTokens = _tokens(normalizedTarget);
    if (targetTokens.isEmpty) {
      return null;
    }

    PromptGroup? bestMatch;
    double bestScore = 0;
    for (final PromptGroup group in existingGroups) {
      final Set<String> groupTokens = _tokens(_normalize(group.name));
      if (groupTokens.isEmpty) {
        continue;
      }
      final int intersection = targetTokens.intersection(groupTokens).length;
      final int union = targetTokens.union(groupTokens).length;
      final double jaccard = intersection / union;
      if (jaccard >= 0.65 && jaccard > bestScore) {
        bestScore = jaccard;
        bestMatch = group;
      }
    }
    return bestMatch;
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Set<String> _tokens(String normalized) {
    return normalized
        .split(' ')
        .where((String t) => t.length >= 2)
        .toSet();
  }
}
