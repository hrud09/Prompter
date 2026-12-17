import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/local_image_view.dart';

/// Full-screen image viewer: swipe between images, pinch or double-tap to
/// zoom, drag down to dismiss.
class ImageViewerScreen extends StatefulWidget {
  const ImageViewerScreen({
    super.key,
    required this.imageFileNames,
    this.initialIndex = 0,
    this.heroTag,
  });

  final List<String> imageFileNames;
  final int initialIndex;

  /// Hero tag for the initially shown image, if it came from a hero.
  final Object? heroTag;

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  final Map<int, TransformationController> _zoom =
      <int, TransformationController>{};
  double _dragOffset = 0;
  bool _isZoomed = false;
  bool _chromeVisible = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(
      0,
      widget.imageFileNames.length - 1,
    );
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final TransformationController c in _zoom.values) {
      c.dispose();
    }
    super.dispose();
  }

  TransformationController _zoomFor(int index) => _zoom.putIfAbsent(index, () {
    final TransformationController c = TransformationController();
    c.addListener(() {
      final bool zoomed = c.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _isZoomed && index == _currentIndex) {
        setState(() => _isZoomed = zoomed);
      }
    });
    return c;
  });

  void _toggleZoom(int index, TapDownDetails? details) {
    final TransformationController c = _zoomFor(index);
    if (c.value.getMaxScaleOnAxis() > 1.01) {
      c.value = Matrix4.identity();
    } else {
      final Offset p = details?.localPosition ?? Offset.zero;
      c.value = Matrix4.identity()
        ..translateByDouble(-p.dx, -p.dy, 0, 1)
        ..scaleByDouble(2.5, 2.5, 1, 1);
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragOffset.abs() > 120 ||
        details.velocity.pixelsPerSecond.dy.abs() > 900) {
      Navigator.of(context).pop();
    } else {
      setState(() => _dragOffset = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int total = widget.imageFileNames.length;
    final double progress = (_dragOffset.abs() / 400).clamp(0, 1);
    TapDownDetails? lastDoubleTap;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 1 - progress),
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _chromeVisible = !_chromeVisible),
                onVerticalDragUpdate: _isZoomed
                    ? null
                    : (DragUpdateDetails d) =>
                          setState(() => _dragOffset += d.delta.dy),
                onVerticalDragEnd: _isZoomed ? null : _onDragEnd,
                child: AnimatedContainer(
                  duration: _dragOffset == 0 ? AppMotion.base : Duration.zero,
                  curve: AppMotion.standard,
                  transform: Matrix4.translationValues(0, _dragOffset, 0)
                    ..scaleByDouble(
                      1 - progress * 0.15,
                      1 - progress * 0.15,
                      1,
                      1,
                    ),
                  transformAlignment: Alignment.center,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: total,
                    physics: _isZoomed
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    onPageChanged: (int index) => setState(() {
                      _currentIndex = index;
                      _isZoomed = false;
                    }),
                    itemBuilder: (BuildContext context, int index) {
                      Widget image = LocalImageView(
                        fileName: widget.imageFileNames[index],
                        fit: BoxFit.contain,
                      );
                      if (widget.heroTag != null &&
                          index == widget.initialIndex) {
                        image = Hero(tag: widget.heroTag!, child: image);
                      }
                      return GestureDetector(
                        onDoubleTapDown: (TapDownDetails d) =>
                            lastDoubleTap = d,
                        onDoubleTap: () => _toggleZoom(index, lastDoubleTap),
                        child: InteractiveViewer(
                          transformationController: _zoomFor(index),
                          minScale: 1,
                          maxScale: 5,
                          child: Center(child: image),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: _chromeVisible && progress < 0.2 ? 1 : 0,
              duration: AppMotion.of(context, AppMotion.base),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: Colors.white,
                        tooltip: 'Close',
                      ),
                      const Spacer(),
                      if (total > 1)
                        Container(
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${_currentIndex + 1} / $total',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (total > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  child: AnimatedOpacity(
                    opacity: _chromeVisible && progress < 0.2 ? 1 : 0,
                    duration: AppMotion.of(context, AppMotion.base),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          for (int i = 0; i < total; i++)
                            AnimatedContainer(
                              duration: AppMotion.of(context, AppMotion.base),
                              curve: AppMotion.standard,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _currentIndex ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: i == _currentIndex ? 1 : 0.4,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
