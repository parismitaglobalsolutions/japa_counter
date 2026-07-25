import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Tactile press feedback — child shrinks slightly on tap-down, springs
/// back on release. Use on every interactive card or tile so the app
/// feels alive on touch.
///
/// Wrap any tappable widget:
///
///   PressScale(
///     onTap: () => Navigator.push(...),
///     child: MyCard(...),
///   )
///
/// The default 0.97 scale is calibrated to feel tactile without
/// pixel-snapping issues. Bump [scale] to 0.94 for hero cards if you
/// want a stronger effect.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final Duration duration;
  final BorderRadius? borderRadius;

  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.duration = AppSpec.pressScale,
    this.borderRadius,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: widget.duration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
