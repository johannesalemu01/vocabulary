import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Fades in while rising 16px, after [delay]. Skipped when the OS asks for reduced motion.
class FadeRise extends StatefulWidget {
  const FadeRise({super.key, required this.child, this.delay = Duration.zero});

  /// Delay for the n-th item in a staggered group (80ms apart).
  FadeRise.staggered(int index, {super.key, required this.child})
      : delay = Duration(milliseconds: 80 * index);

  final Widget child;
  final Duration delay;

  @override
  State<FadeRise> createState() => _FadeRiseState();
}

class _FadeRiseState extends State<FadeRise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, 16 * (1 - _curve.value)), child: child),
      ),
    );
  }
}

/// A gently pulsing placeholder block for loading states.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 12});

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(widget.radius)),
    );
    if (MediaQuery.disableAnimationsOf(context)) return box;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.55, end: 1).animate(_controller),
      child: box,
    );
  }
}
