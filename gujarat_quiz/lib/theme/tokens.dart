import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens — mirrors TOKENS in the Claude Design prototype (screens.jsx).
class Tk {
  final String name;
  final Color ink, paper, card, primary, primaryDeep, accent, gold, ok, bad, muted, soft, line;
  final bool dark;
  const Tk({
    required this.name,
    required this.ink,
    required this.paper,
    required this.card,
    required this.primary,
    required this.primaryDeep,
    required this.accent,
    required this.gold,
    required this.ok,
    required this.bad,
    required this.muted,
    required this.soft,
    required this.line,
    this.dark = false,
  });

  static const saffron = Tk(
    name: 'saffron',
    ink: Color(0xFF1B140A), paper: Color(0xFFFAF5EC), card: Color(0xFFFFFFFF),
    primary: Color(0xFFD97A1C), primaryDeep: Color(0xFFB45B0B), accent: Color(0xFF2A3668),
    gold: Color(0xFFE79E1F), ok: Color(0xFF2F7D4F), bad: Color(0xFFB23A3A),
    muted: Color(0xFF6E6356), soft: Color(0xFFF1E8D6), line: Color(0x141B140A),
  );
  static const indigo = Tk(
    name: 'indigo',
    ink: Color(0xFF0D0F22), paper: Color(0xFFF3F1FA), card: Color(0xFFFFFFFF),
    primary: Color(0xFF4A48C4), primaryDeep: Color(0xFF2E2C8E), accent: Color(0xFFE79E1F),
    gold: Color(0xFFE79E1F), ok: Color(0xFF2F7D4F), bad: Color(0xFFB23A3A),
    muted: Color(0xFF6E6980), soft: Color(0xFFE7E2F3), line: Color(0x140D0F22),
  );
  static const midnight = Tk(
    name: 'midnight',
    ink: Color(0xFFF4EDE0), paper: Color(0xFF141318), card: Color(0xFF1E1C24),
    primary: Color(0xFFE79E1F), primaryDeep: Color(0xFFB4771A), accent: Color(0xFF8D88F7),
    gold: Color(0xFFF4C13A), ok: Color(0xFF6ED197), bad: Color(0xFFF07272),
    muted: Color(0xFF8B8496), soft: Color(0xFF252330), line: Color(0x14FFFFFF),
    dark: true,
  );

  static const all = [saffron, indigo, midnight];
  static Tk byName(String n) => all.firstWhere((t) => t.name == n, orElse: () => saffron);
}

/// Typography helpers: Fraunces (display serif), Inter (UI), JetBrains Mono (numerics).
class F {
  static TextStyle serif(double size, {FontWeight w = FontWeight.w500, Color? c, double ls = 0, double? h, bool italic = false}) =>
      GoogleFonts.fraunces(
        fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  static TextStyle sans(double size, {FontWeight w = FontWeight.w400, Color? c, double ls = 0, double? h, bool italic = false}) =>
      GoogleFonts.inter(
        fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      );
  static TextStyle mono(double size, {FontWeight w = FontWeight.w700, Color? c, double ls = 0}) =>
      GoogleFonts.jetBrainsMono(
        fontSize: size, fontWeight: w, color: c, letterSpacing: ls,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  static TextStyle eyebrow(Tk t, {Color? c, double size = 11, double ls = 2}) =>
      sans(size, w: FontWeight.w700, c: c ?? t.muted, ls: ls);
}

/// Indian-style number grouping: 1,23,456
String inr(num n) {
  final neg = n < 0;
  var s = n.abs().round().toString();
  if (s.length > 3) {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    s = '${parts.join(',')},$last3';
  }
  return neg ? '−$s' : s;
}

Color withA(Color c, double a) => c.withValues(alpha: a);
