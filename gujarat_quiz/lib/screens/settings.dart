import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'shell.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final ctl = TextEditingController(text: context.read<AppState>().name);

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    return GqPage(back: true, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Headline(eyebrow: 'Settings', line1: 'Make it', accent: 'yours.'),
      ),
      const SectionTitle('Theme'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          for (final th in Tk.all) ...[
            Expanded(
              child: Tap(
                onTap: () => app.setTheme(th.name),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(12),
                  decoration: cardDeco(t, r: 14, bg: th.paper, border: app.themeName == th.name ? t.ink : t.line, bw: app.themeName == th.name ? 2 : 1),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final c in [th.primary, th.accent, th.ink])
                        Container(width: 14, height: 14, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
                    ]),
                    const SizedBox(height: 8),
                    Text(th.name[0].toUpperCase() + th.name.substring(1), style: F.sans(12, w: FontWeight.w700, c: th.ink)),
                  ]),
                ),
              ),
            ),
            if (th != Tk.all.last) const SizedBox(width: 8),
          ],
        ]),
      ),
      const SectionTitle('Display name'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: cardDeco(t, r: 14),
              child: TextField(
                controller: ctl,
                style: F.sans(15, w: FontWeight.w600, c: t.ink),
                cursorColor: t.primary,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PrimaryBtn('Save', pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 14), onTap: () {
            app.setName(ctl.text);
            FocusScope.of(context).unfocus();
            context.toast('Name updated');
          }),
        ]),
      ),
      const SectionTitle('Account & sync'),
      const _AccountCard(),
      const SectionTitle('About'),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: cardDeco(t),
        child: Text(
          'Gujarat Quiz v1.1 · Progress is saved on this device${context.watch<Backend>().ready ? ' and synced to the cloud' : ''}. Purchases in this build are demo transactions — no money is charged.',
          style: F.sans(13, c: t.muted, h: 1.5),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: SecondaryBtn('Admin panel →', onTap: () => Navigator.of(context).pushNamed('/admin')),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: SecondaryBtn('Reset all progress', fg: t.bad, onTap: () async {
          final ok = await confirmDialog(context,
              title: 'Reset everything?', body: 'Coins, streak, history and settings on this device will be erased.', ok: 'Reset', okColor: t.bad);
          if (!ok || !context.mounted) return;
          goTab(context, 0);
          await app.resetAll();
        }),
      ),
    ]);
  }
}


class _AccountCard extends StatefulWidget {
  const _AccountCard();
  @override
  State<_AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<_AccountCard> {
  final email = TextEditingController(), pass = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f, String done) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await f();
      if (mounted) context.toast(done);
    } catch (e) {
      error = '$e'.replaceAll(RegExp(r'^\[.*?\]\s*'), '');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _field(Tk t, TextEditingController c, String hint, {bool obscure = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: cardDeco(t, r: 14),
        child: TextField(
          controller: c, obscureText: obscure, style: F.sans(14, c: t.ink), cursorColor: t.primary,
          keyboardType: obscure ? TextInputType.visiblePassword : TextInputType.emailAddress,
          decoration: InputDecoration(border: InputBorder.none, hintText: hint, hintStyle: F.sans(14, c: t.muted)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final be = context.watch<Backend>();
    final app = context.read<AppState>();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(t),
      child: !be.ready
          ? Text('Cloud sync is off in this build (Firebase not configured). Progress stays on this device.', style: F.sans(13, c: t.muted, h: 1.5))
          : be.hasAccount
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Signed in as ${be.user!.email}', style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                  const SizedBox(height: 4),
                  Text('Progress syncs automatically and restores on any device.', style: F.sans(12, c: t.muted)),
                  const SizedBox(height: 12),
                  SecondaryBtn('Sign out', onTap: busy ? null : () => _run(be.signOut, 'Signed out')),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Back up your progress', style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                  const SizedBox(height: 4),
                  Text('Create an account to keep coins & streak when you change phones.', style: F.sans(12, c: t.muted)),
                  const SizedBox(height: 12),
                  _field(t, email, 'Email'),
                  const SizedBox(height: 8),
                  _field(t, pass, 'Password (6+ characters)', obscure: true),
                  if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: F.sans(12, c: t.bad))),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: PrimaryBtn('Create account', onTap: busy ? null : () => _run(() async {
                            await be.createAccount(email.text.trim(), pass.text);
                            app.syncNow();
                          }, 'Account created — progress backed up')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SecondaryBtn('Sign in', onTap: busy ? null : () => _run(() async {
                            await be.signIn(email.text.trim(), pass.text);
                            if (!await app.restoreFromCloud()) app.syncNow();
                          }, 'Signed in — progress restored')),
                    ),
                  ]),
                ]),
    );
  }
}
