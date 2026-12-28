import 'dart:math';

import 'categories.dart';

final categoriesById = {for (final c in categories) c.id: c};

class Question {
  final String id, q, topic, why;
  final String? gu;
  final List<String> opts;
  final int answer;
  final String? paper; // previous-year paper key, e.g. "2025 · GPSC Prelims GS-1"
  const Question(this.id, this.topic, this.q, this.opts, this.answer, this.why, {this.gu, this.paper});

  String get topicLabel => topicLabels[topic] ?? topic;
}

const topicLabels = {
  'history': 'Gujarat History',
  'gk': 'Gujarat GK',
  'polity': 'Polity',
  'geography': 'Geography',
  'economy': 'Economy',
  'science': 'Science & Tech',
  'aptitude': 'Aptitude',
  'reasoning': 'Reasoning',
  'english': 'English',
  'gujarati': 'Gujarati Literature',
  'computer': 'Computer',
  'environment': 'Environment',
  'current': 'Current Affairs',
};

/// Mock-test sections, mapped to bank topics.
const mockSections = {
  'General Studies': ['history', 'gk', 'polity', 'geography', 'economy', 'science', 'environment', 'current', 'computer'],
  'Aptitude': ['aptitude', 'reasoning'],
  'Language': ['english', 'gujarati'],
};

