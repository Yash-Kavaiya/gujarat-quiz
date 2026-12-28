import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/questions.dart';
import '../services/backend.dart';
import '../theme/tokens.dart';

// ─── Economy constants ─────────────────────────────────────────
class Econ {
  static const signupBonus = 500;
  static const referralBonus = 500;
  static const hintCost = 50;
  static const dailyEntry = 50;
  static const mockCost = 100;
  static const pyqCost = 80;
  static const freezeCost = 200;
  static const freezeWeeklyLimit = 2;
  static const bigWin = 5000;
  static const duelStake = 100;
  static const perCorrect = 30;
  static const perfectBonus = 200;
  static const smartCost = 40;
  static const checkinReward = 20;
  static const checkinWeekBonus = 100;
  static const weeklyPrize = 5000;
  static const winThreshold = 80; // % score to win the big prize
  static const referralMonthlyCap = 10;
  static const milestones = {7: 100, 14: 300, 30: 1000, 100: 5000};
}

/// Limits on what is kept per player, so the synced document stays small (Firestore's
/// maximum is 1 MB) however long someone plays. Older quizzes are folded into totals.
class Keep {
  static const history = 300, txns = 100, mistakes = 1000, saved = 500, days = 400, notices = 200;
}

class Txn {
  final String label;
  final int delta;
  final DateTime at;
  final bool big;
  Txn(this.label, this.delta, this.at, {this.big = false});
  Map<String, dynamic> toJson() => {'l': label, 'd': delta, 'a': at.toIso8601String(), 'b': big};
  static Txn fromJson(Map<String, dynamic> j) => Txn(j['l'], j['d'], DateTime.parse(j['a']), big: j['b'] ?? false);
}

class QuizRecord {
  final String catId, kind; // kind: practice | daily | mock | duel | pyq
  final int correct, total, score, earned, avgSecs;
  final DateTime at;
  final Map<String, List<int>> topics; // topic -> [correct, total]
  QuizRecord(this.catId, this.kind, this.correct, this.total, this.score, this.earned, this.avgSecs, this.at, this.topics);
  Map<String, dynamic> toJson() => {
        'c': catId, 'k': kind, 'r': correct, 't': total, 's': score, 'e': earned, 'v': avgSecs,
        'a': at.toIso8601String(), 'tp': topics,
      };
  static QuizRecord fromJson(Map<String, dynamic> j) => QuizRecord(
        j['c'], j['k'], j['r'], j['t'], j['s'], j['e'], j['v'] ?? 0, DateTime.parse(j['a']),
        (j['tp'] as Map<String, dynamic>).map((k, v) => MapEntry(k, List<int>.from(v))),
      );
}

class MistakeCard {
  final String qid;
  int missed;
  DateTime due;
  MistakeCard(this.qid, this.missed, this.due);
  Map<String, dynamic> toJson() => {'q': qid, 'm': missed, 'd': due.toIso8601String()};
  static MistakeCard fromJson(Map<String, dynamic> j) => MistakeCard(j['q'], j['m'], DateTime.parse(j['d']));
}

class Notif {
  final String kind, title, sub;
  final DateTime at;
  bool unread;
  final String? action;
  Notif(this.kind, this.title, this.sub, this.at, {this.unread = true, this.action});
  Map<String, dynamic> toJson() => {'k': kind, 't': title, 's': sub, 'a': at.toIso8601String(), 'u': unread, 'x': action};
  static Notif fromJson(Map<String, dynamic> j) =>
      Notif(j['k'], j['t'], j['s'], DateTime.parse(j['a']), unread: j['u'], action: j['x']);
}

class QuizOutcome {
  final String catId, kind;
  final int correct, total, score, earned;
  final bool won;
  final Map<String, List<int>> topics;
  final int avgSecs;
  const QuizOutcome({
    required this.catId, required this.kind, required this.correct, required this.total,
    required this.score, required this.earned, required this.won, required this.topics, required this.avgSecs,
  });
}

/// Result of paying for something. For quizzes in server mode the server also picks the questions.
class SpendResult {
  final String? error;
  final String? sessionId;
  final List<String>? questionIds;
  const SpendResult({this.error, this.sessionId, this.questionIds});
  bool get ok => error == null;
}

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Single source of truth. Persisted as JSON in SharedPreferences.
class AppState extends ChangeNotifier {
  static const _key = 'gq_state_v1';
  SharedPreferences? _prefs;
  DateTime Function() clock = DateTime.now;

