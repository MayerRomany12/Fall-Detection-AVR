import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_bootstrap.dart';

// Top-level background handler required by Firebase Messaging when the app is
// terminated or in the background.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FirebaseBootstrap.initialize();
}

// Manages FCM topic subscriptions and high-priority Android heads-up fall alerts.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String fallChannelId = 'fall_alerts_channel';
  static const String fallChannelName = 'Fall Detection Alerts';
  static const String fallChannelDescription =
      'Emergency fall alerts from your wearable device';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final Set<String> _subscribedTopics = <String>{};
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || !FirebaseBootstrap.isInitialized) {
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      const InitializationSettings initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _localNotifications.initialize(settings: initSettings);

      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        fallChannelId,
        fallChannelName,
        description: fallChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidPlugin?.createNotificationChannel(channel);
      await androidPlugin?.requestNotificationsPermission();

      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      _initialized = true;

      unawaited(subscribeToDevice('device_001'));
    } catch (error) {
      debugPrint('NotificationService init skipped: $error');
    }
  }

  Future<void> subscribeToDevice(String? deviceId) async {
    if (!FirebaseBootstrap.isInitialized) {
      return;
    }
    final String clean = deviceId?.trim() ?? '';
    if (clean.isEmpty) {
      return;
    }
    final String topic = 'fall_alerts_$clean';
    if (_subscribedTopics.contains(topic)) {
      return;
    }
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      _subscribedTopics.add(topic);
    } catch (error) {
      debugPrint('Failed to subscribe to $topic: $error');
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final RemoteNotification? notification = message.notification;
    final String title = notification?.title ?? 'Fall Detected!';
    final String body = notification?.body ??
        'Emergency fall alert detected on your wearable device.';

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      fallChannelId,
      fallChannelName,
      channelDescription: fallChannelDescription,
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