/// Starter question bank. Replace / extend from a backend (see README).
const questionBank = <Question>[
  // ── History ───────────────────────────────────────────────
  Question('h1', 'history', 'Who was the first Chief Minister of Gujarat after its formation in 1960?',
      ['Morarji Desai', 'Jivraj Narayan Mehta', 'Balwantrai Mehta', 'Hitendra Desai'], 1,
      "Dr. Jivraj Narayan Mehta served as Gujarat's first CM from 1 May 1960 until 1963.",
      gu: 'ગુજરાતના પ્રથમ મુખ્યમંત્રી કોણ હતા?'),
  Question('h2', 'history', 'The "Salt Satyagraha" of 1930 started from which Gujarat location?',
      ['Porbandar', 'Sabarmati Ashram', 'Bardoli', 'Kheda'], 1,
      'Gandhi began the 390km Dandi March from Sabarmati Ashram on 12 March 1930.',
      gu: 'મીઠાનો સત્યાગ્રહ ગુજરાતના કયા સ્થળેથી શરૂ થયો?'),
  Question('h3', 'history', 'Who founded the city of Ahmedabad in 1411 CE?',
      ['Mahmud Begada', 'Ahmad Shah I', 'Akbar', 'Karan Vaghela'], 1,
      'Sultan Ahmad Shah I of the Muzaffarid dynasty founded Ahmedabad on the banks of the Sabarmati.'),
  Question('h4', 'history', 'On which date was the state of Gujarat formed?',
      ['15 August 1947', '26 January 1950', '1 May 1960', '1 November 1956'], 2,
      'Gujarat was carved out of the bilingual Bombay State on 1 May 1960 — celebrated as Gujarat Day.'),
  Question('h5', 'history', 'Which leader led the Bardoli Satyagraha of 1928?',
      ['Mahatma Gandhi', 'Sardar Vallabhbhai Patel', 'Dadabhai Naoroji', 'Indulal Yagnik'], 1,
      'The successful no-tax campaign in Bardoli earned Vallabhbhai Patel the title "Sardar".'),
  Question('h6', 'history', 'Lothal, a major port of the Harappan civilisation, is located in which present-day district?',
      ['Kutch', 'Ahmedabad', 'Surat', 'Jamnagar'], 1,
      'Lothal lies in the Bhal region of Ahmedabad district and had one of the earliest known dockyards.'),
  Question('h7', 'history', 'Dholavira, a UNESCO World Heritage Harappan city, is in which district?',
      ['Kutch', 'Patan', 'Banaskantha', 'Morbi'], 0,
      'Dholavira sits on Khadir Bet in the Great Rann of Kutch; it was inscribed by UNESCO in 2021.'),
  Question('h8', 'history', 'Mahatma Gandhi was born in which town?',
      ['Rajkot', 'Porbandar', 'Ahmedabad', 'Bhavnagar'], 1,
      'Gandhi was born in Porbandar on 2 October 1869.'),

  // ── Gujarat GK ────────────────────────────────────────────
  Question('k1', 'gk', "Gujarat's state flower is:",
      ['Lotus', 'Jasmine', 'Marigold (Galgota)', 'Rose'], 2,
      "Galgota (Marigold) is Gujarat's state flower.",
      gu: 'ગુજરાતનું રાજ્ય ફૂલ છે:'),
  Question('k2', 'gk', '"Kankaria Lake" is located in:',
      ['Surat', 'Vadodara', 'Ahmedabad', 'Rajkot'], 2,
      'Kankaria Lake in Ahmedabad was built in 1451 during the reign of Sultan Qutb-ud-din Ahmad Shah II.'),
  Question('k3', 'gk', 'What is the capital of Gujarat?',
      ['Ahmedabad', 'Gandhinagar', 'Vadodara', 'Surat'], 1,
      'Gandhinagar became the capital in 1970, replacing Ahmedabad.'),
  Question('k4', 'gk', 'The stepwell "Rani ki Vav", a UNESCO World Heritage Site, is in:',
      ['Patan', 'Modhera', 'Junagadh', 'Champaner'], 0,
      'Rani ki Vav in Patan was inscribed as a UNESCO World Heritage Site in 2014.'),
  Question('k5', 'gk', 'How many seats does the Gujarat Legislative Assembly have?',
      ['160', '175', '182', '200'], 2,
      'The Gujarat Vidhan Sabha has 182 elected members.'),

  // ── Polity ────────────────────────────────────────────────
  Question('p1', 'polity', 'Which article of the Constitution deals with the right to education?',
      ['Article 19', 'Article 21', 'Article 21A', 'Article 29'], 2,
      'Article 21A, added by the 86th Amendment (2002), makes education a fundamental right for 6–14-year-olds.',
      gu: 'બંધારણનો કયો અનુચ્છેદ શિક્ષણના અધિકાર સાથે સંબંધિત છે?'),
  Question('p2', 'polity', 'The 73rd Amendment Act deals with:',
      ['Panchayati Raj', 'Municipalities', 'GST', 'Right to Education'], 0,
      'The 73rd Amendment (1992) gave constitutional status to Panchayati Raj institutions.'),
  Question('p3', 'polity', 'The Rajya Sabha is presided over by the:',
      ['Prime Minister', 'Vice President of India', 'President of India', 'Speaker'], 1,
      'The Vice President is the ex-officio Chairman of the Rajya Sabha.'),
  Question('p4', 'polity', 'Fundamental Rights are listed in which Part of the Constitution?',
      ['Part II', 'Part III', 'Part IV', 'Part V'], 1,
      'Part III (Articles 12–35) contains the Fundamental Rights.'),
  Question('p5', 'polity', 'Which Article did Dr. Ambedkar call the "heart and soul" of the Constitution?',
      ['Article 14', 'Article 19', 'Article 32', 'Article 356'], 2,
      'Article 32 — the right to constitutional remedies — lets citizens move the Supreme Court directly.'),
  Question('p6', 'polity', 'How many Lok Sabha seats does Gujarat have?',
      ['20', '26', '28', '32'], 1,
      'Gujarat elects 26 members to the Lok Sabha.'),
  Question('p7', 'polity', 'What is the minimum age to be elected President of India?',
      ['25 years', '30 years', '35 years', '40 years'], 2,
      'Article 58 requires a presidential candidate to be at least 35 years old.'),

  // ── Geography ─────────────────────────────────────────────
  Question('g1', 'geography', 'The Statue of Unity, inaugurated in 2018, stands on which river?',
      ['Tapi', 'Sabarmati', 'Narmada', 'Mahi'], 2,
      'The 182m statue sits on Sadhu Bet islet on the Narmada, facing the Sardar Sarovar Dam.',
      gu: 'સ્ટેચ્યૂ ઓફ યુનિટી કઈ નદી પર આવેલ છે?'),
  Question('g2', 'geography', 'The Sabarmati river originates from which mountain range?',
      ['Aravalli', 'Vindhya', 'Satpura', 'Western Ghats'], 0,
      'The Sabarmati rises in the Aravalli hills of Rajasthan and flows into the Gulf of Khambhat.'),
  Question('g3', 'geography', 'Which of the following ports is in Gujarat?',
      ['Paradip', 'Kandla', 'Tuticorin', 'Vizag'], 1,
      'Kandla (now Deendayal Port) is on the Gulf of Kutch.'),
  Question('g4', 'geography', 'Which is the highest peak in Gujarat?',
      ['Saputara', 'Gorakhnath (Girnar)', 'Pavagadh', 'Shatrunjaya'], 1,
      'Gorakhnath peak on Girnar, Junagadh district, rises to about 1,117 m.'),
  Question('g5', 'geography', 'Which Indian state has the longest mainland coastline?',
      ['Maharashtra', 'Andhra Pradesh', 'Tamil Nadu', 'Gujarat'], 3,
      'Gujarat has roughly 1,600 km of coastline — the longest of any Indian state.'),
  Question('g6', 'geography', 'Which line of latitude passes through Gujarat?',
      ['Equator', 'Tropic of Cancer', 'Tropic of Capricorn', 'Arctic Circle'], 1,
      'The Tropic of Cancer (23.5°N) passes through northern Gujarat.'),
  Question('g7', 'geography', 'Kandla port was renamed in 2017 as:',
      ['Deendayal Port', 'Sardar Port', 'Gandhi Port', 'Mundra Port'], 0,
      'Kandla was renamed Deendayal Port in 2017.'),

  // ── Economy / Current ─────────────────────────────────────
  Question('e1', 'economy', 'GST was rolled out across India on:',
      ['1 April 2016', '1 July 2017', '8 November 2016', '1 January 2018'], 1,
      'GST came into force on 1 July 2017 after the 101st Constitutional Amendment.'),
  Question('e2', 'economy', 'GIFT City, India\'s first operational smart city & IFSC, is in:',
      ['Surat', 'Gandhinagar', 'Vadodara', 'Rajkot'], 1,
      'Gujarat International Finance Tec-City (GIFT City) is located in Gandhinagar.'),
  Question('e3', 'economy', 'Which constitutional body recommends GST rates?',
      ['NITI Aayog', 'Finance Commission', 'GST Council', 'RBI'], 2,
      'The GST Council under Article 279A recommends rates and rules; it is chaired by the Union Finance Minister.'),
  Question('c1', 'current', 'Chandrayaan-3 soft-landed near the Moon\'s south pole in:',
      ['July 2019', 'August 2023', 'September 2023', 'January 2024'], 1,
      'Vikram lander touched down on 23 August 2023 — now observed as National Space Day.'),
  Question('c2', 'current', 'India\'s first solar observation mission is called:',
      ['Mangalyaan', 'Aditya-L1', 'Gaganyaan', 'NISAR'], 1,
      'Aditya-L1 was launched on 2 September 2023 to study the Sun from the L1 Lagrange point.'),

  // ── Science / Computer ────────────────────────────────────
  Question('s1', 'science', 'Who is known as the father of the Indian space programme (born in Ahmedabad)?',
      ['Homi Bhabha', 'Vikram Sarabhai', 'APJ Abdul Kalam', 'Satish Dhawan'], 1,
      'Vikram Sarabhai, born in Ahmedabad in 1919, founded ISRO and the Physical Research Laboratory.'),
  Question('s2', 'science', 'What is the chemical symbol of sodium?',
      ['S', 'So', 'Na', 'Sd'], 2,
      'Na comes from the Latin "natrium".'),
  Question('s3', 'science', 'Which planet is known as the Red Planet?',
      ['Venus', 'Mars', 'Jupiter', 'Mercury'], 1,
      'Iron oxide on its surface gives Mars its red colour.'),
  Question('s4', 'science', 'The hardest naturally occurring substance is:',
      ['Iron', 'Quartz', 'Diamond', 'Graphite'], 2,
      'Diamond, a form of carbon, scores 10 on the Mohs hardness scale.'),
  Question('m1', 'computer', 'CPU stands for:',
      ['Central Processing Unit', 'Control Program Unit', 'Computer Personal Unit', 'Central Peripheral Unit'], 0,
      'The CPU executes program instructions — the "brain" of a computer.'),
  Question('m2', 'computer', 'One byte is equal to:',
      ['4 bits', '8 bits', '16 bits', '1024 bits'], 1,
      'A byte is 8 bits.'),
  Question('m3', 'computer', 'Which of these is an input device?',
      ['Monitor', 'Printer', 'Keyboard', 'Speaker'], 2,
      'A keyboard sends data into the computer; the others are output devices.'),

  // ── Environment ───────────────────────────────────────────
  Question('v1', 'environment', 'Gir National Park is the only natural habitat of the:',
      ['Bengal Tiger', 'Asiatic Lion', 'Snow Leopard', 'One-horned Rhino'], 1,
      'Gir forest in Saurashtra is the last wild home of the Asiatic lion.'),
  Question('v2', 'environment', 'The Wild Ass Sanctuary is located in:',
      ['Little Rann of Kutch', 'Gir', 'Velavadar', 'Nal Sarovar'], 0,
      'The Indian wild ass (ghudkhar) is protected in the Little Rann of Kutch.'),
  Question('v3', 'environment', "India's first Marine National Park is in the:",
      ['Gulf of Mannar', 'Gulf of Kutch', 'Andaman Sea', 'Gulf of Khambhat'], 1,
      'The Marine National Park in the Gulf of Kutch (Jamnagar) was declared in 1982.'),

  // ── Aptitude / Reasoning ──────────────────────────────────
  Question('a1', 'aptitude', 'What is 15% of 200?', ['20', '25', '30', '35'], 2, '200 × 15 / 100 = 30.'),
  Question('a2', 'aptitude', 'A train covers 120 km in 2 hours. Its speed is:',
      ['40 km/h', '50 km/h', '60 km/h', '80 km/h'], 2, 'Speed = distance ÷ time = 120 ÷ 2 = 60 km/h.'),
  Question('a3', 'aptitude', 'What is the LCM of 12 and 18?', ['24', '36', '54', '72'], 1,
      '12 = 2²×3, 18 = 2×3² → LCM = 2²×3² = 36.'),
  Question('a4', 'aptitude', 'Simple interest on ₹1,000 at 10% per annum for 2 years is:',
      ['₹100', '₹200', '₹210', '₹250'], 1, 'SI = P×R×T/100 = 1000×10×2/100 = ₹200.'),
  Question('r1', 'reasoning', 'Find the next number: 2, 6, 12, 20, 30, ?', ['40', '42', '44', '48'], 1,
      'Differences grow by 2 (4, 6, 8, 10, 12) → 30 + 12 = 42.'),
  Question('r2', 'reasoning', 'Odd one out: Square, Triangle, Circle, Cube', ['Square', 'Triangle', 'Circle', 'Cube'], 3,
      'Cube is a 3-D solid; the rest are 2-D shapes.'),
  Question('r3', 'reasoning', 'If CAT = 24 (C=3, A=1, T=20), then DOG = ?', ['24', '26', '28', '30'], 1,
      'D(4) + O(15) + G(7) = 26.'),

  // ── Language ──────────────────────────────────────────────
  Question('l1', 'english', 'Choose the synonym of "Abundant":', ['Scarce', 'Plentiful', 'Rare', 'Empty'], 1,
      'Abundant means existing in large quantities — plentiful.'),
  Question('l2', 'english', 'Choose the antonym of "Ancient":', ['Old', 'Antique', 'Modern', 'Historic'], 2,
      'Ancient means very old; its opposite is modern.'),
  Question('l3', 'english', 'Fill in the blank: She has been living here ___ 2015.', ['for', 'since', 'from', 'by'], 1,
      '"Since" is used with a point in time; "for" with a duration.'),
  Question('u1', 'gujarati', 'Who is regarded as the "Adi Kavi" (first poet) of Gujarati literature?',
      ['Narsinh Mehta', 'Premanand', 'Dayaram', 'Akho'], 0,
      'Narsinh Mehta (15th century), composer of "Vaishnav Jan To", is called the Adi Kavi.'),
  Question('u2', 'gujarati', 'The novel "Saraswatichandra" was written by:',
      ['K. M. Munshi', 'Govardhanram Tripathi', 'Pannalal Patel', 'Umashankar Joshi'], 1,
      'Govardhanram Tripathi published Saraswatichandra in four parts (1887–1901).'),
  Question('u3', 'gujarati', 'Which Gujarati writer won the Jnanpith Award in 1967?',
      ['Umashankar Joshi', 'Rajendra Shah', 'Pannalal Patel', 'Raghuveer Chaudhari'], 0,
      'Umashankar Joshi shared the 1967 Jnanpith Award for "Nishith".'),
];

