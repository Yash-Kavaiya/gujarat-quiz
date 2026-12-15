import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../data/questions.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'coin.dart';
import '../screens/shell.dart' show goTab;

extension Ctx on BuildContext {
  Tk get t => watch<AppState>().t;
  AppState get app => read<AppState>();
  void toast(String msg) {
    final t = read<AppState>().t;
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg, style: F.sans(13, w: FontWeight.w600, c: t.paper)),
        backgroundColor: t.ink,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(milliseconds: 1800),
      ));
  }
}

BoxDecoration cardDeco(Tk t, {double r = 18, Color? bg, Color? border, double bw = 1}) => BoxDecoration(
      color: bg ?? t.card,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: border ?? t.line, width: bw),
    );

/// Basic tappable with no Material ripple — matches the prototype's flat feel.
class Tap extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;
  const Tap({super.key, this.onTap, required this.child});
  @override
  Widget build(BuildContext context) =>
      GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child);
}

// ─── Buttons ─────────────────────────────────────────────────────
class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? bg, fg;
  final EdgeInsets pad;
  final double fontSize;
  final Widget? leading;
  final bool compact; // size to content (no wrapping) — for desktop rows
  const PrimaryBtn(this.label,
      {super.key, this.onTap, this.bg, this.fg, this.pad = const EdgeInsets.symmetric(horizontal: 22, vertical: 15), this.fontSize = 15, this.leading, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.3,
      child: Tap(
        onTap: onTap,
        child: Container(
          padding: pad,
          decoration: BoxDecoration(
            color: bg ?? t.ink,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: withA(t.ink, 0.13), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          alignment: compact ? null : Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[leading!, const SizedBox(width: 6)],
            if (compact)
              Text(label, style: F.sans(fontSize, w: FontWeight.w600, c: fg ?? t.paper, ls: -0.2))
            else
              Flexible(child: Text(label, textAlign: TextAlign.center, style: F.sans(fontSize, w: FontWeight.w600, c: fg ?? t.paper, ls: -0.2))),
          ]),
        ),
      ),
    );
  }
}

class SecondaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Widget? leading;
  final Color? bg, fg, border;
  final EdgeInsets pad;
  final double fontSize;
  final bool compact;
  const SecondaryBtn(this.label,
      {super.key, this.onTap, this.leading, this.bg, this.fg, this.border, this.pad = const EdgeInsets.symmetric(horizontal: 18, vertical: 15), this.fontSize = 14, this.compact = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Tap(
        onTap: onTap,
        child: Container(
          padding: pad,
          decoration: cardDeco(t, r: 14, bg: bg, border: border),
          alignment: compact ? null : Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[leading!, const SizedBox(width: 6)],
            if (compact)
              Text(label, style: F.sans(fontSize, w: FontWeight.w600, c: fg ?? t.ink))
            else
              Flexible(child: Text(label, textAlign: TextAlign.center, style: F.sans(fontSize, w: FontWeight.w600, c: fg ?? t.ink))),
          ]),
        ),
      ),
    );
  }
}

class IconBtn extends StatelessWidget {
  final String glyph;
  final VoidCallback? onTap;
  final double size;
  const IconBtn(this.glyph, {super.key, this.onTap, this.size = 36});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Tap(
      onTap: onTap,
      child: Container(
        width: size, height: size,
        decoration: cardDeco(t, r: 12),
        alignment: Alignment.center,
        child: Text(glyph, style: F.sans(size > 40 ? 20 : 14, c: t.ink)),
      ),
    );
  }
}

// ─── Pills ─────────────────────────────────────────────────────
class Pill extends StatelessWidget {
  final String icon, label;
  const Pill({super.key, required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: cardDeco(t, r: 999),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(icon, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 5),
        Text(label, style: F.sans(13, w: FontWeight.w600, c: t.ink)),
      ]),
    );
  }
}

