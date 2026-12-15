import 'dart:ui' show Color;

// Content: study capsules (built-in, editable by admins), exams and past papers
// (admin-managed in Firestore only), shop catalogue, leaderboard row type.

class Capsule {
  final String id, topic, title, gu, tldr, catId;
  final List<String> points;
  final int mins, qs;
  final Color color;
  const Capsule(this.id, this.topic, this.title, this.gu, this.tldr, this.points, this.mins, this.qs, this.color, this.catId);

  Map<String, dynamic> toMap(int order) => {
        'topic': topic, 'title': title, 'gu': gu, 'tldr': tldr, 'points': points, 'mins': mins, 'qs': qs,
        'color': color.toARGB32(), 'catId': catId, 'order': order,
      };
  static Capsule fromMap(String id, Map<String, dynamic> m) => Capsule(
        id, '${m['topic'] ?? ''}', '${m['title'] ?? ''}', '${m['gu'] ?? ''}', '${m['tldr'] ?? ''}',
        List<String>.from(m['points'] ?? const []), (m['mins'] as num?)?.toInt() ?? 3, (m['qs'] as num?)?.toInt() ?? 10,
        Color((m['color'] as num?)?.toInt() ?? 0xFFD97A1C), '${m['catId'] ?? 'gpsc'}',
      );
}

/// Built-in capsules; replaced by the admin-managed `capsules` collection when it has any docs.
final capsules = <Capsule>[
  Capsule('rte', 'Polity', 'Article 21A — Right to Education', 'શિક્ષણનો અધિકાર',
      'Free & compulsory education for kids aged 6–14.', [
    'Inserted by the 86th Constitutional Amendment, 2002.',
    'Operationalised through the Right to Education Act, 2009.',
    'Makes elementary education a fundamental right — earlier it was a Directive Principle under Art. 45.',
    'States must ensure no child is denied admission for want of documents.',
  ], 3, 12, Color(0xFF4A48C4), 'pol'),
  Capsule('dandi', 'Gujarat History', 'Dandi Salt March, 1930', 'દાંડી કૂચ',
      '24-day, 390km march that ignited mass civil disobedience.', [
    'Began 12 March 1930 from Sabarmati Ashram, Ahmedabad.',
    'Reached Dandi on 6 April 1930 — Gandhi broke the Salt Law by making salt from seawater.',
    '78 chosen satyagrahis marched alongside Gandhi.',
    'Triggered the wider Civil Disobedience Movement across India.',
  ], 4, 18, Color(0xFFD97A1C), 'hist'),
  Capsule('saurashtra', 'Geography', 'Saurashtra Peninsula', 'સૌરાષ્ટ્ર',
      'Semi-arid peninsula in western Gujarat. Coastline ~600 km.', [
    'Bounded by Gulf of Kutch (N), Arabian Sea (W,S), Gulf of Khambhat (E).',
    'Major rivers: Bhadar, Shetrunji, Aji — all short, radially-flowing.',
    'Famous for groundnut, cotton, and the Asiatic Lion (Gir).',
    'Highest point: Gorakhnath peak on Girnar hill (~1,117 m).',
  ], 3, 14, Color(0xFF2F7D4F), 'geo'),
  Capsule('fr', 'Polity', 'Fundamental Rights (Articles 12–35)', 'મૂળભૂત અધિકારો',
      'Six justiciable rights in Part III, enforceable in court.', [
    'Equality (14–18), Freedom (19–22), Against Exploitation (23–24).',
    'Religion (25–28), Cultural & Educational (29–30), Constitutional Remedies (32).',
    'Right to Property was removed as a Fundamental Right by the 44th Amendment, 1978.',
    'Article 32 lets citizens approach the Supreme Court directly for enforcement.',
  ], 5, 22, Color(0xFF4A48C4), 'pol'),
  Capsule('gst', 'Economy', 'GST in plain Gujarati', 'જીએસટી',
      'One nation, one tax — destination-based tax on supply of goods & services.', [
    'Enabled by the 101st Constitutional Amendment, 2016; rolled out 1 July 2017.',
    'Three components: CGST (Centre), SGST (State) and IGST (inter-state supply).',
    'The GST Council (Art. 279A), chaired by the Union Finance Minister, recommends rates.',
    'Subsumed taxes like VAT, central excise and service tax.',
  ], 4, 16, Color(0xFFD97A1C), 'eco'),
  Capsule('isro', 'Science', 'ISRO milestones since 2019', 'ઇસરો',
      'From Chandrayaan-2 to in-orbit docking — five years of firsts.', [
    'Chandrayaan-2 launched July 2019; its orbiter is still mapping the Moon.',
    'Chandrayaan-3 landed near the lunar south pole on 23 August 2023.',
    'Aditya-L1, India\'s first solar mission, launched 2 September 2023.',
    'SpaDeX achieved India\'s first in-space docking in January 2025.',
  ], 3, 12, Color(0xFF2F7D4F), 'sci'),
];

