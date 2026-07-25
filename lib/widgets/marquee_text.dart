import 'package:flutter/material.dart';

/// A single-line label that auto-scrolls slowly if it's too long to fit
/// its box, and renders as a perfectly ordinary [Text] otherwise.
///
/// Cheap by construction: the overflow check runs once per layout pass
/// via [TextPainter], and an [AnimationController] is only created when
/// there's actually something to scroll — most names fit and never pay
/// for an animation at all. For the ones that do scroll, there's no
/// extra "visible area" bookkeeping needed: this widget only exists
/// while its parent tile is built, and `GridView.builder`/`ListView`
/// already dispose off-screen tiles (outside their cache extent), which
/// tears down this widget's `AnimationController` along with them. So
/// only names actually near the viewport ever animate.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;
  double _overflowPx = 0;

  void _ensureController(double overflowPx) {
    if (_ctrl != null) return;
    _overflowPx = overflowPx;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (1400 + overflowPx * 28).clamp(2600, 6000).round(),
      ),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          textDirection: Directionality.of(context),
          maxLines: 1,
        )..layout();

        final overflowPx = painter.width - constraints.maxWidth;
        if (overflowPx <= 0.5) {
          return Text(
            widget.text,
            style: widget.style,
            textAlign: widget.textAlign,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }

        _ensureController(overflowPx);
        final curved = CurvedAnimation(
          parent: _ctrl!,
          // Flat at both ends so the name visibly pauses before each
          // slow pass instead of scrolling continuously.
          curve: const Interval(0.12, 0.88, curve: Curves.easeInOut),
        );
        return ClipRect(
          child: AnimatedBuilder(
            animation: curved,
            builder: (_, child) => Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: Offset(-_overflowPx * curved.value, 0),
                child: child,
              ),
            ),
            child: Text(
              widget.text,
              style: widget.style,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        );
      },
    );
  }
}
