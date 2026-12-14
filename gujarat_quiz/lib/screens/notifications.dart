import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'profile.dart' show timeAgo;

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const glyph = {'exam': '▤', 'coin': '◎', 'duel': '⚔', 'rank': '↑', 'streak': '✦', 'note': '¶'};
  static const route = {'exam': '/exams', 'coin': '/shop', 'duel': '/duel', 'streak': '/streak', 'note': '/notes', 'rank': '/analytics'};

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final items = app.notifs;
    return GqPage(back: true, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${app.unreadCount} UNREAD', style: F.eyebrow(t)),
              const SizedBox(height: 4),
              Text('Inbox', style: F.serif(30, c: t.ink, ls: -0.7, h: 1.05)),
            ]),
          ),
          if (app.unreadCount > 0) Tap(onTap: app.markAllRead, child: Text('Mark all read', style: F.sans(13, w: FontWeight.w600, c: t.primary))),
        ]),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        clipBehavior: Clip.antiAlias,
        decoration: cardDeco(t),
        child: items.isEmpty
            ? Padding(padding: const EdgeInsets.all(24), child: Text('Nothing here yet.', style: F.sans(14, c: t.muted)))
            : Column(children: [
                for (var i = 0; i < items.length; i++)
                  Tap(
                    onTap: () {
                      app.markRead(i);
                      final r = route[items[i].kind];
                      if (r != null) Navigator.of(context).pushNamed(r);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: items[i].unread ? t.soft : Colors.transparent,
                        border: i < items.length - 1 ? Border(bottom: BorderSide(color: t.line)) : null,
                      ),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: items[i].kind == 'coin' ? t.gold : items[i].kind == 'streak' ? withA(t.bad, 0.13) : t.card,
                            borderRadius: BorderRadius.circular(10), border: Border.all(color: t.line),
                          ),
                          alignment: Alignment.center,
                          child: Text(glyph[items[i].kind] ?? '•',
                              style: F.serif(15, w: FontWeight.w700, c: items[i].kind == 'streak' ? t.bad : t.primaryDeep)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(items[i].title, style: F.sans(14, w: items[i].unread ? FontWeight.w700 : FontWeight.w500, c: t.ink)),
                            const SizedBox(height: 2),
                            Text(items[i].sub, style: F.sans(12, c: t.muted)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Text(timeAgo(items[i].at).replaceAll(' ago', ''), style: F.sans(11, c: t.muted)),
                      ]),
                    ),
                  ),
              ]),
      ),
    ]);
  }
}