class Exam {
  final String id, name, status;
  final DateTime? date;
  final int posts;
  const Exam(this.id, this.name, this.date, this.posts, this.status);

  Map<String, dynamic> toMap() => {
        'name': name, 'date': date == null ? null : '${date!.year.toString().padLeft(4, '0')}-${date!.month.toString().padLeft(2, '0')}-${date!.day.toString().padLeft(2, '0')}',
        'posts': posts, 'status': status,
      };
  static Exam fromMap(String id, Map<String, dynamic> m) =>
      Exam(id, '${m['name'] ?? ''}', m['date'] is String && (m['date'] as String).isNotEmpty ? DateTime.tryParse(m['date']) : null,
          (m['posts'] as num?)?.toInt() ?? 0, '${m['status'] ?? ''}');
}

/// Applies admin-managed content. Capsules fall back to the built-in set when the
/// collection is empty; exams and papers are always exactly what's in Firestore.
void applyRemoteContent({List<Capsule>? caps, List<Exam>? ex, List<Paper>? pp}) {
  if (caps != null && caps.isNotEmpty) capsules..clear()..addAll(caps);
  if (ex != null) exams..clear()..addAll(ex);
  if (pp != null) papers..clear()..addAll(pp);
}

/// Exam calendar. Filled only from the admin-managed `exams` collection, so every date
/// shown is one an admin entered.
final exams = <Exam>[];

class Paper {
  final String year, title;
  final int qs;
  final bool free;
  const Paper(this.year, this.title, this.qs, {this.free = false});
  /// Key used to tag questions (`paper` field) and to unlock: "2025 · GPSC Prelims GS-1".
  String get key => '$year · $title';

  Map<String, dynamic> toMap() => {'key': key, 'year': year, 'title': title, 'qs': qs, 'free': free};
  static Paper fromMap(Map<String, dynamic> m) =>
      Paper('${m['year']}', '${m['title']}', (m['qs'] as num?)?.toInt() ?? 100, free: m['free'] == true);
}

/// Previous-year papers. Filled only from the admin-managed `papers` collection.
final papers = <Paper>[];

List<String> get paperYears => (papers.map((p) => p.year).toSet().toList()..sort()).reversed.toList();

class CoinPack {
  final String id;
  final int coins, inr;
  final double usd;
  final String? badge, bonus;
  const CoinPack(this.id, this.coins, this.inr, this.usd, {this.badge, this.bonus});
}

const coinPacks = [
  CoinPack('p1', 500, 49, 0.59),
  CoinPack('p2', 1200, 99, 1.19, bonus: '+20%'),
  CoinPack('p3', 3000, 199, 2.39, bonus: '+50%'),
  CoinPack('p4', 8000, 449, 5.39, badge: 'Best value', bonus: '+78%'),
  CoinPack('p5', 20000, 999, 11.99, bonus: '×2'),
];

class LbRow {
  final String name, city;
  final int score;
  final String? delta;
  const LbRow(this.name, this.city, this.score, [this.delta]);
}
