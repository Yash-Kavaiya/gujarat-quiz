import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../state/app_state.dart';
import 'backend.dart';

/// Push notifications (Firebase Cloud Messaging) + admin announcements in the Inbox.
///
/// - Registers the device token on `users/{uid}.fcmTokens` (used by the daily streak reminder).
/// - Subscribes to the `all` topic (admin announcements).
/// - Pushes received while the app is open are added to the Inbox.
/// Web push needs a VAPID key and service worker, so on the web only the Inbox sync runs.
class Notifications {
  static Future<void> init(AppState app) async {
    if (!Backend.I.ready) return;
    await syncAnnouncements(app);
    if (kIsWeb) return;
    try {
      final fm = FirebaseMessaging.instance;
      final settings = await fm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      // getToken/onTokenRefresh are deprecated in favour of register()/onRegistered (installation
      // IDs), but the Admin SDK multicast used by the reminder function still sends to tokens.
      // ignore: deprecated_member_use
      final token = await fm.getToken();
      if (token != null) await Backend.I.saveFcmToken(token);
      // ignore: deprecated_member_use
      fm.onTokenRefresh.listen(Backend.I.saveFcmToken);
      await fm.subscribeToTopic('all');
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        app.pushNotice(m.data['kind'] as String? ?? 'exam', n.title ?? 'Gujarat Quiz', n.body ?? '', id: m.data['id'] as String?);
      });
    } catch (e) {
      debugPrint('FCM init: $e');
    }
  }

  static Future<void> syncAnnouncements(AppState app) async {
    final list = await Backend.I.announcements();
    for (final (id, m) in list.reversed) {
      app.pushNotice('${m['kind'] ?? 'exam'}', '${m['title'] ?? ''}', '${m['body'] ?? ''}', id: id);
    }
  }
}
