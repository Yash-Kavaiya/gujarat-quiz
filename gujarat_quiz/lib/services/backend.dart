import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../data/content.dart';
import '../data/questions.dart';
import '../firebase_options.dart';
import 'question_import.dart';

/// Firebase layer. Every method is a safe no-op when Firebase isn't configured,
/// so the app keeps working fully offline.
///
/// Firestore layout:
///   questions/{id}                     {q, gu?, opts[], answer, topic, why, active, createdAt, createdBy}
///   users/{uid}                        {state: (AppState JSON), name, updatedAt}
///   leaderboard/{weekId}/entries/{uid} {name, points, updatedAt}
///   admins/{uid}                       {email}   ← created by hand in the console
///   config/app                         {serverEconomy: bool}
///   wallets/{uid} (+ /txns, /sessions) server-owned balances (Cloud Functions only)
///   exams/ capsules/ papers/ announcements/   admin-managed content
///   duels/{CODE}                       live 1v1 rooms
class Backend extends ChangeNotifier {
  Backend._();
  static final Backend I = Backend._();

  static const useEmulators = bool.fromEnvironment('USE_EMULATORS');

  bool ready = false;
  String? initError;
  bool isAdmin = false;

  /// When true (set by an admin in config/app after deploying Cloud Functions), every coin
  /// movement goes through the server and the wallet below is the source of truth.
  bool serverEconomy = false;