// ─── In-memory question bank ─────────────────────────────────
// Built-in questions + questions loaded from Firestore, de-duplicated by id (Firestore
// wins). Indexed by id, topic and paper, so look-ups and category counts don't rescan the
// bank. The index is rebuilt lazily, only after the bank changes.

final Map<String, Question> _remote = {};
final Set<String> _hidden = {}; // hidden or deleted by an admin (also hides built-ins)
_Index? _cache;

class _Index {
  final Map<String, Question> byId;
  final List<Question> all;
  final Map<String, List<Question>> byTopic = {}, byPaper = {};
  _Index(this.byId) : all = List.unmodifiable(byId.values) {
    for (final q in all) {
      (byTopic[q.topic] ??= []).add(q);
      if (q.paper != null) (byPaper[q.paper!] ??= []).add(q);
    }
  }
}

_Index get _index => _cache ??= _Index({
      for (final q in questionBank)
        if (!_hidden.contains(q.id)) q.id: q,
      ..._remote,
    });

/// Applies changes from Firestore. [reset] drops everything loaded before.
void applyQuestions({Iterable<Question> upserts = const [], Iterable<String> removed = const [], bool reset = false}) {
  if (reset) {
    _remote.clear();
    _hidden.clear();
  }
  for (final q in upserts) {
    _remote[q.id] = q;
    _hidden.remove(q.id);
  }
  for (final id in removed) {
    _remote.remove(id);
    _hidden.add(id);
  }
  _cache = null;
}

