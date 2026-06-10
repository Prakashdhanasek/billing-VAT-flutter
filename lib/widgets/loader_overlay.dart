import 'dart:math' as math show sin, pi;
import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Singleton class to manage a fullscreen loader overlay.
class LoaderOverlay {
  static final LoaderOverlay _instance = LoaderOverlay._internal();
  factory LoaderOverlay() => _instance;
  LoaderOverlay._internal();

  static OverlayEntry? _overlayEntry;
  static bool _isVisible = false;

  /// Shows the loading overlay with optional background color and custom loader.
  static void show(
    BuildContext context, {
    Color? backgroundColor,
    Widget? loader,
  }) {
    if (_isVisible) return;

    final overlay = Overlay.of(context);

    _overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          ModalBarrier(
            dismissible: false,
            color: backgroundColor ?? Colors.white.withOpacity(0.06),
          ),
          Center(
            child:
                loader ??
                SpinKitFadingCircle(color: AppColors.primaryBlueColor),
          ),
        ],
      ),
    );

    overlay.insert(_overlayEntry!);
    _isVisible = true;
  }

  /// Hides the loading overlay.
  static void hide() {
    if (!_isVisible) return;
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isVisible = false;
  }
}

/// Animated circular loading spinner with fading effect.
class SpinKitFadingCircle extends StatefulWidget {
  const SpinKitFadingCircle({
    super.key,
    this.color,
    this.size = 50.0,
    this.itemSize,
    this.itemCount = 12,
    this.itemBuilder,
    this.duration = const Duration(milliseconds: 1200),
    this.controller,
  }) : assert(
         (itemBuilder != null) || (color != null),
         'You must specify either an itemBuilder or a color',
       );

  final Color? color;
  final double size;
  final double? itemSize;
  final int itemCount;
  final IndexedWidgetBuilder? itemBuilder;
  final Duration duration;
  final AnimationController? controller;

  @override
  State<SpinKitFadingCircle> createState() => _SpinKitFadingCircleState();
}

class _SpinKitFadingCircleState extends State<SpinKitFadingCircle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ??
        AnimationController(vsync: this, duration: widget.duration);
    _controller.repeat();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double itemSize = widget.itemSize ?? widget.size * 0.15;

    return Center(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          children: List.generate(widget.itemCount, (i) {
            final double angle =
                (360 / widget.itemCount) * i * 0.0174533; // degrees to radians
            return Positioned.fill(
              child: Transform(
                transform: Matrix4.rotationZ(angle),
                alignment: Alignment.center,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FadeTransition(
                    opacity: DelayTween(
                      begin: 0.0,
                      end: 1.0,
                      delay: i / widget.itemCount,
                    ).animate(_controller),
                    child: SizedBox(
                      width: itemSize,
                      height: itemSize,
                      child:
                          widget.itemBuilder?.call(context, i) ??
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: widget.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Tween with a delay phase using sine wave for smoother animation.
class DelayTween extends Tween<double> {
  DelayTween({super.begin, super.end, required this.delay});

  final double delay;

  @override
  double lerp(double t) {
    final double adjustedT = (math.sin((t - delay) * 2 * math.pi) + 1) / 2;
    return super.lerp(adjustedT);
  }

  @override
  double evaluate(Animation<double> animation) => lerp(animation.value);
}
