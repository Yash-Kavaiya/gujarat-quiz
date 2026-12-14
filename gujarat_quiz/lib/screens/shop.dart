import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../services/purchases.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'shell.dart';

/// Coin store. Purchases are simulated (see README → "Payments").
class CoinShopScreen extends StatelessWidget {
  const CoinShopScreen({super.key});

  /// Real store purchase when the product is set up in Play / App Store; otherwise a demo
  /// purchase (offline mode only — the server never credits unverified purchases).
  Future<void> _buy(BuildContext context, String productId, String what, String price) async {
    final store = PurchaseService.I;
    if (store.canBuy(productId)) {
      if (!await store.buy(productId) && context.mounted) context.toast('Couldn\'t start the purchase');
      return;
    }
    final app = context.read<AppState>();
    if (app.server) {
      context.toast('Purchases are available in the Android / iOS app.');
      return;
    }
    final ok = await confirmDialog(context,
        title: 'Buy $what?', body: '$price · Demo purchase: store billing isn\'t set up in this build, so no money is charged.', ok: 'Get it');
    if (ok && context.mounted) {
      app.grantProduct(productId);
      context.toast('$what added');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    return GqPage(back: true, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Headline(eyebrow: 'Coin store', line1: 'Top up &', accent: 'play more.', size: 32),
      ),
      // Hero
      Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        height: 130,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(colors: [t.primary, t.primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Stack(children: [
          const Positioned(right: -30, top: -10, child: Floating(period: Duration(seconds: 3), child: Coin(size: 130, glow: true))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('LIMITED · TODAY', style: F.sans(10, w: FontWeight.w700, c: withA(Colors.white, 0.85), ls: 2)),
              const SizedBox(height: 8),
              Text('+50% bonus', style: F.serif(36, w: FontWeight.w600, c: Colors.white, ls: -1.2, h: 1)),
              const SizedBox(height: 6),
              Text('on every coin pack today', style: F.sans(13, c: withA(Colors.white, 0.9))),
            ]),
          ),
        ]),
      ),
      const SectionTitle('Coin packs'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          for (final p in coinPacks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Tap(
                onTap: () => _buy(context, Products.coins[p.coins]!, '${inr(p.coins)} coins', PurchaseService.I.priceOf(Products.coins[p.coins]!) ?? '₹${p.inr}'),
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: cardDeco(t, r: 16, border: p.badge == 'Best value' ? t.primary : t.line, bw: 1.5),
                    child: Row(children: [
                      const Coin(size: 42),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text(inr(p.coins), style: F.serif(22, w: FontWeight.w700, c: t.ink, ls: -0.5)),
                            if (p.bonus != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: withA(t.ok, 0.1), borderRadius: BorderRadius.circular(4)),
                                child: Text(p.bonus!, style: F.sans(10, w: FontWeight.w700, c: t.ok)),
                              ),
                            ],
                          ]),
                          const SizedBox(height: 2),
                          Text('coins · ≈ ${p.usd} USD', style: F.sans(11, c: t.muted)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(999)),
                        child: Text('₹${p.inr}', style: F.mono(13, c: t.paper)),
                      ),
                    ]),
                  ),
                  if (p.badge != null)
                    Positioned(
                      top: -8, right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: p.badge == 'Best value' ? t.primary : t.ink, borderRadius: BorderRadius.circular(4)),
                        child: Text(p.badge!.toUpperCase(), style: F.sans(9, w: FontWeight.w700, c: p.badge == 'Best value' ? Colors.white : t.paper, ls: 1.5)),
                      ),
                    ),
                ]),
              ),
            ),
        ]),
      ),
      const SectionTitle('Subscriptions'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          _Pass(
            title: 'Aspirant Pro', sub: 'Ad-free · unlimited mocks · all 25 categories', price: '₹199 / mo', tag: 'Try free for 7d',
            dark: false, active: app.pro,
            onTap: () => _buy(context, Products.proMonthly, 'Aspirant Pro', PurchaseService.I.priceOf(Products.proMonthly) ?? '₹199 / mo'),
          ),
          const SizedBox(height: 8),
          _Pass(
            title: 'Pro Lifetime', sub: 'One payment. Forever access.', price: '₹2,499', tag: '−40% launch offer',
            dark: true, active: app.pro,
            onTap: () => _buy(context, Products.proLifetime, 'Pro Lifetime', PurchaseService.I.priceOf(Products.proLifetime) ?? '₹2,499'),
          ),
        ]),
      ),
      const SectionTitle('Power-ups'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, b) in const [('💡', '5 Hints', '50/50 eliminate', 49, 5), ('💡', '15 Hints', 'Save ₹26', 119, 15), ('❄', 'Streak Freeze', 'Protect 1 day of streak', 79, 0)].indexed) ...[
            Expanded(
              child: Tap(
                onTap: () {
                  final id = b.$5 == 5 ? Products.hints5 : b.$5 == 15 ? Products.hints15 : Products.freeze;
                  _buy(context, id, b.$2, PurchaseService.I.priceOf(id) ?? '₹${b.$4}');
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: cardDeco(t, r: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(10)),
                      alignment: Alignment.center,
                      child: Text(b.$1, style: TextStyle(fontSize: 18, color: t.primaryDeep)),
                    ),
                    const SizedBox(height: 10),
                    Text(b.$2, style: F.sans(13, w: FontWeight.w700, c: t.ink)),
                    const SizedBox(height: 2),
                    SizedBox(height: 26, child: Text(b.$3, style: F.sans(10, c: t.muted, h: 1.3))),
                    const SizedBox(height: 8),
                    Text('₹${b.$4}', style: F.mono(13, c: t.primaryDeep)),
                  ]),
                ),
              ),
            ),
            if (i < 2) const SizedBox(width: 8),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(children: [
          Center(child: Tap(onTap: () => goTab(context, 3), child: Text('You own ${app.hints} hints · ${app.freezes} freezes', style: F.sans(12, c: t.muted)))),
          if (PurchaseService.I.available) ...[
            const SizedBox(height: 10),
            Center(child: Tap(onTap: PurchaseService.I.restore, child: Text('Restore purchases', style: F.sans(13, w: FontWeight.w600, c: t.primary)))),
          ],
        ]),
      ),
    ]);
  }
}

class _Pass extends StatelessWidget {
  final String title, sub, price, tag;
  final bool dark, active;
  final VoidCallback onTap;
  const _Pass({required this.title, required this.sub, required this.price, required this.tag, required this.dark, required this.active, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final fg = dark ? t.paper : t.ink;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(t, r: 16, bg: dark ? t.ink : t.card, border: dark ? Colors.transparent : t.line),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(title, style: F.serif(20, w: FontWeight.w600, c: fg, ls: -0.3))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: dark ? t.primary : t.soft, borderRadius: BorderRadius.circular(4)),
            child: Text(tag.toUpperCase(), style: F.sans(9, w: FontWeight.w700, c: dark ? Colors.white : t.primaryDeep, ls: 1.5)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(sub, style: F.sans(12, c: withA(fg, 0.7), h: 1.4)),
        const SizedBox(height: 14),
        Row(children: [
          Text(price, style: F.mono(18, c: fg)),
          const Spacer(),
          Tap(
            onTap: active ? null : onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: active ? t.ok : dark ? t.primary : t.ink, borderRadius: BorderRadius.circular(999)),
              child: Text(active ? 'Active ✓' : 'Subscribe →', style: F.sans(13, w: FontWeight.w700, c: dark || active ? Colors.white : t.paper)),
            ),
          ),
        ]),
      ]),
    );
  }
}
