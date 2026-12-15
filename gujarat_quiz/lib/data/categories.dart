class Category {
  final String id, short, name, gu, diff;
  final int cost;
  final bool hot;
  final String? tag;
  /// Question-bank topics this category draws from. Empty = all topics (exam-style mixed).
  final List<String> topics;
  const Category(this.id, this.short, this.name, this.gu, this.cost, this.diff,
      {this.hot = false, this.tag, this.topics = const []});
}

const categories = <Category>[
  Category('gpsc', 'GPSC', 'GPSC Class 1 & 2', 'જીપીએસસી', 100, 'Hard', hot: true, tag: 'Flagship'),
  Category('gsssb', 'GSSSB', 'GSSSB Clerk (CCE)', 'જીએસએસએસબી', 100, 'Medium', hot: true),
  Category('psi', 'PSI', 'Police Sub Inspector', 'પોલીસ એસ.આઈ.', 80, 'Hard'),
  Category('talati', 'Talati', 'Talati cum Mantri', 'તલાટી', 80, 'Medium', hot: true),
  Category('tet', 'TET/TAT', 'Teacher Eligibility', 'શિક્ષક પાત્રતા', 60, 'Medium'),
  Category('gset', 'GSET', 'Gujarat Eligibility Test', 'જી-સેટ', 80, 'Hard'),
  Category('lrd', 'LRD', 'Police Constable / LRD', 'કોન્સ્ટેબલ', 60, 'Easy'),
  Category('bin', 'Bin Sach', 'Bin Sachivalay Clerk', 'બિન સચિવાલય', 60, 'Medium'),
  Category('hist', 'History', 'Gujarat History', 'ઈતિહાસ', 40, 'Easy', topics: ['history', 'gk']),
  Category('geo', 'Geo', 'Geography & Economy', 'ભૂગોળ', 40, 'Medium', topics: ['geography', 'economy']),
  Category('pol', 'Polity', 'Polity & Constitution', 'રાજનીતિ', 40, 'Medium', topics: ['polity']),
  Category('cur', 'Current', 'Current Affairs', 'કરંટ અફેર્સ', 40, 'Easy', hot: true, topics: ['current', 'economy', 'science']),
  Category('sci', 'Science', 'Science & Tech', 'વિજ્ઞાન', 40, 'Medium', topics: ['science']),
  Category('qa', 'Aptitude', 'Quantitative Aptitude', 'ગણિત', 40, 'Hard', topics: ['aptitude']),
  Category('rea', 'Reason', 'Logical Reasoning', 'તર્કશક્તિ', 40, 'Medium', topics: ['reasoning', 'aptitude']),
  Category('eng', 'English', 'English Language', 'અંગ્રેજી', 40, 'Easy', topics: ['english']),
  Category('guj', 'Gujarati', 'Gujarati Grammar', 'વ્યાકરણ', 40, 'Easy', topics: ['gujarati']),
  Category('head', 'Head', 'GSSSB Head/Senior Clerk', 'હેડ ક્લાર્ક', 80, 'Medium'),
  Category('mam', 'Mamlatdar', 'Nayab Mamlatdar / DySO', 'મામલતદાર', 80, 'Hard'),
  Category('forest', 'Forest', 'Forest Guard / RFO', 'વન વિભાગ', 60, 'Medium', topics: ['environment', 'geography', 'science']),
  Category('eco', 'Econ', 'Gujarat Budget & Econ.', 'અર્થવ્યવસ્થા', 40, 'Medium', topics: ['economy']),
  Category('env', 'Env', 'Environment & Ecology', 'પર્યાવરણ', 40, 'Easy', topics: ['environment']),
  Category('comp', 'Comp', 'Computer Knowledge', 'કમ્પ્યુટર', 40, 'Easy', topics: ['computer']),
  Category('rev', 'Revenue', 'Revenue / Talati GK', 'મહેસૂલ', 60, 'Medium', topics: ['gk', 'polity', 'geography']),
  Category('mock', 'Mocks', 'Full-Syllabus Mocks', 'મોક ટેસ્ટ', 100, 'Hard', hot: true, tag: 'Win 5,000'),
];

Category catById(String id) => categories.firstWhere((c) => c.id == id, orElse: () => categories.first);
