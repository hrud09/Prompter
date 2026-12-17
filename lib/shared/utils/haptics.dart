import 'dart:async';

import 'package:flutter/services.dart';

/// One place for haptic feedback so every action feels the same.
/// Fire-and-forget: never await feedback before doing the real work.
class Haptics {
  const Haptics._();

  /// Selecting a chip, tab or toggle.
  static void selection() => _fire(HapticFeedback.selectionClick);

  /// Something finished well: copied, saved, favorited.
  static void success() => _fire(HapticFeedback.lightImpact);

  /// A destructive action happened.
  static void destructive() => _fire(HapticFeedback.mediumImpact);

  /// Validation or operation failed.
  static void error() => _fire(HapticFeedback.heavyImpact);

  static void _fire(Future<void> Function() feedback) {
    unawaited(feedback().catchError((Object _) {}));
  }
}
