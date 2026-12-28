import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/admin/admin.dart';
import 'screens/analytics.dart';
import 'screens/auth.dart';
import 'screens/duel.dart';
import 'screens/exam_hub.dart';
import 'screens/mistakes.dart';
import 'screens/mock_test.dart';
import 'screens/notes.dart';
import 'screens/notifications.dart';
import 'screens/onboarding.dart';
import 'screens/settings.dart';
import 'screens/shell.dart';
import 'screens/shop.dart';
import 'screens/streak.dart';
import 'services/backend.dart';
import 'services/notifications.dart';
import 'services/purchases.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState();
  await app.load();
  Backend.I.onWallet = app.applyServerWallet;
  await Backend.I.init();
  if (Backend.I.ready) {
    if (!app.onboarded) await app.restoreFromCloud();
    unawaited(Backend.I.loadQuestions());
    unawaited(Backend.I.loadContent());
    unawaited(app.ensureServerWallet());
    unawaited(Notifications.init(app));
  }
  PurchaseService.I.onLocalGrant = app.grantProduct;
  PurchaseService.I.message.addListener(() {
    final msg = PurchaseService.I.message.value, ctx = navKey.currentContext;
    if (msg != null && ctx != null) ctx.toast(msg);
  });
  unawaited(PurchaseService.I.init());
  // Save progress before the app goes to the background.
  AppLifecycleListener(onHide: () => unawaited(Backend.I.flushSave()));
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider.value(value: app),
    ChangeNotifierProvider.value(value: Backend.I),
  ], child: const GujaratQuizApp()));
}

final routes = <String, WidgetBuilder>{
  '/mock': (_) => const MockTestScreen(),
  '/shop': (_) => const CoinShopScreen(),
  '/streak': (_) => const StreakScreen(),
  '/notes': (_) => const StudyNotesScreen(),
  '/duel': (_) => const DuelScreen(),
  '/analytics': (_) => const AnalyticsScreen(),
  '/mistakes': (_) => const MistakesScreen(),
  '/exams': (_) => const ExamHubScreen(),
  '/notifs': (_) => const NotificationsScreen(),
  '/settings': (_) => const SettingsScreen(),
  '/admin': (_) => const AdminScreen(),
};

class GujaratQuizApp extends StatelessWidget {
  const GujaratQuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final be = context.watch<Backend>();
    final t = app.t;
    // An account is required whenever the server is reachable. Players who started as
    // guests on an older build are asked to create one (their progress is kept).
    final Widget home = be.ready && !be.hasAccount && app.onboarded
        ? const AuthScreen(gate: true)
        : app.onboarded
            ? const Shell()
            : const OnboardingScreen();
    SystemChrome.setSystemUIOverlayStyle(t.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
    return MaterialApp(
      title: 'Gujarat Quiz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: t.dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: t.paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: t.primary,
          brightness: t.dark ? Brightness.dark : Brightness.light,
          surface: t.paper,
        ),
        splashFactory: NoSplash.splashFactory,
      ),
      navigatorKey: navKey,
      routes: routes,
      home: home,
    );
  }
}
