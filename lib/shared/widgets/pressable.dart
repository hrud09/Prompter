import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// A tappable surface with a springy press scale, ink ripple, hover and
/// focus highlight, and button semantics. Use it for custom tappable
/// surfaces (cards, tiles). Regular buttons already have feedback: don't
/// wrap them.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadius.card)),
    this.pressedScale = 0.97,
    this.semanticLabel,
    this.color = Colors.transparent,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final double pressedScale;
  final String? semanticLabel;
  final Color color;
  final bool? selected;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Duration duration = AppMotion.of(
      context,
      _pressed ? AppMotion.fast : AppMotion.base,
    );
    return Semantics(
      button: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: duration,
        curve: _pressed ? AppMotion.standard : Curves.easeOutBack,
        child: Material(
          color: widget.color,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHighlightChanged: _enabled ? _setPressed : null,
            borderRadius: widget.borderRadius,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
