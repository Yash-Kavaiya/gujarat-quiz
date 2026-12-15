import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'auth.dart';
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
          'Gujarat Quiz v1.1 · ${context.watch<Backend>().hasAccount ? 'Progress is saved to your account and synced across devices.' : 'Progress is saved on this device.'}',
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
  bool busy = false;

  Future<void> _run(Future<void> Function() f, String? done) async {
    setState(() => busy = true);
    try {
      await f();
      if (mounted && done != null) context.toast(done);
    } catch (e) {
      if (mounted) context.toast('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(context,
        title: 'Sign out?', body: 'Your progress is saved to your account. Sign in again on any phone to continue.', ok: 'Sign out');
    if (!ok || !mounted) return;
    final app = context.read<AppState>();
    await _run(() async {
      await app.signOut();
      navKey.currentState?.popUntil((r) => r.isFirst);
    }, 'Signed out');
  }

  Future<void> _delete() async {
    final t = context.t;
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: t.card,
        title: Text('Delete account?', style: F.serif(22, c: t.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('This permanently deletes your account, coins, streak and history. It can\'t be undone.\n\nEnter your password to confirm.',
              style: F.sans(14, c: t.muted, h: 1.5)),
          const SizedBox(height: 12),
          TextField(
            controller: pass, obscureText: true, autofocus: true, style: F.sans(15, c: t.ink),
            decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: F.sans(14, c: t.muted))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('Delete forever', style: F.sans(14, w: FontWeight.w700, c: t.bad))),
        ],
      ),
    );
    final pw = pass.text;
    pass.dispose();
    if (ok != true || !mounted) return;
    final app = context.read<AppState>();
    await _run(() async {
      await app.deleteAccount(pw);
      navKey.currentState?.popUntil((r) => r.isFirst);
    }, 'Account deleted');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final be = context.watch<Backend>();
    final u = be.user;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(t),
      child: !be.ready
          ? Text('Can\'t reach the server right now, so progress is only saved on this device. It syncs once you\'re back online.',
              style: F.sans(13, c: t.muted, h: 1.5))
          : !be.hasAccount
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('You\'re not signed in', style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                  const SizedBox(height: 4),
                  Text('Create an account to keep your coins and streak when you change phones.', style: F.sans(12, c: t.muted)),
                  const SizedBox(height: 12),
                  PrimaryBtn('Create account or sign in',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthScreen()))),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('Signed in as', style: F.sans(12, c: t.muted)),
                  const SizedBox(height: 2),
                  Text(u!.email ?? '', style: F.sans(15, w: FontWeight.w600, c: t.ink)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Icon(be.emailVerified ? Icons.verified_outlined : Icons.error_outline, size: 16, color: be.emailVerified ? t.ok : t.bad),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(be.emailVerified ? 'Email verified' : 'Email not verified yet',
                          style: F.sans(13, w: FontWeight.w600, c: be.emailVerified ? t.ok : t.bad)),
                    ),
                  ]),
                  if (!be.emailVerified) ...[
                    const SizedBox(height: 6),
                    Text('Open the link we emailed to ${u.email}, then tap "I\'ve verified".', style: F.sans(12, c: t.muted, h: 1.4)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: SecondaryBtn('Resend email',
                          onTap: busy ? null : () => _run(be.resendVerification, 'Verification email sent'))),
                      const SizedBox(width: 8),
                      Expanded(child: SecondaryBtn('I\'ve verified',
                          onTap: busy ? null : () => _run(be.reloadUser, null))),
                    ]),
                  ],
                  const SizedBox(height: 12),
                  Text('Progress syncs automatically and restores when you sign in on another phone.', style: F.sans(12, c: t.muted, h: 1.4)),
                  const SizedBox(height: 12),
                  SecondaryBtn('Change password', onTap: busy ? null : () => _run(() => be.sendPasswordReset(u.email!), 'Password reset link sent to ${u.email}')),
                  const SizedBox(height: 8),
                  SecondaryBtn('Sign out', onTap: busy ? null : _signOut),
                  const SizedBox(height: 8),
                  SecondaryBtn('Delete account', fg: t.bad, onTap: busy ? null : _delete),
                ]),
    );
  }
}
