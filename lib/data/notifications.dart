import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// One notification system for every event in the game.
///
/// A notice shows on the phone even when the app is closed (Firebase Cloud
/// Messaging), it shows inside the app while it is open (a local
/// notification), and tapping it opens the screen that belongs to the event.
/// Nothing here is per-case: every event is a [GameNotice] with a stable [key],
/// a route and the two languages.
class GameNotice {
  final String key;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final String route;

  const GameNotice({
    required this.key,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    required this.route,
  });
}

/// The events the game raises. Routes are the screen names app.dart knows.
class GameNotices {
  static GameNotice sold(String nameAr, String nameEn) => GameNotice(
        key: 'sold:$nameAr',
        titleAr: 'لاعب اتباع',
        titleEn: 'Player sold',
        bodyAr: '$nameAr اتباع من قايمتك. دوس تشوف الانتقالات.',
        bodyEn: '$nameEn left your squad. Tap to open transfers.',
        route: 'transfers',
      );

  static GameNotice missingPlayers(int count) => GameNotice(
        key: 'missing:$count',
        titleAr: 'لاعب ناقص في التشكيلة',
        titleEn: 'A player is missing',
        bodyAr: 'ناقص $count في التشكيلة. كمّل الـ11 قبل الماتش.',
        bodyEn: 'You are $count short. Complete the eleven before kick off.',
        route: 'formation',
      );

  static GameNotice emptyTraining([String day = '']) => GameNotice(
        key: 'training:empty:$day',
        titleAr: 'جلسات التدريب فاضية',
        titleEn: 'Training sessions are empty',
        bodyAr: 'جلسات التدريب فاضية، حط لاعيبة في الجلسة.',
        bodyEn: 'Training sessions are empty. Put players in the session.',
        route: 'training',
      );

  static GameNotice kickoff(String opponentAr, String opponentEn) => GameNotice(
        key: 'kickoff:$opponentAr',
        titleAr: 'وقت المباراة',
        titleEn: 'Kick off',
        bodyAr: 'الماتش مع $opponentAr بدأ. دوس تدخل.',
        bodyEn: 'Your match with $opponentEn has started. Tap to play.',
        route: 'match',
      );

  static GameNotice legend(String nameAr, String nameEn, int rating) =>
      GameNotice(
        key: 'legend:$nameAr',
        titleAr: 'أسطورة في السوق',
        titleEn: 'A legend is on the market',
        bodyAr: '$nameAr ($rating) نزل في قائمة الانتقالات.',
        bodyEn: '$nameEn ($rating) is on the transfer list.',
        route: 'market',
      );

  static GameNotice newManager(String name, String clubAr, String clubEn) =>
      GameNotice(
        key: 'newmanager:$name:$clubAr',
        titleAr: 'مدير جديد دخل اللعبة',
        titleEn: 'A new manager joined',
        bodyAr: '$name سجّل واختار $clubAr.',
        bodyEn: '$name signed up and picked $clubEn.',
        route: 'league',
      );

  static GameNotice scoutedBy(String round) => GameNotice(
        key: 'scouted:$round',
        titleAr: 'حد بعت محلل عليك',
        titleEn: 'An analyst was sent at you',
        bodyAr: 'فيه محلل أداء اتبعت على فريقك في الجولة $round. لو مستعجل، فعّل الحماية من شاشة محلل الأداء.',
        bodyEn: 'An analyst was sent at your squad for round $round. Turn on protection from the analyst screen.',
        route: 'scouting',
      );

  static GameNotice stadium(String level) => GameNotice(
        key: 'stadium:$level',
        titleAr: 'المدرج اتطوّر',
        titleEn: 'Stand built',
        bodyAr: 'المدرج وصل لمستوى $level. السعة زادت.',
        bodyEn: 'The stand reached level $level. Capacity is up.',
        route: 'stadium',
      );
}

/// FCM messages that arrive while the app is closed land here first.
@pragma('vm:entry-point')
Future<void> onBackgroundMessage(RemoteMessage message) async {
  // The system tray already shows the notification; nothing else is needed.
}

class Notifications {
  Notifications._();
  static final Notifications I = Notifications._();

  static const String channelId = 'egypt_league_events';
  static const String channelName = 'أحداث اللعبة';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// The screen a tapped notification asked for. AppShell listens to this.
  final ValueNotifier<String?> openRoute = ValueNotifier<String?>(null);

  final Set<String> _sent = {};
  bool _ready = false;

  bool get ready => _ready;

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    try {
      await _local.initialize(
        const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (response) {
          final route = response.payload;
          if (route != null && route.isNotEmpty) openRoute.value = route;
        },
      );
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            channelId,
            channelName,
            description: 'كل أحداث اللعبة: ماتشات، انتقالات، تدريب، استاد',
            importance: Importance.high,
          ));
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {
      // A device without the plugin still plays the game.
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      FirebaseMessaging.onBackgroundMessage(onBackgroundMessage);
      FirebaseMessaging.onMessage.listen((m) {
        final data = m.data;
        show(GameNotice(
          key: 'push:${m.messageId ?? data['key'] ?? DateTime.now().microsecondsSinceEpoch}',
          titleAr: m.notification?.title ?? (data['title'] ?? ''),
          titleEn: m.notification?.title ?? (data['title'] ?? ''),
          bodyAr: m.notification?.body ?? (data['body'] ?? ''),
          bodyEn: m.notification?.body ?? (data['body'] ?? ''),
          route: data['route'] ?? 'home',
        ));
      });
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        final route = m.data['route'];
        if (route != null && route.isNotEmpty) openRoute.value = route;
      });
      final initial = await messaging.getInitialMessage();
      final route = initial?.data['route'];
      if (route != null && route.isNotEmpty) openRoute.value = route;
    } catch (_) {
      // Firebase is optional on a device without Play services.
    }
    _ready = true;
  }

  /// Shows one notice. The same [GameNotice.key] is never shown twice.
  Future<void> push(GameNotice notice) async {
    if (!_sent.add(notice.key)) return;
    await show(notice);
  }

  Future<void> show(GameNotice notice) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'كل أحداث اللعبة',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    try {
      await _local.show(
        notice.key.hashCode & 0x7fffffff,
        notice.titleAr,
        notice.bodyAr,
        details,
        payload: notice.route,
      );
    } catch (_) {
      // No notification surface (tests, desktop): the event still happened.
    }
  }

  /// Clears the one-time keys, used when a new season starts.
  void reset() => _sent.clear();

  @visibleForTesting
  Set<String> get sent => _sent;
}
