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
  static Future<void>? _listenersFuture;
  static Future<NotificationSettings>? _permissionFuture;
  static String? _initializingUid;
  static Future<void>? _initializationFuture;
  static final _localNotifications = FlutterLocalNotificationsPlugin();

  /// Chiamare dopo il login e aver identificato il ruolo dell'utente.
  /// Le richieste simultanee dello stesso account condividono l'inizializzazione.
  static Future<void> init() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Future<void>.value();
    if (_initializingUid == uid && _initializationFuture != null) {
      return _initializationFuture!;
    }

    _initializingUid = uid;
    final future = _initializeForUser(uid);
    _initializationFuture = future;
    return future;
  }

  static Future<void> _initializeForUser(String uid) async {
    try {
      final messaging = FirebaseMessaging.instance;
      _permissionFuture ??= messaging.requestPermission(
            alert: true,
            badge: true,
            sound: true,
          ).catchError((Object error) {
            _permissionFuture = null;
            throw error;
          });
      final settings = await _permissionFuture!;
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('Push: permesso notifiche negato');
        return;
      }

      await _attachListeners(messaging);

      // Su iOS il token APNs può non essere pronto subito.
      if (Platform.isIOS) {
        for (var i = 0; i < 10; i++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      final token = await messaging.getToken();
      if (token != null) await _saveToken(token, expectedUid: uid);
    } catch (e, stack) {
      debugPrint('Push initialization failed: $e\n$stack');
      if (_initializingUid == uid) {
        _initializingUid = null;
        _initializationFuture = null;
      }
    }
  }

  static Future<void> _attachListeners(FirebaseMessaging messaging) async {
    final existing = _listenersFuture;
    if (existing != null) {
      await existing;
      return;
    }

    final setup = _configureListeners(messaging);
    _listenersFuture = setup;
    try {
      await setup;
    } catch (_) {
      if (identical(_listenersFuture, setup)) _listenersFuture = null;
      rethrow;
    }
  }

  static Future<void> _configureListeners(FirebaseMessaging messaging) async {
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

  static Future<void> _saveToken(String token, {String? expectedUid}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || (expectedUid != null && expectedUid != uid)) return;
    final db = FirebaseFirestore.instance;
    final update = {'fcm_tokens': FieldValue.arrayUnion([token])};
    await db
        .collection('private_users')
        .doc(uid)
        .set(update, SetOptions(merge: true));
    debugPrint('Push: token salvato per $uid');
  }
}
