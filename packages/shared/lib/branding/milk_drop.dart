import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The app logo: a white milk drop with a small highlight. The numbers are the
/// same as in tools/make_icons.py (which draws the launcher icons), so the
/// icon on the home screen and the splash animation are one design.
class MilkDropPainter extends CustomPainter {
  MilkDropPainter({this.color = Colors.white, this.highlight = const Color(0xFFBBDEFB)});

  final Color color;
  final Color highlight;

  static const _tip = Offset(0.5, 0.12);
  static const _center = Offset(0.5, 0.64);
  static const _r = 0.29;

  @override
  void paint(Canvas canvas, Size size) {
    // Work in a unit square, then scale: the drop spans y 0.12–0.93, x 0.21–0.79.
    canvas.save();
    canvas.scale(size.width, size.height);

    final drop = Path()
      ..moveTo(_tip.dx, _tip.dy)
      ..cubicTo(0.56, 0.30, 0.79, 0.44, 0.79, 0.64) // right shoulder
      ..arcTo(Rect.fromCircle(center: _center, radius: _r), 0, math.pi, false) // round bottom
      ..cubicTo(0.21, 0.44, 0.44, 0.30, _tip.dx, _tip.dy) // left shoulder
      ..close();
    canvas.drawPath(drop, Paint()..color = color..isAntiAlias = true);

    final arc = Rect.fromCircle(center: _center, radius: 0.19);
    canvas.drawArc(
      arc,
      108 * math.pi / 180,
      56 * math.pi / 180,
      false,
      Paint()
        ..color = highlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.035
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(MilkDropPainter old) => old.color != color || old.highlight != highlight;
}

/// Animated launch screen: the drop falls in and squashes, a ripple spreads,
/// then the app name and tagline fade up. Purely visual; it knows nothing about login.
class AnimatedSplash extends StatefulWidget {
  const AnimatedSplash({super.key, required this.title, required this.tagline, this.background = const Color(0xFF1565C0)});

  final String title;
  final String tagline;
  final Color background;

  @override
  State<AnimatedSplash> createState() => _AnimatedSplashState();
}

class _AnimatedSplashState extends State<AnimatedSplash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..forward();

  // One timeline (0..1), cut into overlapping steps.
  late final Animation<double> _fall = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.40, curve: Curves.bounceOut));
  late final Animation<double> _ripple = CurvedAnimation(parent: _c, curve: const Interval(0.30, 0.75, curve: Curves.easeOut));
  late final Animation<double> _text = CurvedAnimation(parent: _c, curve: const Interval(0.50, 0.90, curve: Curves.easeOutCubic));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const logo = 120.0;
    return ColoredBox(
      color: widget.background,
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final fall = _fall.value; // 0 = above the screen, 1 = landed
            final ripple = _ripple.value;
            final text = _text.value;
            // The drop slides down from 160 px above its resting spot and fades in.
            final dy = -160 * (1 - fall);
            final opacity = (fall * 2).clamp(0.0, 1.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 260,
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Ripple ring spreading from where the drop lands.
                      if (ripple > 0 && ripple < 1)
                        Positioned(
                          bottom: 20,
                          child: Container(
                            width: 40 + 200 * ripple,
                            height: 10 + 40 * ripple,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.6 * (1 - ripple)), width: 2),
                            ),
                          ),
                        ),
                      Transform.translate(
                        offset: Offset(0, dy),
                        child: Opacity(
                          opacity: opacity,
                          child: SizedBox(width: logo, height: logo, child: CustomPaint(painter: MilkDropPainter())),
                        ),
                      ),
                    ],
                  ),
                ),
                Opacity(
                  opacity: text,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - text)),
                    child: Column(
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 0.5, decoration: TextDecoration.none),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.tagline,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, fontWeight: FontWeight.w400, decoration: TextDecoration.none),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Puts [AnimatedSplash] on top of the app for at least [minimum], then fades it
/// out. The app (router, login check) keeps loading underneath, so the splash
/// never delays anything beyond that minimum. Use it in MaterialApp's `builder`.
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    required this.title,
    required this.tagline,
    this.background = const Color(0xFF1565C0),
    this.minimum = const Duration(milliseconds: 2400),
  });

  final Widget? child;
  final String title;
  final String tagline;
  final Color background;
  final Duration minimum;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _showing = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.minimum, () {
      if (mounted) setState(() => _showing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.child != null) widget.child!,
        IgnorePointer(
          ignoring: !_showing,
          child: AnimatedOpacity(
            opacity: _showing ? 1 : 0,
            duration: const Duration(milliseconds: 400),
            child: AnimatedSplash(title: widget.title, tagline: widget.tagline, background: widget.background),
          ),
        ),
      ],
    );
  }
}
