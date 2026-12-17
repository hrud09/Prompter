import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// An icon button whose icon morphs into a check for a moment after
/// [onPressed] runs.
class CopyIconButton extends StatefulWidget {
  const CopyIconButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Copy prompt',
  });

  final Future<void> Function() onPressed;
  final String tooltip;

  @override
  State<CopyIconButton> createState() => _CopyIconButtonState();
}

class _CopyIconButtonState extends State<CopyIconButton> {
  bool _done = false;
  Timer? _timer;

  Future<void> _handle() async {
    await widget.onPressed();
    if (!mounted) {
      return;
    }
    setState(() => _done = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _done = false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = AppPalette.of(context);
    return IconButton(
      tooltip: widget.tooltip,
      onPressed: _handle,
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.base),
        transitionBuilder: (Widget child, Animation<double> animation) =>
            ScaleTransition(
              scale: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutBack,
              ),
              child: FadeTransition(opacity: animation, child: child),
            ),
        child: _done
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey<bool>(true),
                color: palette.success,
              )
            : const Icon(
                Icons.copy_rounded,
                key: ValueKey<bool>(false),
                size: 20,
              ),
      ),
    );
  }
}