class CoinPill extends StatelessWidget {
  final int amount;
  const CoinPill({super.key, required this.amount});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
      decoration: cardDeco(t, r: 999),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Coin(size: 22),
        const SizedBox(width: 7),
        TweenAnimationBuilder<double>(
          tween: Tween(end: amount.toDouble()),
          duration: const Duration(milliseconds: 600),
          builder: (_, v, _) => Text(inr(v.round()), style: F.mono(14, c: t.ink)),
        ),
      ]),
    );
  }
}

class ChoicePill extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final double fs;
  final EdgeInsets pad;
  const ChoicePill(this.label, this.on, this.onTap,
      {super.key, this.fs = 13, this.pad = const EdgeInsets.symmetric(horizontal: 14, vertical: 7)});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Tap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: pad,
        decoration: cardDeco(t, r: 999, bg: on ? t.ink : t.card, border: on ? t.ink : t.line),
        child: Text(label, style: F.sans(fs, w: FontWeight.w600, c: on ? t.paper : t.ink)),
      ),
    );
  }
}

// ─── Top bar ───────────────────────────────────────────────────
class TopBar extends StatelessWidget {
  final VoidCallback? onBack;
  const TopBar({super.key, this.onBack});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: Row(children: [
        if (onBack != null) ...[IconBtn('←', onTap: onBack), const SizedBox(width: 10)],
        Expanded(
          child: Tap(
            onTap: () => goTab(context, 3),
            child: Row(children: [
              Avatar(initials: app.initials, size: 38, radius: 12),
              const SizedBox(width: 10),
              Flexible(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('NAMASTE', style: F.sans(11, c: t.muted, ls: 0.5)),
                  Text(app.name, overflow: TextOverflow.ellipsis, style: F.sans(15, w: FontWeight.w600, c: t.ink, h: 1.1)),
                ]),
              ),
            ]),
          ),
        ),
        Tap(onTap: () => Navigator.of(context).pushNamed('/streak'), child: Pill(icon: '🔥', label: '${app.streak} day')),
        const SizedBox(width: 8),
        Tap(onTap: () => Navigator.of(context).pushNamed('/shop'), child: CoinPill(amount: app.coins)),
      ]),
    );
  }
}

class Avatar extends StatelessWidget {
  final String initials;
  final double size, radius;
  const Avatar({super.key, required this.initials, this.size = 40, double? radius}) : radius = radius ?? size / 2;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(colors: [t.primary, t.primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: withA(t.primary, 0.25), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      alignment: Alignment.center,
      child: Text(initials, style: F.serif(size * 0.42, w: FontWeight.w700, c: Colors.white)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets pad;
  const SectionTitle(this.title, {super.key, this.action, this.onAction, this.pad = const EdgeInsets.fromLTRB(20, 20, 20, 10)});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: pad,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(title, style: F.serif(20, w: FontWeight.w600, c: t.ink, ls: -0.3))),
        if (action != null) Tap(onTap: onAction, child: Text(action!, style: F.sans(13, w: FontWeight.w600, c: t.primary))),
      ]),
    );
  }
}

/// Eyebrow + big serif headline with an italic, primary-coloured second line.
class Headline extends StatelessWidget {
  final String eyebrow, line1, accent;
  final double size;
  const Headline({super.key, required this.eyebrow, required this.line1, this.accent = '', this.size = 30});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(eyebrow.toUpperCase(), style: F.eyebrow(t)),
      const SizedBox(height: 4),
      Text.rich(TextSpan(children: [
        TextSpan(text: line1, style: F.serif(size, c: t.ink, ls: -0.7, h: 1.05)),
        if (accent.isNotEmpty) TextSpan(text: '\n$accent', style: F.serif(size, c: t.primary, ls: -0.7, h: 1.05, italic: true)),
      ])),
    ]);
  }
}

// ─── Category tiles ────────────────────────────────────────────
class CoinCost extends StatelessWidget {
  final int cost;
  final Color? color;
  final double size;
  const CoinCost(this.cost, {super.key, this.color, this.size = 12});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Coin(size: size + 2),
        const SizedBox(width: 4),
        Text(inr(cost), style: F.sans(size, w: FontWeight.w700, c: color ?? context.t.primary)),
      ]);
}

