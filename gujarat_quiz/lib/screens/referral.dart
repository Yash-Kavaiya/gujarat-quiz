import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'home.dart' show DashedBorder;

void showReferral(BuildContext context) => showGqSheet(context, (_) => const ReferralSheet());

String referralMessage(String code) =>
    'Preparing for GPSC / GSSSB? Join me on Gujarat Quiz — use my code $code and we both get ${Econ.referralBonus} coins!';

class ReferralSheet extends StatefulWidget {
  const ReferralSheet({super.key});
  @override
  State<ReferralSheet> createState() => _ReferralSheetState();
}

class _ReferralSheetState extends State<ReferralSheet> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final code = app.referralCode;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(TextSpan(style: F.serif(28, c: t.ink, ls: -0.5), children: [
          const TextSpan(text: 'Bring a friend.\n'),
          TextSpan(text: 'Both win ${Econ.referralBonus}.', style: F.serif(28, c: t.primary, ls: -0.5, italic: true)),
        ])),
        const SizedBox(height: 8),
        Text('They sign up and complete one quiz. ${Econ.referralBonus} coins land in both your accounts — instantly.',
            style: F.sans(13, c: t.muted, h: 1.5)),
        const SizedBox(height: 20),
        Tap(
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: code));
            setState(() => copied = true);
            Future.delayed(const Duration(milliseconds: 1500), () => mounted ? setState(() => copied = false) : null);
          },
          child: CustomPaint(
            painter: DashedBorder(t.primary, 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('YOUR CODE', style: F.eyebrow(t, size: 10)),
                    const SizedBox(height: 4),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(code, style: F.mono(26, c: t.primaryDeep, ls: 2))),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: t.primary, borderRadius: BorderRadius.circular(10)),
                  child: Text(copied ? 'Copied ✓' : 'Copy', style: F.sans(13, w: FontWeight.w700, c: Colors.white)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: SecondaryBtn('Share via WhatsApp', bg: const Color(0xFF25D366), fg: Colors.white, border: Colors.transparent,
                onTap: () => SharePlus.instance.share(ShareParams(text: referralMessage(code)))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SecondaryBtn('More options',
                onTap: () => SharePlus.instance.share(ShareParams(text: referralMessage(code), subject: 'Join me on Gujarat Quiz'))),
          ),
        ]),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Text('${app.referralsThisMonth.toString().padLeft(2, '0')} / ${Econ.referralMonthlyCap}',
                style: F.serif(34, w: FontWeight.w600, c: t.primary, ls: -1)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Referrals this month', style: F.sans(13, w: FontWeight.w600, c: t.ink)),
                const SizedBox(height: 2),
                Text('Max ${Econ.referralMonthlyCap} to prevent abuse. Resets on 1st.', style: F.sans(11, c: t.muted)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