  // Profile
  bool onboarded = false;
  String name = '';
  String goal = 'gpsc';
  String themeName = 'saffron';

  // Economy & inventory
  int coins = 0;
  int hints = 0;
  int freezes = 0;
  bool pro = false;
  List<DateTime> freezePurchases = [];
  List<Txn> txns = [];
  int referralsThisMonth = 0;

  // Streak
  int streak = 0;
  int longestStreak = 0;
  Set<String> playedDays = {};
  Set<String> frozenDays = {};
  Set<int> claimedMilestones = {};

  // Learning
  List<QuizRecord> history = [];
  List<MistakeCard> mistakes = [];
  Set<String> savedQuestions = {};
  int archivedQuizzes = 0; // quizzes older than the kept history…
  Map<String, List<int>> archivedTopics = {}; // …and their [correct, total] per topic
  String? checkinDay; // last daily reward
  int checkinStreak = 0;
  Set<String> bookmarkedCapsules = {};
  Set<String> trackedExams = {'gpsc', 'gsssb'};
  Set<String> unlockedPapers = {};
  String? lastDailyDay;
  int duelWins = 0, duelLosses = 0;
  int elo = 1420;

  List<Notif> notifs = [];
  Set<String> seenNotices = {};

  /// Server-authoritative economy (Cloud Functions). Offline/local logic is used otherwise.
  bool get server => Backend.I.ready && Backend.I.serverEconomy;
  String? serverReferralCode;
  int? serverFreezesThisWeek;

  /// Mirrors the server wallet into local state (called whenever it changes).
  void applyServerWallet() {
    final w = Backend.I.wallet;
    if (w == null || !server) return;
    int i(Object? v, int d) => v is num ? v.toInt() : d;
    coins = i(w['coins'], coins);
    hints = i(w['hints'], hints);
    freezes = i(w['freezes'], freezes);
    pro = w['pro'] == true;
    streak = i(w['streak'], streak);
    longestStreak = i(w['longest'], longestStreak);
    if (w['frozenDays'] is List) frozenDays = {...frozenDays, ...List<String>.from(w['frozenDays'])};
    if (w['milestones'] is List) claimedMilestones = Set<int>.from((w['milestones'] as List).map((e) => (e as num).toInt()));
    if (w['papers'] is List) unlockedPapers = Set<String>.from(w['papers']);
    if (w['dailyDay'] is String) lastDailyDay = w['dailyDay'];
    if (w.containsKey('checkinDay')) checkinDay = w['checkinDay'] as String?;
    checkinStreak = i(w['checkinStreak'], checkinStreak);
    elo = i(w['elo'], elo);
    duelWins = i(w['duelW'], duelWins);
    duelLosses = i(w['duelL'], duelLosses);
    serverReferralCode = w['referralCode'] as String?;
    serverFreezesThisWeek = w['freezesThisWeek'] is num ? (w['freezesThisWeek'] as num).toInt() : null;
    if (Backend.I.walletTxns.isNotEmpty) {
      txns = Backend.I.walletTxns
          .map((m) => Txn('${m['label']}', (m['delta'] as num?)?.toInt() ?? 0, m['at'] as DateTime, big: m['big'] == true))
          .toList();
    }
    _commit();
  }

  /// In server mode, makes sure this user has a server wallet (creates it with the signup bonus).
  Future<void> ensureServerWallet() async {
    if (!server || !onboarded) return;
    if (await Backend.I.walletExists()) return;
    try {
      await Backend.I.call('claimSignupBonus', {'name': name});
    } catch (e) {
      debugPrint('claimSignupBonus: $e');
    }
  }

