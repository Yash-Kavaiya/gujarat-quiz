import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

enum AuthMode { signUp, signIn, reset }

/// Email + password sign-up, sign-in and password reset, backed by Firebase Auth.
///
/// Pops with `true` once the player is signed in (sign-up or sign-in). After sign-in the
/// account's saved progress has already been restored into [AppState].
class AuthScreen extends StatefulWidget {
  final AuthMode initial;
  /// Shown as a full screen (no back button), e.g. when an account is required.
  final bool gate;
  const AuthScreen({super.key, this.initial = AuthMode.signUp, this.gate = false});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late AuthMode mode = widget.initial;
  final _form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController();
  final pass = TextEditingController(), confirm = TextEditingController();
  bool busy = false, showPass = false;
  String? error, info;

  @override
  void initState() {
    super.initState();
    final n = context.read<AppState>().name;
    if (n.isNotEmpty) name.text = n;
  }

  @override
  void dispose() {
    for (final c in [name, email, pass, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _switch(AuthMode m) => setState(() {
        mode = m;
        error = null;
        info = null;
      });

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
      info = null;
    });
    final be = Backend.I, app = context.read<AppState>();
    final mail = email.text.trim();
    try {
      switch (mode) {
        case AuthMode.signUp:
          await be.signUp(name: name.text.trim(), email: mail, password: pass.text);
          app.afterSignUp(name.text);
          if (mounted) context.toast('Account created. We sent a verification link to $mail');
          if (mounted && !widget.gate) Navigator.of(context).pop(true);
        case AuthMode.signIn:
          await be.signIn(mail, pass.text);
          await app.afterSignIn();
          if (mounted) context.toast('Signed in as $mail');
          if (mounted && !widget.gate) Navigator.of(context).pop(true);
        case AuthMode.reset:
          await be.sendPasswordReset(mail);
          setState(() {
            info = 'If an account exists for $mail, a reset link is on its way. Check your inbox and spam folder.';
            mode = AuthMode.signIn;
          });
      }
    } on AuthError catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Something went wrong: $e';
    }
    if (mounted) setState(() => busy = false);
  }

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final (eyebrow, line1, accent, cta) = switch (mode) {
      AuthMode.signUp => ('Create account', 'Save your', 'progress.', 'Create account'),
      AuthMode.signIn => ('Welcome back', 'Sign in to', 'continue.', 'Sign in'),
      AuthMode.reset => ('Forgot password', 'Reset your', 'password.', 'Send reset link'),
    };
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 32), children: [
            if (!widget.gate || mode == AuthMode.reset)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: Icon(Icons.arrow_back, color: t.ink),
                  onPressed: mode == AuthMode.reset ? () => _switch(AuthMode.signIn) : () => Navigator.of(context).maybePop(false),
                ),
              )
            else
              const SizedBox(height: 32),
            const SizedBox(height: 8),
            Headline(eyebrow: eyebrow, line1: line1, accent: accent, size: 34),
            const SizedBox(height: 8),
            Text(
              switch (mode) {
                AuthMode.signUp => 'Your coins, streak and history are saved to your account and restore on any phone.',
                AuthMode.signIn => 'Use the email and password you signed up with.',
                AuthMode.reset => 'Enter your account email and we\'ll send you a link to choose a new password.',
              },
              style: F.sans(14, c: t.muted, h: 1.5),
            ),
            const SizedBox(height: 24),
            if (mode == AuthMode.signUp) ...[
              _Field(
                key: ValueKey('name-$mode'),
                t: t, controller: name, label: 'Your name', icon: Icons.person_outline,
                caps: TextCapitalization.words, autofill: const [AutofillHints.name],
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return 'Enter your name';
                  if (s.length > 40) return 'Keep it under 40 characters';
                  return null;
                },
              ),
              const SizedBox(height: 12),
            ],
            _Field(
              key: ValueKey('email-$mode'),
              t: t, controller: email, label: 'Email', icon: Icons.mail_outline,
              keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email],
              validator: (v) => _emailRe.hasMatch((v ?? '').trim()) ? null : 'Enter a valid email address',
            ),
            if (mode != AuthMode.reset) ...[
              const SizedBox(height: 12),
              _Field(
                key: ValueKey('pass-$mode'),
                t: t, controller: pass, label: 'Password', icon: Icons.lock_outline, obscure: !showPass,
                autofill: [mode == AuthMode.signUp ? AutofillHints.newPassword : AutofillHints.password],
                suffix: IconButton(
                  icon: Icon(showPass ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: t.muted, size: 20),
                  onPressed: () => setState(() => showPass = !showPass),
                ),
                onSubmit: mode == AuthMode.signIn ? (_) => _submit() : null,
                validator: (v) {
                  final s = v ?? '';
                  if (s.isEmpty) return 'Enter your password';
                  if (mode == AuthMode.signUp && s.length < 6) return 'At least 6 characters';
                  return null;
                },
              ),
            ],
            if (mode == AuthMode.signUp) ...[
              const SizedBox(height: 12),
              _Field(
                key: ValueKey('confirm-$mode'),
                t: t, controller: confirm, label: 'Confirm password', icon: Icons.lock_outline, obscure: !showPass,
                autofill: const [AutofillHints.newPassword],
                onSubmit: (_) => _submit(),
                validator: (v) => v == pass.text ? null : 'Passwords don\'t match',
              ),
            ],
            if (mode == AuthMode.signIn)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : () => _switch(AuthMode.reset),
                  child: Text('Forgot password?', style: F.sans(13, w: FontWeight.w600, c: t.primary)),
                ),
              ),
            if (error != null) _Banner(t: t, text: error!, bad: true),
            if (info != null) _Banner(t: t, text: info!, bad: false),
            const SizedBox(height: 16),
            PrimaryBtn(busy ? 'Please wait…' : cta, onTap: busy ? null : _submit),
            const SizedBox(height: 16),
            if (mode != AuthMode.reset)
              Center(
                child: TextButton(
                  onPressed: busy ? null : () => _switch(mode == AuthMode.signUp ? AuthMode.signIn : AuthMode.signUp),
                  child: Text.rich(TextSpan(style: F.sans(14, c: t.muted), children: [
                    TextSpan(text: mode == AuthMode.signUp ? 'Already have an account? ' : 'New here? '),
                    TextSpan(
                      text: mode == AuthMode.signUp ? 'Sign in' : 'Create an account',
                      style: F.sans(14, w: FontWeight.w700, c: t.primary),
                    ),
                  ])),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final Tk t;
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboard;
  final TextCapitalization caps;
  final Iterable<String>? autofill;
  final Widget? suffix;
  final String? Function(String?) validator;
  final ValueChanged<String>? onSubmit;
  const _Field({
    super.key,
    required this.t, required this.controller, required this.label, required this.icon, required this.validator,
    this.obscure = false, this.keyboard, this.caps = TextCapitalization.none, this.autofill, this.suffix, this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      textCapitalization: caps,
      autofillHints: autofill,
      autocorrect: false,
      enableSuggestions: !obscure,
      validator: validator,
      onFieldSubmitted: onSubmit,
      textInputAction: onSubmit != null ? TextInputAction.done : TextInputAction.next,
      style: F.sans(15, c: t.ink),
      cursorColor: t.primary,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: F.sans(14, c: t.muted),
        prefixIcon: Icon(icon, color: t.muted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: t.card,
        border: b(t.line),
        enabledBorder: b(t.line),
        focusedBorder: b(t.primary, 1.5),
        errorBorder: b(t.bad),
        focusedErrorBorder: b(t.bad, 1.5),
        errorStyle: F.sans(12, c: t.bad),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Tk t;
  final String text;
  final bool bad;
  const _Banner({required this.t, required this.text, required this.bad});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: withA(bad ? t.bad : t.ok, 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: withA(bad ? t.bad : t.ok, 0.3)),
        ),
        child: Text(text, style: F.sans(13, c: bad ? t.bad : t.ink, h: 1.4)),
      );
}
