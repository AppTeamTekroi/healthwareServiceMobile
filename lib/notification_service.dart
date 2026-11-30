import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/notification_refresh.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// Normal, everyday notifications (soft ding).
const String kNormalChannelId = 'high_importance_channel';
const String kNormalChannelName = 'High Importance Notifications';

/// New-call alerts use the same normal notification sound as other pushes.
const String kRideChannelId = 'ride_alert_channel';
const String kRideChannelName = 'New Call Alerts';

/// A push is treated as a loud "ride" alert when data.alert_type == 'ride'.
const String _rideAlertType = 'ride';

/// Fixed id so a new call alert replaces the previous one.
const int _rideNotificationId = 88888;

bool _isRideAlert(RemoteMessage message) {
  final type = (message.data['alert_type'] ?? message.data['channel'] ?? '')
      .toString()
      .toLowerCase();
  return type == _rideAlertType || type == kRideChannelId;
}

String _titleOf(RemoteMessage m) =>
    m.notification?.title ?? m.data['title']?.toString() ?? 'New notification';

String _bodyOf(RemoteMessage m) =>
    m.notification?.body ?? m.data['body']?.toString() ?? '';

const AndroidNotificationChannel _rideChannel = AndroidNotificationChannel(
  kRideChannelId,
  kRideChannelName,
  description: 'Normal notification when a new service call is assigned.',
  importance: Importance.high,
  playSound: true,
);

const AndroidNotificationChannel _normalChannel = AndroidNotificationChannel(
  kNormalChannelId,
  kNormalChannelName,
  importance: Importance.high,
);

/// One normal notification sound. It does not repeat until the alert is opened.
NotificationDetails _rideDetails() => _normalDetails();

NotificationDetails _normalDetails() => const NotificationDetails(
      android: AndroidNotificationDetails(
        kNormalChannelId,
        kNormalChannelName,
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

Future<void> _persist(RemoteMessage message) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    const key = 'local_notifications';
    final currentList = prefs.getStringList(key) ?? <String>[];
    final newNotification = <String, dynamic>{
      'title': _titleOf(message),
      'body': _bodyOf(message),
      'alert_type': _isRideAlert(message) ? 'ride' : 'normal',
      'timestamp': DateTime.now().toIso8601String(),
    };
    currentList.insert(0, jsonEncode(newNotification));
    await prefs.setStringList(key, currentList);
  } catch (_) {
    // Persisting history should never break the alert itself.
  }
}

Future<void> _showFor(RemoteMessage message) async {
  if (_isRideAlert(message)) {
    await flutterLocalNotificationsPlugin.show(
      id: _rideNotificationId,
      title: _titleOf(message),
      body: _bodyOf(message),
      notificationDetails: _rideDetails(),
      payload: 'ride',
    );
  } else {
    await flutterLocalNotificationsPlugin.show(
      id: message.hashCode,
      title: _titleOf(message),
      body: _bodyOf(message),
      notificationDetails: _normalDetails(),
    );
  }
  await _persist(message);
}

/// Clears a call alert that is still in the tray.
Future<void> stopRideAlert() =>
    flutterLocalNotificationsPlugin.cancel(id: _rideNotificationId);

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  // Only ride alerts are sent data-only; normal notifications carry a
  // `notification` block and are drawn by the OS, so don't redraw them here.
  if (message.notification != null && !_isRideAlert(message)) {
    return;
  }

  await flutterLocalNotificationsPlugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ),
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_rideChannel);

  await _showFor(message);
}

Future<void> initFCM() async {
  await flutterLocalNotificationsPlugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    ),
    onDidReceiveNotificationResponse: (response) {
      // Tapping the alert dismisses it.
      flutterLocalNotificationsPlugin.cancel(id: _rideNotificationId);
    },
  );

  final android = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(_normalChannel);
  await android?.createNotificationChannel(_rideChannel);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Foreground push: show the alert AND refresh the on-screen lists.
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    await _showFor(message);
    await refreshOnNotification(message);
  });

  // User tapped a push that brought the app back from the background.
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
    await stopRideAlert();
    await refreshOnNotification(message);
  });

  // App launched cold from a push — refresh once the first frame is drawn.
  final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
  if (initialMessage != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(
        const Duration(seconds: 2),
        () => refreshOnNotification(initialMessage),
      );
    });
  }
}
