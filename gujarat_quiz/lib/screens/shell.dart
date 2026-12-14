import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'browse.dart';
import 'home.dart';
import 'leaderboard.dart';
import 'profile.dart';

final tabIndex = ValueNotifier<int>(0);
final navKey = GlobalKey<NavigatorState>();

/// Switch bottom tab from anywhere (pops pushed screens first).
void goTab(BuildContext context, int i) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  tabIndex.value = i;
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Scaffold(
      backgroundColor: t.paper,
      body: ValueListenableBuilder<int>(
        valueListenable: tabIndex,
        builder: (_, i, _) => Stack(children: [
          Positioned.fill(
            child: IndexedStack(index: i, children: const [HomeScreen(), BrowseScreen(), LeaderboardScreen(), ProfileScreen()]),
          ),
          Positioned(left: 12, right: 12, bottom: 12, child: SafeArea(top: false, child: GqTabBar(active: i))),
        ]),
      ),
    );
  }
}

class GqTabBar extends StatelessWidget {
  final int active;
  const GqTabBar({super.key, required this.active});
  static const tabs = [('Home', '◱'), ('Categories', '▦'), ('Compete', '⚑'), ('Profile', '◌')];

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: withA(t.card, 0.94),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: t.line),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 30, offset: Offset(0, 10))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(tabs.length, (i) {
              final on = i == active;
              return Expanded(
                child: Tap(
                  onTap: () => goTab(context, i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(tabs[i].$2, style: TextStyle(fontSize: 20, height: 1, color: on ? t.primary : t.muted)),
                    const SizedBox(height: 3),
                    Text(tabs[i].$1, style: F.sans(10, w: FontWeight.w600, c: on ? t.ink : t.muted)),
                  ]),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

