import 'package:material_ui/material_ui.dart';

import '../services/backend.dart';
import '../state/app_state.dart';
import 'auth.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // 0 welcome, 1 goal, 2 name + referral, 3 bonus. Signed-in players skip the welcome.
  late int phase = Backend.I.hasAccount ? 1 : 0;
  String? goal;
  final nameCtl = TextEditingController();
  final refCtl = TextEditingController();
  bool claiming = false;

  static const goals = [
    ('gpsc', 'GPSC Class 1 & 2', 'Prelims & Mains'),
    ('gsssb', 'GSSSB Clerk', 'CCE pattern'),
    ('talati', 'Talati cum Mantri', 'GPSSB'),
    ('psi', 'Police Sub Inspector', 'Physical + Written'),
    ('explore', 'Just exploring', 'Show me everything'),
  ];

  @override
  void initState() {
    super.initState();
    nameCtl.text = context.app.name;
  }

  Future<void> _auth(AuthMode mode) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => AuthScreen(initial: mode)));
    if (ok != true || !mounted) return;
    // Signed in to an account that already finished onboarding → the app opens directly.
    if (context.app.onboarded) return;
    setState(() {
      nameCtl.text = context.app.name;
      phase = 1;
    });
  }

  @override
  void dispose() {
    nameCtl.dispose();
    refCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      backgroundColor: t.paper,
      body: Stack(children: [
        Positioned(
          right: -40, top: 80,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.05,
              child: Container(
                width: 280, height: 280,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: t.ink, width: 1.4)),
                alignment: Alignment.center,
                child: Text('ગ', style: F.serif(62, w: FontWeight.w700, c: t.ink)),
              ),
            ),
          ),
        ),
        SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(key: ValueKey(phase), child: _phase(t)),
          ),
        ),
      ]),
    );
  }

  Widget _phase(Tk t) {
    switch (phase) {
      case 0:
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('GUJARAT · EST. 1960', style: F.eyebrow(t, ls: 2)),
            const SizedBox(height: 14),
            Text.rich(TextSpan(style: F.serif(44, c: t.ink, ls: -1.2, h: 1.02), children: [
              const TextSpan(text: 'Every\naspirant\n'),
              TextSpan(text: 'deserves', style: F.serif(44, c: t.primary, ls: -1.2, h: 1.02, italic: true)),
              const TextSpan(text: '\na fair shot.'),
            ])),
            const SizedBox(height: 20),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text('Practice questions for GPSC, GSSSB, GPSSB and police exams, with explanations. Built for Gujarat.',
                  style: F.sans(15, c: t.muted, h: 1.5)),
            ),
            const Spacer(),
            if (Backend.I.ready) ...[
              PrimaryBtn('Create account →', onTap: () => _auth(AuthMode.signUp)),
              const SizedBox(height: 10),
              SecondaryBtn('I already have an account', bg: Colors.transparent, onTap: () => _auth(AuthMode.signIn)),
            ] else ...[
              Text('Can\'t reach the server, so you\'ll start offline on this device. Create an account from Settings once you\'re online.',
                  style: F.sans(12, c: t.muted, h: 1.4)),
              const SizedBox(height: 10),
              PrimaryBtn('Start offline →', onTap: () => setState(() => phase = 1)),
            ],
          ]),
        );
      case 1:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Step 1 of 2', style: F.sans(13, w: FontWeight.w600, c: t.muted)),
            const SizedBox(height: 8),
            Text('What are you preparing for?', style: F.serif(30, c: t.ink, ls: -0.6, h: 1.1)),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(children: [
                for (final g in goals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Tap(
                      onTap: () => setState(() => goal = g.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: cardDeco(t, r: 14, bg: goal == g.$1 ? t.ink : t.card, border: goal == g.$1 ? t.ink : t.line, bw: 1.5),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(g.$2, style: F.sans(16, w: FontWeight.w600, c: goal == g.$1 ? t.paper : t.ink)),
                              const SizedBox(height: 2),
                              Text(g.$3, style: F.sans(13, c: withA(goal == g.$1 ? t.paper : t.ink, 0.7))),
                            ]),
                          ),
                          Container(
                            width: 20, height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: goal == g.$1 ? t.paper : Colors.transparent,
                              border: Border.all(color: goal == g.$1 ? t.paper : t.line, width: 1.5),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            PrimaryBtn('Continue →', onTap: goal == null ? null : () => setState(() => phase = 2)),
          ]),
        );
      case 2:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Step 2 of 2', style: F.sans(13, w: FontWeight.w600, c: t.muted)),
            const SizedBox(height: 8),
            Text('What should we call you?', style: F.serif(30, c: t.ink, ls: -0.6, h: 1.1)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: cardDeco(t, r: 14, bw: 1.5),
              child: TextField(
                controller: nameCtl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: F.sans(17, w: FontWeight.w600, c: t.ink),
                cursorColor: t.primary,
                decoration: InputDecoration(border: InputBorder.none, hintText: 'Your name', hintStyle: F.sans(17, c: t.muted)),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 10),
            Text('Shown on leaderboards and in duels. You can change it later.', style: F.sans(13, c: t.muted, h: 1.4)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              decoration: cardDeco(t, r: 14),
              child: TextField(
                controller: refCtl,
                textCapitalization: TextCapitalization.characters,
                style: F.mono(15, c: t.ink),
                cursorColor: t.primary,
                decoration: InputDecoration(border: InputBorder.none, hintText: 'Friend\'s referral code (optional)', hintStyle: F.sans(14, c: t.muted)),
              ),
            ),
            const Spacer(),
            PrimaryBtn('Continue →', onTap: nameCtl.text.trim().isEmpty ? null : () => setState(() => phase = 3)),
          ]),
        );
      default:
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
          child: Column(children: [
            const Spacer(),
            Stack(alignment: Alignment.center, children: [
              Container(
                width: 200, height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [withA(t.primary, 0.2), withA(t.primary, 0)]),
                ),
              ),
              const Floating(child: Coin(size: 120, glow: true)),
            ]),
            const SizedBox(height: 32),
            Text('WELCOME GIFT', style: F.eyebrow(t, c: t.primary)),
            const SizedBox(height: 10),
            Text('+${Econ.signupBonus} coins', style: F.serif(44, w: FontWeight.w600, c: t.ink, ls: -1.2, h: 1)),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text('Enough for 5 practice quizzes or 1 full mock test — on the house.',
                  textAlign: TextAlign.center, style: F.sans(15, c: t.muted, h: 1.5)),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: PrimaryBtn('Claim & continue',
                  onTap: claiming
                      ? null
                      : () async {
                          setState(() => claiming = true);
                          await context.app.completeOnboarding(goalId: goal ?? 'explore', displayName: nameCtl.text, referral: refCtl.text);
                        }),
            ),
          ]),
        );
    }
  }
}
