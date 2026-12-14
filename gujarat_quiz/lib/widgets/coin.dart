import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// The signature layered gold coin — rim, face, dashed groove, embossed "G", highlight.
class Coin extends StatelessWidget {
  final double size;
  final bool glow;
  const Coin({super.key, this.size = 24, this.glow = false});

  @override
  Widget build(BuildContext context) {
    final c = CustomPaint(size: Size.square(size), painter: _CoinPainter());
    if (!glow) return c;
    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
        BoxShadow(color: const Color(0xFFE79E1F).withValues(alpha: 0.55), blurRadius: 24),
      ]),
      child: c,
    );
  }
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 40;
    canvas.scale(k);
    const c = Offset(20, 20);
    // rim
    canvas.drawCircle(
        c, 19,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFFFD76A), Color(0xFFC48718)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)
              .createShader(const Rect.fromLTWH(0, 0, 40, 40)));
    // face
    canvas.drawCircle(
        c, 15.5,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            radius: 0.9,
            colors: [Color(0xFFFFE8A8), Color(0xFFF4C13A), Color(0xFFB4791A)],
            stops: [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: 15.5)));
    canvas.drawCircle(c, 15.5, Paint()..style = PaintingStyle.stroke..strokeWidth = 0.6..color = const Color(0xFF8B5A0F));
    // dashed groove
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.4
      ..color = const Color(0xFF8B5A0F).withValues(alpha: 0.35);
    const r = 14.0;
    const dashes = 35;
    for (var i = 0; i < dashes; i++) {
      final a0 = i * 2 * math.pi / dashes;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a0, (2 * math.pi / dashes) * 0.4, false, groove);
    }
    // G glyph
    final tp = TextPainter(
      text: TextSpan(
          text: 'G',
          style: GoogleFonts.fraunces(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF6B3E05), height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(20 - tp.width / 2, 20 - tp.height / 2 + 0.5));
    // highlight
    canvas.drawOval(Rect.fromCenter(center: const Offset(14, 13), width: 10, height: 6),
        Paint()..color = Colors.white.withValues(alpha: 0.45));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Spinning coin (rotateY) — used in the +30 coin pop.
class SpinningCoin extends StatefulWidget {
  final double size;
  const SpinningCoin({super.key, this.size = 24});
  @override
  State<SpinningCoin> createState() => _SpinningCoinState();
}

class _SpinningCoinState extends State<SpinningCoin> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()..rotateY(_c.value * 2 * math.pi),
          child: child,
        ),
        child: Coin(size: widget.size),
      );
}

/// Gentle up/down bob (coin-float keyframes).
class Floating extends StatefulWidget {
  final Widget child;
  final Duration period;
  final double amp;
  const Floating({super.key, required this.child, this.period = const Duration(milliseconds: 2500), this.amp = 10});
  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period)..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -widget.amp * (0.5 - 0.5 * math.cos(_c.value * 2 * math.pi))),
          child: child,
        ),
        child: widget.child,
      );
}

/// Radial burst of coins for big wins.
class CoinBurst extends StatefulWidget {
  final int count;
  final double distance;
  const CoinBurst({super.key, this.count = 12, this.distance = 140});
  @override
  State<CoinBurst> createState() => _CoinBurstState();
}

class _CoinBurstState extends State<CoinBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: Duration(milliseconds: 1400 + widget.count * 50))..forward();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = 1400 + widget.count * 50;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: List.generate(widget.count, (i) {
            final start = i * 50 / totalMs;
            final end = (i * 50 + 1400) / totalMs;
            final p = Curves.easeOutCubic.transform(((_c.value - start) / (end - start)).clamp(0.0, 1.0));
            final a = i / widget.count * 2 * math.pi;
            return Transform.translate(
              offset: Offset(math.cos(a) * widget.distance * p, math.sin(a) * widget.distance * p),
              child: Opacity(
                opacity: (1 - p).clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.4 + 0.4 * p, child: const Coin(size: 28)),
              ),
            );
          }),
        ),
      ),
    );
  }
}