  /// Latest server wallet + transactions (server-economy mode only).
  Map<String, dynamic>? wallet;
  List<Map<String, dynamic>> walletTxns = [];
  StreamSubscription? _walletSub, _txnSub;
  void Function()? onWallet;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  User? get user => ready ? _auth.currentUser : null;
  bool get hasAccount => user != null && !user!.isAnonymous;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      if (useEmulators) {
        // Local testing only: flutter run/build --dart-define=USE_EMULATORS=true
        await _auth.useAuthEmulator('localhost', 9099);
        _db.useFirestoreEmulator('localhost', 8080);
        _fns.useFunctionsEmulator('localhost', 5001);
      }
      ready = true;
    } catch (e) {
      initError = '$e';
      debugPrint('Firebase disabled: $e');
      return;
    }
    try {
      if (_auth.currentUser == null) await _auth.signInAnonymously();
    } catch (e) {
      debugPrint('Anonymous sign-in failed (enable it in Firebase Auth): $e');
    }
    await refreshAdmin();
    await loadConfig();
    _auth.authStateChanges().listen((_) async {
      await refreshAdmin();
      _listenWallet();
      notifyListeners();
    });
    _listenWallet();
    notifyListeners();
  }

  Future<void> loadConfig() async {
    try {
      final c = await _db.collection('config').doc('app').get();
      serverEconomy = c.data()?['serverEconomy'] == true;
    } catch (e) {
      debugPrint('config load failed: $e');
    }
  }

  // ─── Cloud Functions ─────────────────────────────────────────
  FirebaseFunctions get _fns => FirebaseFunctions.instanceFor(region: 'asia-south1');

  /// Calls a callable function. Throws [ServerError] with a user-readable message.
  Future<Map<String, dynamic>> call(String name, [Map<String, dynamic>? data]) async {
    if (!ready) throw const ServerError('Not connected to the server.');
    try {
      final r = await _fns.httpsCallable(name).call<dynamic>(data ?? const {});
      final m = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : <String, dynamic>{};
      final w = m['wallet'];
      if (w is Map) _applyWallet(Map<String, dynamic>.from(w));
      return m;
    } on FirebaseFunctionsException catch (e) {
      throw ServerError(e.message ?? e.code);
    } catch (e) {
      throw ServerError('Network error — check your connection. ($e)');
    }
  }

  void _applyWallet(Map<String, dynamic> w) {
    wallet = w;
    onWallet?.call();
    notifyListeners();
  }

  void _listenWallet() {
    _walletSub?.cancel();
    _txnSub?.cancel();
    final uid = user?.uid;
    if (!ready || !serverEconomy || uid == null) return;
    final ref = _db.collection('wallets').doc(uid);
    _walletSub = ref.snapshots().listen((d) {
      final data = d.data();
      if (data == null) return;
      final pu = data['proUntil'];
      _applyWallet({
        ...data,
        'pro': data['proLifetime'] == true || (pu is num && pu > DateTime.now().millisecondsSinceEpoch),
      });
    }, onError: (e) => debugPrint('wallet listen: $e'));
    _txnSub = ref.collection('txns').orderBy('at', descending: true).limit(30).snapshots().listen((s) {
      walletTxns = s.docs.map((d) {
        final m = d.data();
        final at = m['at'];
        return {...m, 'at': at is Timestamp ? at.toDate() : DateTime.now()};
      }).toList();
      onWallet?.call();
      notifyListeners();
    }, onError: (e) => debugPrint('txns listen: $e'));
  }

  Future<bool> walletExists() async {
    final uid = user?.uid;
    if (uid == null) return false;
    try {
      return (await _db.collection('wallets').doc(uid).get()).exists;
    } catch (_) {
      return false;
    }
  }

  // ─── Admin-managed content ───────────────────────────────────
  Future<List<(String, Map<String, dynamic>)>> listDocs(String collection, {String? orderBy}) async {
    if (!ready) return [];
    Query<Map<String, dynamic>> q = _db.collection(collection);
    if (orderBy != null) q = q.orderBy(orderBy);
    final s = await q.limit(500).get();
    return s.docs.map((d) => (d.id, d.data())).toList();
  }

  Future<String> saveDoc(String collection, String? id, Map<String, dynamic> data) async {
    _requireAdmin();
    final ref = id == null ? _db.collection(collection).doc() : _db.collection(collection).doc(id);
    await ref.set({...data, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: false));
    return ref.id;
  }

  Future<void> deleteDoc(String collection, String id) async {
    _requireAdmin();
    await _db.collection(collection).doc(id).delete();
  }

  Future<void> setServerEconomy(bool on) async {
    _requireAdmin();
    await _db.collection('config').doc('app').set({'serverEconomy': on}, SetOptions(merge: true));
    serverEconomy = on;
    _listenWallet();
    notifyListeners();
  }

  /// Copies the built-in question bank into Firestore with the same ids (needed for
  /// server-side grading) and returns how many were written.
  Future<int> seedBuiltInQuestions() async {
    _requireAdmin();
    var n = 0;
    for (var i = 0; i < questionBank.length; i += 400) {
      final b = _db.batch();
      for (final q in questionBank.skip(i).take(400)) {
        b.set(_db.collection('questions').doc(q.id), {
          'q': q.q, if (q.gu != null) 'gu': q.gu, 'opts': q.opts, 'answer': q.answer,
          'topic': q.topic, 'why': q.why, 'active': true, 'builtIn': true,
          'createdAt': FieldValue.serverTimestamp(), 'createdBy': user!.uid,
        });
        n++;
      }
      await b.commit();
    }
    return n;
  }

  /// Loads admin-managed exams, capsules and papers (falls back to built-in content).
  Future<void> loadContent() async {
    if (!ready) return;
    try {
      final ex = await _db.collection('exams').get();
      final caps = await _db.collection('capsules').orderBy('order').get();
      final pp = await _db.collection('papers').get();
      applyRemoteContent(
        ex: ex.docs.map((d) => Exam.fromMap(d.id, d.data())).toList(),
        caps: caps.docs.map((d) => Capsule.fromMap(d.id, d.data())).toList(),
        pp: pp.docs.map((d) => Paper.fromMap(d.data())).toList(),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('loadContent: $e');
    }
  }

  /// Writes the built-in exams, capsules and papers to Firestore so admins can edit them.
  Future<void> seedBuiltInContent() async {
    _requireAdmin();
    final b = _db.batch();
    for (final e in exams) {
      b.set(_db.collection('exams').doc(e.id), e.toMap());
    }
    for (final (i, c) in capsules.indexed) {
      b.set(_db.collection('capsules').doc(c.id), c.toMap(i));
    }
    for (final p in papers) {
      b.set(_db.collection('papers').doc(p.key.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')), p.toMap());
    }
    await b.commit();
  }

  /// Latest admin announcements for the Inbox.
  Future<List<(String, Map<String, dynamic>)>> announcements() async {
    if (!ready || user == null) return [];
    try {
      final s = await _db.collection('announcements').orderBy('at', descending: true).limit(20).get();
      return s.docs.map((d) => (d.id, d.data())).toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Live duels ──────────────────────────────────────────────
  Stream<Map<String, dynamic>?> duelStream(String code) =>
      _db.collection('duels').doc(code).snapshots().map((d) => d.data());

  Future<void> submitDuelAnswer(String code, int index, int choice) async {
    final uid = user!.uid;
    await _db.collection('duels').doc(code).update({'answers.$uid.$index': choice});
  }

  // ─── Push tokens ─────────────────────────────────────────────
  Future<void> saveFcmToken(String token) async {
    final uid = user?.uid;
    if (!ready || uid == null) return;
    try {
      await _db.collection('users').doc(uid).set({'fcmTokens': FieldValue.arrayUnion([token])}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('saveFcmToken: $e');
    }
  }

  // ─── Accounts ───────────────────────────────────────────────
  /// Creates an email account. If this device is signed in anonymously, the anonymous
  /// user is upgraded in place (same uid), so any progress made so far is kept.
  /// Throws [AuthError] with a user-readable message.
  Future<void> signUp({required String name, required String email, required String password}) async {
    await _authCall(() async {
      final cred = EmailAuthProvider.credential(email: email, password: password);
      final u = _auth.currentUser;
      final User created;
      if (u != null && u.isAnonymous) {
        created = (await u.linkWithCredential(cred)).user!;
      } else {
        created = (await _auth.createUserWithEmailAndPassword(email: email, password: password)).user!;
      }
      await created.updateDisplayName(name);
      try {
        await created.sendEmailVerification();
      } catch (e) {
        debugPrint('sendEmailVerification: $e');
      }
      await created.reload();
    });
    await refreshAdmin();
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    await _authCall(() => _auth.signInWithEmailAndPassword(email: email, password: password));
    await refreshAdmin();
    await loadConfig();
    _listenWallet();
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) =>
      _authCall(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> resendVerification() => _authCall(() => _auth.currentUser!.sendEmailVerification());

  /// Re-reads the user from the server (e.g. after they click the verification link).
  Future<void> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
    } catch (_) {}
    notifyListeners();
  }

  bool get emailVerified => user?.emailVerified ?? false;

  Future<void> updateDisplayName(String name) async {
    if (!ready) return;
    try {
      await _auth.currentUser?.updateDisplayName(name);
    } catch (e) {
      debugPrint('updateDisplayName: $e');
    }
  }

  /// Signs out. Pending progress is saved first; the device then continues as a fresh
  /// anonymous user (needed to read public content before the next sign-in).
  Future<void> signOut() async {
    await flushSave();
    _walletSub?.cancel();
    _txnSub?.cancel();
    wallet = null;
    walletTxns = [];
    await _auth.signOut();
    isAdmin = false;
    try {
      await _auth.signInAnonymously();
    } catch (_) {}
    notifyListeners();
  }

  /// Permanently deletes the account and its synced progress. Needs the current
  /// password (Firebase requires a recent sign-in to delete an account).
  Future<void> deleteAccount(String password) async {
    final u = _auth.currentUser;
    if (u == null || u.isAnonymous || u.email == null) throw const AuthError('You are not signed in.');
    await _authCall(() => u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password)));
    _saveDebounce?.cancel();
    _pendingSave = null;
    try {
      await _db.collection('users').doc(u.uid).delete();
    } catch (e) {
      debugPrint('delete user doc: $e');
    }
    await _authCall(u.delete);
    _walletSub?.cancel();
    _txnSub?.cancel();
    wallet = null;
    walletTxns = [];
    isAdmin = false;
    try {
      await _auth.signInAnonymously();
    } catch (_) {}
    notifyListeners();
  }

  Future<T> _authCall<T>(Future<T> Function() f) async {
    if (!ready) throw const AuthError('Can\'t reach the server. Check your internet connection.');
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw AuthError(authMessage(e.code, e.message));
    }
  }

  Future<void> refreshAdmin() async {
    final u = user;
    if (u == null || u.isAnonymous) {
      isAdmin = false;
      return;
    }
    try {
      isAdmin = (await _db.collection('admins').doc(u.uid).get()).exists;
    } catch (_) {
      isAdmin = false;
    }
  }

  // ─── Questions ──────────────────────────────────────────────
  /// Loads active questions into [remoteQuestions]. Returns how many were loaded.
  Future<int> loadQuestions() async {
    if (!ready || user == null) return 0;
    try {
      final snap = await _db.collection('questions').where('active', isEqualTo: true).limit(10000).get();
      final qs = snap.docs.map((d) => questionFromMap(d.id, d.data())).whereType<Question>().toList();
      remoteQuestions
        ..clear()
        ..addAll(qs);
      return qs.length;
    } catch (e) {
      debugPrint('loadQuestions failed: $e');
      return 0;
    }
  }

  /// Bulk upload in batches of 400. Calls [onProgress] with the number written so far.
  Future<int> uploadQuestions(List<Map<String, dynamic>> items, {void Function(int done)? onProgress}) async {
    _requireAdmin();
    var done = 0;
    for (var i = 0; i < items.length; i += 400) {
      final batch = _db.batch();
      for (final m in items.skip(i).take(400)) {
        batch.set(_db.collection('questions').doc(), {
          ...m,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': user!.uid,
        });
      }
      await batch.commit();
      done = (i + 400).clamp(0, items.length);
      onProgress?.call(done);
    }
    await loadQuestions();
    return done;
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> listQuestions({int limit = 200}) async {
    _requireAdmin();
    final snap = await _db.collection('questions').orderBy('createdAt', descending: true).limit(limit).get();
    return snap.docs;
  }

  Future<int> countQuestions() async {
    if (!ready) return 0;
    final agg = await _db.collection('questions').count().get();
    return agg.count ?? 0;
  }

  Future<void> setQuestionActive(String id, bool active) async {
    _requireAdmin();
    await _db.collection('questions').doc(id).update({'active': active});
  }

  Future<void> updateQuestion(String id, Map<String, dynamic> data) async {
    _requireAdmin();
    await _db.collection('questions').doc(id).update(data);
  }

  Future<void> deleteQuestions(List<String> ids) async {
    _requireAdmin();
    for (var i = 0; i < ids.length; i += 400) {
      final b = _db.batch();
      for (final id in ids.skip(i).take(400)) {
        b.delete(_db.collection('questions').doc(id));
      }
      await b.commit();
    }
  }

  void _requireAdmin() {
    if (!ready) throw StateError('Firebase is not configured');
    if (!isAdmin) throw StateError('Not an admin');
  }

  // ─── User progress sync ─────────────────────────────────────
  Timer? _saveDebounce;
  Future<void> Function()? _pendingSave;

  /// Writes any debounced save right away (before sign-out).
  Future<void> flushSave() async {
    _saveDebounce?.cancel();
    final p = _pendingSave;
    _pendingSave = null;
    if (p != null) await p();
  }

  void saveUserState(Map<String, dynamic> state, {required String name, required int weeklyPoints, required String weekId}) {
    if (!ready || user == null) return;
    _saveDebounce?.cancel();
    final uidAtSave = user!.uid;
    _pendingSave = () async {
      final uid = user?.uid;
      // Never write one account's progress into another account.
      if (uid == null || uid != uidAtSave) return;
      try {
        await _db.collection('users').doc(uid).set({
          'state': state,
          'name': name,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)); // keep fcmTokens
        if (weeklyPoints > 0 && !serverEconomy) {
          await _db.collection('leaderboard').doc(weekId).collection('entries').doc(uid).set({
            'name': name,
            'points': weeklyPoints,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      } catch (e) {
        debugPrint('sync failed: $e');
      }
    };
    _saveDebounce = Timer(const Duration(seconds: 2), () => flushSave());
  }

  Future<Map<String, dynamic>?> loadUserState() async {
    if (!ready || user == null) return null;
    try {
      final d = await _db.collection('users').doc(user!.uid).get();
      final s = d.data()?['state'];
      return s is Map ? Map<String, dynamic>.from(s) : null;
    } catch (e) {
      debugPrint('loadUserState failed: $e');
      return null;
    }
  }

  // ─── Leaderboard ────────────────────────────────────────────
  /// This week's real leaderboard: top 50 entries plus the signed-in player's own
  /// points and rank (null when they haven't scored this week). Null if offline.
  Future<WeeklyBoard?> weeklyLeaderboard(String weekId) async {
    if (!ready || user == null) return null;
    try {
      final uid = user!.uid;
      final col = _db.collection('leaderboard').doc(weekId).collection('entries');
      final top = await col.orderBy('points', descending: true).limit(50).get();
      final rows = [
        for (final d in top.docs)
          LbRow(d.id == uid ? 'You' : (d.data()['name'] as String? ?? 'Aspirant'), '', (d.data()['points'] as num? ?? 0).toInt()),
      ];
      final mine = await col.doc(uid).get();
      final myPoints = (mine.data()?['points'] as num?)?.toInt() ?? 0;
      int? rank;
      if (myPoints > 0) {
        final above = await col.where('points', isGreaterThan: myPoints).count().get();
        rank = (above.count ?? 0) + 1;
      }
      final total = (await col.count().get()).count ?? rows.length;
      return WeeklyBoard(rows, myPoints, rank, total);
    } catch (e) {
      debugPrint('leaderboard failed: $e');
      return null;
    }
  }
}

class WeeklyBoard {
  final List<LbRow> top;
  final int myPoints, players;
  final int? myRank;
  const WeeklyBoard(this.top, this.myPoints, this.myRank, this.players);
}

String weekId(DateTime now) {
  final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
  return '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
}

class AuthError implements Exception {
  final String message;
  const AuthError(this.message);
  @override
  String toString() => message;
}

/// Firebase Auth error codes → messages a player can act on.
String authMessage(String code, [String? fallback]) => switch (code) {
      'invalid-email' => 'That email address doesn\'t look right.',
      'email-already-in-use' || 'credential-already-in-use' => 'An account already exists with this email. Sign in instead.',
      'weak-password' => 'Choose a stronger password (at least 6 characters).',
      'user-not-found' || 'wrong-password' || 'invalid-credential' || 'invalid-login-credentials' => 'Email or password is incorrect.',
      'user-disabled' => 'This account has been disabled.',
      'too-many-requests' => 'Too many attempts. Wait a few minutes and try again.',
      'network-request-failed' => 'No internet connection. Check it and try again.',
      'requires-recent-login' => 'For security, sign out and sign in again, then retry.',
      'operation-not-allowed' => 'Email sign-in isn\'t enabled on the server.',
      'missing-email' => 'Enter your email address.',
      _ => fallback ?? 'Something went wrong ($code). Please try again.',
    };

class ServerError implements Exception {
  final String message;
  const ServerError(this.message);
  @override
  String toString() => message;
}