class CategoryRow extends StatelessWidget {
  final Category cat;
  final VoidCallback onTap;
  const CategoryRow({super.key, required this.cat, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final s = cat.short.length > 2 ? cat.short.substring(0, 2) : cat.short;
    return Tap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: cardDeco(t, r: 14),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Text(s.toUpperCase(), style: F.serif(15, w: FontWeight.w700, c: t.primaryDeep)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
              const SizedBox(height: 2),
              Text('${cat.gu} · ${inr(cat.qCount)} Qs', style: F.sans(11, c: t.muted)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)),
            child: CoinCost(cat.cost, color: t.primaryDeep, size: 12),
          ),
        ]),
      ),
    );
  }
}

// ─── Progress ring ─────────────────────────────────────────────
class Ring extends StatelessWidget {
  final double size, stroke, value; // value 0..1
  final Color color, track;
  final Widget? child;
  final Duration duration;
  const Ring({super.key, required this.size, required this.stroke, required this.value, required this.color, required this.track, this.child, this.duration = const Duration(milliseconds: 1500)});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size, height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0.0, 1.0)),
          duration: duration,
          curve: Curves.easeOut,
          builder: (_, v, c) => CustomPaint(painter: _RingPainter(v, stroke, color, track), child: c),
          child: Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double v, stroke;
  final Color color, track;
  _RingPainter(this.v, this.stroke, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.width - stroke) / 2;
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * v, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.track != track;
}

class Bar extends StatelessWidget {
  final double value, height;
  final Color color, track;
  const Bar({super.key, required this.value, required this.color, required this.track, this.height = 6});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            Container(color: track),
            AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 300),
              widthFactor: value.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ]),
        ),
      );
}

/// Dot-grid background (used on dark hero surfaces).
class DotGrid extends StatelessWidget {
  final double gap, opacity;
  const DotGrid({super.key, this.gap = 20, this.opacity = 0.08});
  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(painter: _DotPainter(gap, opacity), size: Size.infinite));
}

class _DotPainter extends CustomPainter {
  final double gap, opacity;
  _DotPainter(this.gap, this.opacity);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: opacity);
    for (var x = gap / 2; x < size.width; x += gap) {
      for (var y = gap / 2; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), 1, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bottom sheet chrome matching the prototype (rounded 28, grabber).
Future<T?> showGqSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  final t = context.read<AppState>().t;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: t.paper,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(
              width: 40, height: 4, margin: const EdgeInsets.only(top: 12, bottom: 20),
              decoration: BoxDecoration(color: withA(t.ink, 0.12), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Flexible(child: builder(ctx)),
        ]),
      ),
    ),
  );
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String body, String ok = 'Confirm', Color? okColor}) async {
  final t = context.read<AppState>().t;
  final r = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (ctx) => Dialog(
      backgroundColor: t.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: F.serif(22, w: FontWeight.w600, c: t.ink, ls: -0.3)),
          const SizedBox(height: 6),
          Text(body, style: F.sans(13, c: t.muted, h: 1.5)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: SecondaryBtn('Cancel', onTap: () => Navigator.pop(ctx, false))),
            const SizedBox(width: 10),
            Expanded(child: PrimaryBtn(ok, bg: okColor, fg: okColor != null ? Colors.white : null, onTap: () => Navigator.pop(ctx, true))),
          ]),
        ]),
      ),
    ),
  );
  return r ?? false;
}

/// Standard scrolling page used by tab screens and pushed feature screens.
class GqPage extends StatelessWidget {
  final List<Widget> children;
  final bool back;
  final bool topBar;
  const GqPage({super.key, required this.children, this.back = false, this.topBar = true});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final body = SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          if (topBar) TopBar(onBack: back ? () => Navigator.of(context).maybePop() : null),
          ...children,
        ],
      ),
    );
    if (!back) return body;
    return Scaffold(backgroundColor: t.paper, body: body);
  }
}
