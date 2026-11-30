import 'package:flutter/material.dart';

/// A single entrance that stays settled when its content rebuilds.
class EntranceMotion extends StatelessWidget {
  const EntranceMotion({
    super.key,
    required this.child,
    required this.duration,
    this.startScale = 1,
    this.rise = 0,
  });

  final Widget child;
  final Duration duration;
  final double startScale;
  final double rise;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, progress, content) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, rise * (1 - progress)),
          child: Transform.scale(
            scale: startScale + (1 - startScale) * progress,
            child: content,
          ),
        ),
      ),
    );
  }
}
