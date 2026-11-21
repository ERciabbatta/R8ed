import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:r8ed/firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class PushService {
  static bool _listenersAttached = false;
  static final _localNotifications = FlutterLocalNotificationsPlugin();

  /// Da chiamare dopo il login (utente e ruolo noti). Può essere richiamato
  /// a ogni login/cambio account: salva sempre il token per l'utente corrente.
  static Future<void> init() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Push: permesso notifiche negato');
        return;
      }

      if (!_listenersAttached) {
        _listenersAttached = true;
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
        await _initLocalNotifications();
        messaging.onTokenRefresh.listen((token) async {
          try {
            await _saveToken(token);
          } catch (e) {
            debugPrint('Push: errore salvataggio token (refresh): $e');
          }
        });
        FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      }

      // Su iOS il token APNs può non essere pronto subito.
      if (Platform.isIOS) {
        for (var i = 0; i < 10; i++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      final token = await messaging.getToken();
      debugPrint('FCM token: $token');
      if (token != null) await _saveToken(token);
    } catch (e, stack) {
      debugPrint('Push initialization failed: $e\n$stack');
    }
  }

  static Future<void> _initLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _localNotifications.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
        const AndroidNotificationChannel(
          'default',
          'Notifiche',
          description: 'Notifiche push di R8ed',
          importance: Importance.high,
        ),
      );
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (!Platform.isAndroid || message.notification == null) return;
    await _localNotifications.show(
      id: message.hashCode,
      title: message.notification!.title,
      body: message.notification!.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'default',
          'Notifiche',
          channelDescription: 'Notifiche push di R8ed',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  static Future<void> _saveToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final db = FirebaseFirestore.instance;
    final user = await db.collection('users').doc(uid).get();
    final role = user.data()?['role'] as String?;
    final collection = role == 'employer' ? 'employers' : 'workers';
    final update = {'fcm_tokens': FieldValue.arrayUnion([token])};
    await Future.wait([
      db.collection('users').doc(uid).set(update, SetOptions(merge: true)),
      db.collection(collection).doc(uid).set(update, SetOptions(merge: true)),
    ]);
    debugPrint('Push: token salvato per $uid ($collection)');
  }
}