  Tk get t => Tk.byName(themeName);
  String get initials {
    final p = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty) return 'GQ';
    return (p.first[0] + (p.length > 1 ? p[1][0] : '')).toUpperCase();
  }

  String get referralCode =>
      serverReferralCode ?? '${name.split(' ').first.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '')}${Econ.referralBonus}';

  // ─── Persistence ─────────────────────────────────────────────
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw != null) {
      try {
        _fromJson(jsonDecode(raw));
      } catch (e) {
        debugPrint('State load failed: $e');
      }
    }
    _reconcileStreak();
    notifyListeners();
  }

  void _trim() {
    while (history.length > Keep.history) {
      final r = history.removeAt(0);
      archivedQuizzes++;
      r.topics.forEach((k, v) {
        final a = archivedTopics.putIfAbsent(k, () => [0, 0]);
        a[0] += v[0];
        a[1] += v[1];
      });
    }
    if (txns.length > Keep.txns) txns = txns.sublist(0, Keep.txns);
    if (mistakes.length > Keep.mistakes) {
      // Drop the cards scheduled furthest ahead: those are the best learned.
      mistakes = ([...mistakes]..sort((a, b) => a.due.compareTo(b.due))).sublist(0, Keep.mistakes);
    }
    Set<String> newest(Set<String> days) => days.length <= Keep.days ? days : ((days.toList()..sort()).reversed.take(Keep.days).toSet());
    playedDays = newest(playedDays);
    frozenDays = newest(frozenDays);
    if (seenNotices.length > Keep.notices) seenNotices = seenNotices.skip(seenNotices.length - Keep.notices).toSet();
  }

  void _save() {
    _trim();
    final j = _toJson();
    _prefs?.setString(_key, jsonEncode(j));
    if (onboarded) Backend.I.saveUserState(j, name: name, weeklyPoints: weeklyPoints, weekId: weekId(clock()));
  }

  /// Replaces local progress with the copy saved in the cloud (if any).
  Future<bool> restoreFromCloud() async {
    final remote = await Backend.I.loadUserState();
    if (remote == null || remote['onboarded'] != true) return false;
    _fromJson(remote);
    _reconcileStreak();
    _prefs?.setString(_key, jsonEncode(_toJson()));
    notifyListeners();
    return true;
  }

  /// Pushes current progress to the cloud right away (e.g. after creating an account).
  void syncNow() => _save();

  void _commit() {
    _save();
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
        'onboarded': onboarded, 'name': name, 'goal': goal, 'theme': themeName,
        'coins': coins, 'hints': hints, 'freezes': freezes, 'pro': pro,
        'freezePurchases': freezePurchases.map((d) => d.toIso8601String()).toList(),
        'txns': txns.map((x) => x.toJson()).toList(),
        'referrals': referralsThisMonth,
        'streak': streak, 'longest': longestStreak,
        'played': playedDays.toList(), 'frozen': frozenDays.toList(),
        'milestones': claimedMilestones.toList(),
        'history': history.map((x) => x.toJson()).toList(),
        'mistakes': mistakes.map((x) => x.toJson()).toList(),
        'saved': savedQuestions.toList(),
        'archQuizzes': archivedQuizzes, 'archTopics': archivedTopics,
        'checkinDay': checkinDay, 'checkinStreak': checkinStreak,
        'bookmarks': bookmarkedCapsules.toList(),
        'tracked': trackedExams.toList(),
        'papers': unlockedPapers.toList(),
        'lastDaily': lastDailyDay,
        'duelW': duelWins, 'duelL': duelLosses, 'elo': elo,
        'notifs': notifs.map((x) => x.toJson()).toList(),
        'seenNotices': seenNotices.toList(),
      };

  void _fromJson(Map<String, dynamic> j) {
    onboarded = j['onboarded'] ?? false;
    name = j['name'] ?? name;
    goal = j['goal'] ?? goal;
    themeName = j['theme'] ?? themeName;
    coins = j['coins'] ?? 0;
    hints = j['hints'] ?? 0;
    freezes = j['freezes'] ?? 0;
    pro = j['pro'] ?? false;
    freezePurchases = ((j['freezePurchases'] ?? []) as List).map((s) => DateTime.parse(s)).toList();
    txns = ((j['txns'] ?? []) as List).map((x) => Txn.fromJson(x)).toList();
    referralsThisMonth = j['referrals'] ?? 0;
    streak = j['streak'] ?? 0;
    longestStreak = j['longest'] ?? 0;
    playedDays = Set<String>.from(j['played'] ?? []);
    frozenDays = Set<String>.from(j['frozen'] ?? []);
    claimedMilestones = Set<int>.from(j['milestones'] ?? []);
    history = ((j['history'] ?? []) as List).map((x) => QuizRecord.fromJson(x)).toList();
    mistakes = ((j['mistakes'] ?? []) as List).map((x) => MistakeCard.fromJson(x)).toList();
    savedQuestions = Set<String>.from(j['saved'] ?? []);
    archivedQuizzes = j['archQuizzes'] ?? 0;
    archivedTopics = ((j['archTopics'] ?? {}) as Map).map((k, v) => MapEntry('$k', List<int>.from(v)));
    checkinDay = j['checkinDay'];
    checkinStreak = j['checkinStreak'] ?? 0;
    bookmarkedCapsules = Set<String>.from(j['bookmarks'] ?? []);
    trackedExams = Set<String>.from(j['tracked'] ?? trackedExams);
    unlockedPapers = Set<String>.from(j['papers'] ?? []);
    lastDailyDay = j['lastDaily'];
    duelWins = j['duelW'] ?? 0;
    duelLosses = j['duelL'] ?? 0;
    elo = j['elo'] ?? elo;
    notifs = ((j['notifs'] ?? []) as List).map((x) => Notif.fromJson(x)).toList();
    seenNotices = Set<String>.from(j['seenNotices'] ?? []);
  }

  Future<void> resetAll() async {
    await _prefs?.remove(_key);
    final fresh = AppState();
    _fromJson(fresh._toJson());
    notifyListeners();
  }

  // ─── Accounts ────────────────────────────────────────────────
  /// After signing in to an existing account: loads that account's progress from the
  /// cloud. Returns true if it had finished onboarding (go straight to the app).
  Future<bool> afterSignIn() async {
    if (await restoreFromCloud()) {
      await ensureServerWallet();
      if (server) await Backend.I.loadConfig();
      applyServerWallet();
      return true;
    }
    // Account exists but never finished onboarding: start clean, keep its name.
    final keepTheme = themeName;
    await resetAll();
    themeName = keepTheme;
    name = Backend.I.user?.displayName ?? '';
    notifyListeners();
    return false;
  }

  /// After creating an account on this device. Progress made before (as a guest) is kept.
  void afterSignUp(String displayName) {
    if (displayName.trim().isNotEmpty) name = displayName.trim();
    _commit();
  }

  /// Saves progress, signs out and clears this device, so the next person starts fresh.
  Future<void> signOut() async {
    _save();
    await Backend.I.signOut();
    final keepTheme = themeName;
    await resetAll();
    themeName = keepTheme;
    notifyListeners();
  }

  Future<void> deleteAccount(String password) async {
    await Backend.I.deleteAccount(password);
    await resetAll();
  }

  // ─── Coins ───────────────────────────────────────────────────
  bool canAfford(int n) => coins >= n;

  bool spend(int n, String label) {
    if (coins < n) return false;
    coins -= n;
    txns.insert(0, Txn(label, -n, clock()));
    _commit();
    return true;
  }

  /// Pays for an item. `item` uses the server price-table names:
  /// `practice:CAT` · `daily` · `mock` · `pyq:KEY` · `hint` · `freeze`.
  Future<SpendResult> spendItem(String item, {required int cost, required String label}) async {
    if (server) {
      try {
        final r = await Backend.I.call('spend', {'item': item});
        return SpendResult(
          sessionId: r['sessionId'] as String?,
          questionIds: r['questionIds'] is List ? List<String>.from(r['questionIds']) : null,
        );
      } on ServerError catch (e) {
        return SpendResult(error: e.message);
      }
    }
    if (!spend(cost, label)) return SpendResult(error: 'You need $cost coins.');
    return const SpendResult();
  }

  void earn(int n, String label, {bool big = false}) {
    if (n <= 0) return;
    coins += n;
    txns.insert(0, Txn(label, n, clock(), big: big));
    _commit();
  }

  void _notify(String kind, String title, String sub, {String? action}) {
    notifs.insert(0, Notif(kind, title, sub, clock(), action: action));
    if (notifs.length > 50) notifs.removeLast();
  }

  /// Adds a pushed / announced notice to the Inbox once (deduped by [id]).
  void pushNotice(String kind, String title, String sub, {String? id}) {
    if (title.isEmpty) return;
    if (id != null) {
      if (seenNotices.contains(id)) return;
      seenNotices.add(id);
    }
    _notify(kind, title, sub);
    _commit();
  }

  /// Credits a store purchase on this device (used only when the server economy is off).
  void grantProduct(String productId) {
    const coinPacks = {'coins_500': 500, 'coins_1200': 1200, 'coins_3000': 3000, 'coins_8000': 8000, 'coins_20000': 20000};
    if (coinPacks.containsKey(productId)) {
      earn(coinPacks[productId]!, 'Coin pack · ${inr(coinPacks[productId]!)}');
    } else if (productId == 'hints_5' || productId == 'hints_15') {
      hints += productId == 'hints_5' ? 5 : 15;
      txns.insert(0, Txn(productId == 'hints_5' ? '5 Hints' : '15 Hints', 0, clock()));
      _commit();
    } else if (productId == 'streak_freeze') {
      freezes++;
      txns.insert(0, Txn('Streak Freeze', 0, clock()));
      _commit();
    } else if (productId == 'pro_monthly' || productId == 'pro_lifetime') {
      activatePro(productId == 'pro_monthly' ? 'Aspirant Pro' : 'Pro Lifetime');
    }
  }

  // ─── Onboarding ──────────────────────────────────────────────
  Future<void> completeOnboarding({required String goalId, String? displayName, String? referral}) async {
    onboarded = true;
    goal = goalId;
    if (displayName != null && displayName.trim().isNotEmpty) name = displayName.trim();
    Backend.I.updateDisplayName(name);
    coins = 0;
    txns = [];
    if (server) {
      try {
        await Backend.I.call('claimSignupBonus', {'name': name});
        if (referral != null && referral.trim().isNotEmpty) await Backend.I.call('redeemReferral', {'code': referral.trim()});
      } on ServerError catch (e) {
        debugPrint('onboarding server: $e');
      }
    } else {
      earn(Econ.signupBonus, 'Signup bonus');
    }
    _notify('coin', 'Welcome! +${Econ.signupBonus} coins', 'Enough for 5 practice quizzes or 1 full mock');
    _notify('streak', 'Start your streak today', 'Play 1 quiz before midnight');
    _commit();
  }

  void setTheme(String n) {
    themeName = n;
    _commit();
  }

  void setName(String n) {
    if (n.trim().isEmpty) return;
    name = n.trim();
    Backend.I.updateDisplayName(name);
    if (server) Backend.I.call('updateProfile', {'name': name}).catchError((_) => <String, dynamic>{});
    _commit();
  }

  /// Redeems a friend's referral code (server mode). Returns null on success, or an error.
  Future<String?> redeemReferral(String code) async {
    if (!server) return 'Referral codes need an internet connection and server mode.';
    try {
      await Backend.I.call('redeemReferral', {'code': code});
      _notify('coin', 'Referral code applied', 'You both get +${Econ.referralBonus} after your first quiz');
      _commit();
      return null;
    } on ServerError catch (e) {
      return e.message;
    }
  }

  // ─── Streak ──────────────────────────────────────────────────
  /// Called on launch: consumes owned freezes for missed days, else resets streak.
  void _reconcileStreak() {
    if (playedDays.isEmpty && frozenDays.isEmpty) return;
    final today = _dateOnly(clock());
    final yesterday = today.subtract(const Duration(days: 1));
    final covered = {...playedDays, ...frozenDays};
    final last = covered.map(DateTime.parse).reduce((a, b) => a.isAfter(b) ? a : b);
    if (!last.isBefore(yesterday)) return; // played today or yesterday — fine
    var d = last.add(const Duration(days: 1));
    while (!d.isAfter(yesterday)) {
      if (freezes > 0) {
        freezes--;
        frozenDays.add(dayKey(d));
        _notify('streak', 'Streak Freeze used', 'Protected ${d.day}/${d.month} — your streak is safe');
      } else {
        if (streak > 0) _notify('streak', 'Streak lost', 'You missed a day. Start a new streak today!');
        streak = 0;
        break;
      }
      d = d.add(const Duration(days: 1));
    }
    _save();
  }

  bool get playedToday => playedDays.contains(dayKey(clock()));

  void _markPlayed() {
    final today = _dateOnly(clock());
    final k = dayKey(today);
    if (playedDays.contains(k)) return;
    final y = dayKey(today.subtract(const Duration(days: 1)));
    final continues = playedDays.contains(y) || frozenDays.contains(y);
    streak = continues ? streak + 1 : 1;
    playedDays.add(k);
    if (streak > longestStreak) longestStreak = streak;
    Econ.milestones.forEach((days, reward) {
      if (streak >= days && !claimedMilestones.contains(days)) {
        claimedMilestones.add(days);
        coins += reward;
        txns.insert(0, Txn('Streak milestone · ${days}d', reward, clock()));
        _notify('streak', '$days-day streak! +${inr(reward)} coins', 'Milestone reward claimed');
      }
    });
  }

  int get freezesBoughtThisWeek {
    if (server && serverFreezesThisWeek != null) return serverFreezesThisWeek!;
    final now = clock();
    final weekStart = _dateOnly(now).subtract(Duration(days: now.weekday - 1));
    return freezePurchases.where((d) => !d.isBefore(weekStart)).length;
  }

  /// Returns null on success, or an error message.
  Future<String?> buyFreeze() async {
    if (server) return (await spendItem('freeze', cost: Econ.freezeCost, label: 'Streak Freeze')).error;
    if (freezesBoughtThisWeek >= Econ.freezeWeeklyLimit) return 'Limit of ${Econ.freezeWeeklyLimit} freezes per week reached';
    if (!spend(Econ.freezeCost, 'Streak Freeze')) return 'Not enough coins';
    freezes++;
    freezePurchases.add(clock());
    _commit();
    return null;
  }

  // ─── Daily reward ────────────────────────────────────────────
  /// The server counts days in Indian time, so the wallet view uses the same.
  String get _checkinToday => server ? dayKey(clock().toUtc().add(const Duration(hours: 5, minutes: 30))) : dayKey(clock());
  bool get canCheckin => checkinDay != _checkinToday;

  /// Check-ins in a row if the reward is claimed now.
  int get nextCheckinStreak {
    final t = DateTime.parse('${_checkinToday}T12:00:00');
    return checkinDay == dayKey(t.subtract(const Duration(days: 1))) ? checkinStreak + 1 : 1;
  }

  int get nextCheckinReward => Econ.checkinReward + (nextCheckinStreak % 7 == 0 ? Econ.checkinWeekBonus : 0);

  /// Claims today's reward. Returns the coins earned; throws [ServerError] if refused.
  Future<int> claimDaily() async {
    if (!canCheckin) return 0;
    if (server) {
      final r = await Backend.I.call('claimDaily');
      return (r['reward'] as num).toInt();
    }
    final reward = nextCheckinReward;
    checkinStreak = nextCheckinStreak;
    checkinDay = _checkinToday;
    earn(reward, reward > Econ.checkinReward ? 'Daily reward · day $checkinStreak bonus' : 'Daily reward');
    return reward;
  }

  // ─── Quiz lifecycle ──────────────────────────────────────────
  bool get dailyDoneToday => lastDailyDay == dayKey(clock());

  Future<bool> useHint() async {
    if (server) return (await spendItem('hint', cost: Econ.hintCost, label: 'Hint · 50/50')).ok;
    if (hints > 0) {
      hints--;
      _commit();
      return true;
    }
    return spend(Econ.hintCost, 'Hint · 50/50');
  }

  bool canUseHint() => hints > 0 || coins >= Econ.hintCost;

  void recordWrong(String qid) {
    final ex = mistakes.where((m) => m.qid == qid);
    if (ex.isNotEmpty) {
      ex.first.missed++;
      ex.first.due = clock();
    } else {
      mistakes.add(MistakeCard(qid, 1, clock()));
    }
  }

  /// Applies rewards, history, streak and notifications. Returns the final outcome.
  /// In server mode (with a [sessionId]) the server grades the answers and pays the reward.
  Future<QuizOutcome> finishQuiz({
    required String catId,
    required String kind,
    required List<Question> questions,
    required List<int?> choices,
    required int totalSecs,
    String label = '',
    String? sessionId,
  }) async {
    if (server && sessionId != null) {
      final r = await Backend.I.call('submitQuiz', {
        'sessionId': sessionId,
        // Keyed by question id, so a question that failed to load can't shift the others.
        'answers': {for (var i = 0; i < questions.length; i++) questions[i].id: i < choices.length ? choices[i] : null},
        'choices': choices,
        'secs': totalSecs,
      });
      for (final id in List<String>.from(r['wrongIds'] ?? const [])) {
        recordWrong(id);
      }
      final topics = (r['topics'] as Map? ?? {}).map((k, v) => MapEntry('$k', List<int>.from((v as List).map((e) => (e as num).toInt()))));
      final correct = (r['correct'] as num).toInt(), total = (r['total'] as num).toInt(), score = (r['score'] as num).toInt();
      final earned = (r['earned'] as num).toInt();
      final won = r['won'] == true;
      final avg = total == 0 ? 0 : (totalSecs / total).round();
      history.add(QuizRecord(catId, kind, correct, total, score, earned, avg, clock(), topics));
      playedDays.add(dayKey(clock()));
      if (kind == 'daily') lastDailyDay = dayKey(clock());
      for (final m in List<num>.from(r['newMilestones'] ?? const [])) {
        _notify('streak', '${m.toInt()}-day streak! +${inr(Econ.milestones[m.toInt()] ?? 0)} coins', 'Milestone reward claimed');
      }
      if (won) _notify('coin', 'You won ${inr(Econ.bigWin)} coins', '$label · $score% score');
      if (r['referralPaid'] == true) _notify('coin', 'Referral bonus +${Econ.referralBonus}', 'Thanks for joining with a friend\'s code');
      applyServerWallet();
      _commit();
      return QuizOutcome(catId: catId, kind: kind, correct: correct, total: total, score: score, earned: earned, won: won, topics: topics, avgSecs: avg);
    }
    var correct = 0;
    final topics = <String, List<int>>{};
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      final ok = choices.length > i && choices[i] == q.answer;
      if (ok) correct++;
      if (!ok && choices.length > i) recordWrong(q.id);
      final tp = topics.putIfAbsent(q.topic, () => [0, 0]);
      tp[1]++;
      if (ok) tp[0]++;
    }
    final total = questions.length;
    final score = total == 0 ? 0 : (correct * 100 / total).round();
    if (kind == 'review') {
      // Free revision (saved questions): updates the mistakes deck, nothing else.
      _commit();
      return QuizOutcome(catId: catId, kind: kind, correct: correct, total: total, score: score,
          earned: 0, won: false, topics: topics, avgSecs: total == 0 ? 0 : (totalSecs / total).round());
    }
    final bigPrize = (kind == 'daily' || kind == 'mock') && score >= Econ.winThreshold;
    final earned = bigPrize
        ? Econ.bigWin
        : kind == 'duel'
            ? 0
            : correct * Econ.perCorrect + (score >= Econ.winThreshold ? Econ.perfectBonus : 0);
    if (kind == 'daily') lastDailyDay = dayKey(clock());
    final rec = QuizRecord(catId, kind, correct, total, score, earned,
        total == 0 ? 0 : (totalSecs / total).round(), clock(), topics);
    history.add(rec);
    _markPlayed();
    if (earned > 0) {
      coins += earned;
      txns.insert(0, Txn(bigPrize ? '${kind == 'mock' ? 'Mock Test' : 'Daily Challenge'} · Win' : 'Quiz reward ($score%)',
          earned, clock(), big: bigPrize));
    }
    if (bigPrize) _notify('coin', 'You won ${inr(Econ.bigWin)} coins', '$label · $score% score');
    _commit();
    return QuizOutcome(
      catId: catId, kind: kind, correct: correct, total: total, score: score,
      earned: earned, won: bigPrize, topics: topics, avgSecs: rec.avgSecs,
    );
  }

  // ─── Mistakes (spaced repetition) ────────────────────────────
  List<MistakeCard> get dueMistakes {
    final now = clock();
    final d = mistakes.where((m) => !m.due.isAfter(now) && !questionGone(m.qid)).toList()..sort((a, b) => a.due.compareTo(b.due));
    return d;
  }

  void rateMistake(String qid, Duration next) {
    final m = mistakes.firstWhere((m) => m.qid == qid);
    m.due = clock().add(next);
    _commit();
  }

  // ─── Misc toggles ────────────────────────────────────────────
  void toggleBookmark(String capsuleId) {
    bookmarkedCapsules.contains(capsuleId) ? bookmarkedCapsules.remove(capsuleId) : bookmarkedCapsules.add(capsuleId);
    _commit();
  }

  /// Saves a question for later (or removes it). Returns false when the list is full.
  bool toggleSaved(String qid) {
    if (!savedQuestions.remove(qid)) {
      if (savedQuestions.length >= Keep.saved) return false;
      savedQuestions.add(qid);
    }
    _commit();
    return true;
  }

  void toggleTrack(String examId) {
    trackedExams.contains(examId) ? trackedExams.remove(examId) : trackedExams.add(examId);
    _commit();
  }

  /// Unlocks (if needed) and opens a previous-year paper.
  Future<SpendResult> openPaper(String key, {required bool free}) async {
    if (server) return spendItem('pyq:$key', cost: Econ.pyqCost, label: 'PYQ · $key');
    if (free || unlockedPapers.contains(key)) return const SpendResult();
    if (!spend(Econ.pyqCost, 'PYQ · $key')) return const SpendResult(error: 'Not enough coins');
    unlockedPapers.add(key);
    _commit();
    return const SpendResult();
  }

  void markRead(int i) {
    notifs[i].unread = false;
    _commit();
  }

  void markAllRead() {
    for (final n in notifs) {
      n.unread = false;
    }
    _commit();
  }

  int get unreadCount => notifs.where((n) => n.unread).length;

  // ─── Shop (demo purchases — wire to in_app_purchase for production) ─
  void purchaseCoins(int amount, int inrPrice) => earn(amount, 'Coin pack · ₹$inrPrice');
  void purchaseHints(int n, int inrPrice) {
    hints += n;
    txns.insert(0, Txn('$n Hints · ₹$inrPrice', 0, clock()));
    _commit();
  }

  void purchaseFreezePack() {
    freezes++;
    txns.insert(0, Txn('Streak Freeze · ₹79', 0, clock()));
    _commit();
  }

  void activatePro(String label) {
    pro = true;
    txns.insert(0, Txn(label, 0, clock()));
    _notify('coin', 'Welcome to $label', 'Ad-free, unlimited mocks, all 25 categories');
    _commit();
  }

  // ─── Derived stats ───────────────────────────────────────────
  int get quizzesTaken => archivedQuizzes + history.length;

  /// Lifetime [correct, total] per topic, including quizzes no longer in [history].
  Map<String, List<int>> get _topicTotals {
    final agg = {for (final e in archivedTopics.entries) e.key: [...e.value]};
    for (final r in history) {
      r.topics.forEach((k, v) {
        final a = agg.putIfAbsent(k, () => [0, 0]);
        a[0] += v[0];
        a[1] += v[1];
      });
    }
    return agg;
  }

  int get accuracy {
    var c = 0, t = 0;
    for (final v in _topicTotals.values) {
      c += v[0];
      t += v[1];
    }
    return t == 0 ? 0 : (c * 100 / t).round();
  }

  /// Up to three weakest topics (under 75%, at least 3 questions answered), weakest first.
  List<String> get smartTopics {
    final weak = _topicTotals.entries.where((e) => e.value[1] >= 3 && e.value[0] / e.value[1] < 0.75).toList()
      ..sort((a, b) => (a.value[0] / a.value[1]).compareTo(b.value[0] / b.value[1]));
    return weak.take(3).map((e) => e.key).toList();
  }

  /// Accuracy change: last 5 quizzes vs. the earlier ones.
  int get accuracyTrend {
    if (history.length < 6) return 0;
    int acc(Iterable<QuizRecord> rs) {
      final t = rs.fold<int>(0, (a, r) => a + r.total);
      return t == 0 ? 0 : (rs.fold<int>(0, (a, r) => a + r.correct) * 100 / t).round();
    }
    final recent = history.sublist(history.length - 5);
    final older = history.sublist(0, history.length - 5);
    return acc(recent) - acc(older);
  }

  Map<String, int> get topicMastery =>
      _topicTotals.map((k, v) => MapEntry(k, v[1] == 0 ? 0 : (v[0] * 100 / v[1]).round()));

  /// Rolling accuracy series for the chart.
  List<int> accuracySeries(String range) {
    final now = clock();
    Iterable<QuizRecord> rs = history;
    if (range == '7d') rs = history.where((r) => now.difference(r.at).inDays < 7);
    if (range == '30d') rs = history.where((r) => now.difference(r.at).inDays < 30);
    var c = 0, t = 0;
    if (range == 'All') {
      for (final v in archivedTopics.values) {
        c += v[0];
        t += v[1];
      }
    }
    final out = <int>[];
    for (final r in rs) {
      c += r.correct;
      t += r.total;
      out.add(t == 0 ? 0 : (c * 100 / t).round());
    }
    return out;
  }

  /// Points this week (leaderboard): 10 per correct answer + win bonuses.
  int get weeklyPoints {
    final now = clock();
    final weekStart = _dateOnly(now).subtract(Duration(days: now.weekday - 1));
    // Practice duels against the computer don't count.
    return history
        .where((r) => !r.at.isBefore(weekStart) && r.kind != 'duel')
        .fold(0, (a, r) => a + r.correct * 10 + (r.score >= 80 ? 50 : 0));
  }

}