List<Question> get allQuestions => _index.all;
Question? qByIdOrNull(String id) => _index.byId[id];

/// True when an admin hid or deleted this question.
bool questionGone(String id) => _hidden.contains(id);

List<Question> _ofTopics(List<String> ts) =>
    ts.isEmpty ? [...allQuestions] : [for (final t in ts.toSet()) ...?_index.byTopic[t]];

/// Live question counts per topic, published by admins in `stats/questions`. Used when the
/// server picks quiz questions and the phone doesn't hold the whole bank.
Map<String, int>? remoteTopicCounts;
Map<String, int>? remotePaperCounts;

final _rng = Random();

/// Real number of distinct questions available to a category right now.
extension CategoryQuestionCount on Category {
  int get qCount {
    final r = remoteTopicCounts;
    int count(String t) => r != null ? (r[t] ?? 0) : (_index.byTopic[t]?.length ?? 0);
    return topics.isEmpty ? totalQuestionCount : topics.fold(0, (a, t) => a + count(t));
  }
}

/// Total distinct questions in the bank.
int get totalQuestionCount => remoteTopicCounts?.values.fold<int>(0, (a, n) => a + n) ?? allQuestions.length;

/// Pick `n` questions for a category (falls back to the full bank when the pool is small).
List<Question> pickQuestions(Category cat, int n, {List<String>? topics}) {
  final pool = _ofTopics(topics ?? cat.topics)..shuffle(_rng);
  if (pool.length < n) {
    final have = {for (final q in pool) q.id};
    final extra = allQuestions.where((q) => !have.contains(q.id)).toList()..shuffle(_rng);
    pool.addAll(extra.take(n - pool.length));
  }
  return pool.take(n).toList();
}

/// Max questions per mock section (keeps the paper ≤ 102 Qs as the bank grows).
const sectionCap = 34;

/// Mock paper ordered by section; returns questions and section start indices.
(List<Question>, Map<String, int>) buildMockPaper() {
  final out = <Question>[];
  final starts = <String, int>{};
  mockSections.forEach((name, ts) {
    starts[name] = out.length;
    out.addAll((_ofTopics(ts)..shuffle(_rng)).take(sectionCap));
  });
  return (out, starts);
}

/// How many questions a mock paper has right now.
int get mockPaperSize => mockSections.values.fold(0, (a, ts) {
      final n = ts.fold<int>(0, (x, t) => x + (remoteTopicCounts != null ? (remoteTopicCounts![t] ?? 0) : (_index.byTopic[t]?.length ?? 0)));
      return a + min(n, sectionCap);
    });

/// How many questions a previous-year paper has right now.
int paperCount(String key) => remotePaperCounts?[key] ?? _index.byPaper[key]?.length ?? 0;

/// Questions tagged with a previous-year paper key (uploaded by admins). Empty until
/// an admin uploads that paper's questions.
List<Question> paperQuestions(String key) => [...?_index.byPaper[key]];
