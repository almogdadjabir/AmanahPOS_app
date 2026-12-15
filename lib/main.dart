import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:amana_pos/app.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/device_registrar.dart';
import 'package:amana_pos/features/notification/presentation/open_notification_link.dart';
import 'package:amana_pos/common/services/notifications/fcm_token_service.dart';
import 'package:amana_pos/common/services/notifications/notification_service.dart';
import 'package:amana_pos/core/sync/background/background_entry.dart';
import 'package:amana_pos/core/sync/sync_flags.dart';
import 'package:amana_pos/firebase_options.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/startup_step.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:amana_pos/features/settings/domain/loose_sales_setting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

// kIsWeb is checked first to avoid dart:io Platform calls on web.
bool get _isFirebaseSupported => kIsWeb || Platform.isAndroid || Platform.isIOS;

bool get _isMessagingSupported =>
    kIsWeb || Platform.isAndroid || Platform.isIOS;

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    log('[FCM][background] messageId=${message.messageId}');
    log('[FCM][background] notification=${message.notification?.title}');
    log('[FCM][background] data=${message.data}');
  }

  // Do not show local notification here if your FCM contains "notification".
  // Android/iOS will show it automatically in background/terminated mode.
  //
  // Only show local notification here if your backend sends data-only messages.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  CacheStorage.preloadPrefs(prefs);
  await LooseSalesSetting.load();

  DependenciesProvider.build();

  // Nothing optional may keep the app on the splash: see [startupStep].
  if (_isFirebaseSupported) {
    await startupStep('firebase', () async {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (_isMessagingSupported) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }
    });
  }

  await DependenciesProvider.ensureDeviceId();

  runApp(const App());

  // flutter_local_notifications handles foreground display on non-web
  // platforms. After the first frame: the app does not need it to open.
  if (!kIsWeb) {
    // Alerts shown while the app is open are tapped through the same path.
    NotificationService.instance.onTap = (data, title, body) =>
        openPushNotification(data, title: title, body: body);
    unawaited(
      startupStep(
        'local notifications',
        () => NotificationService.instance.init(),
      ),
    );
  }

  // Offline-first sync core (ON by default; kill switch:
  // --dart-define=SYNC_ENGINE=false keeps local saves but stops syncing).
  // Triggers start once AuthBloc reports a signed-in session with a business.
  unawaited(DependenciesProvider.startSyncIfEnabled());
  unawaited(DependenciesProvider.refreshErrorCatalog());
  if (kSyncEngineEnabled) {
    // OS background worker (periodic + one-off after backgrounded writes).
    unawaited(BackgroundSync.initialize());
  }

  if (_isMessagingSupported) {
    unawaited(_initializeFirebaseMessaging());
  }
}

Future<void> _initializeFirebaseMessaging() async {
  try {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
      onError: (Object error, StackTrace stackTrace) {
        if (kDebugMode) {
          log('[FCM][foreground] listener error: $error');
        }
      },
    );

    FirebaseMessaging.onMessageOpenedApp.listen(
      _handleNotificationTap,
      onError: (Object error, StackTrace stackTrace) {
        if (kDebugMode) {
          log('[FCM][tap] listener error: $error');
        }
      },
    );

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage, navigate: false);
    }

    // Last, because getting a token can take several tries.
    // Resolve the registrar first: it wires the token-change callback.
    final registrar = DependenciesProvider.provide<DeviceRegistrar>();
    final fcmService = DependenciesProvider.provide<FcmTokenService>();
    await fcmService.initialize();
    // Sent on every start, even unchanged: the server may have dropped it.
    unawaited(registrar.registerIfSignedIn(force: true));
  } catch (e, s) {
    if (kDebugMode) {
      log('[FCM] initialization failed: $e');
      log('$s');
    }
  }
}

Future<void> _handleForegroundMessage(RemoteMessage message) async {
  if (kDebugMode) {
    log('[FCM][foreground] messageId=${message.messageId}');
    log('[FCM][foreground] title=${message.notification?.title}');
    log('[FCM][foreground] body=${message.notification?.body}');
    log('[FCM][foreground] data=${message.data}');
  }

  // A push means a new unread notification: refresh the bell badge now.
  try {
    final ctx = Constants.navigatorKey.currentContext;
    if (ctx != null) {
      ctx.read<NotificationBloc>().add(const OnLoadUnreadCount());
    }
  } catch (_) {}

  final title = _resolveNotificationTitle(message);
  final body = _resolveNotificationBody(message);

  if (title == null || body == null) {
    if (kDebugMode) {
      log('[FCM][foreground] skipped because title/body is missing');
    }
    return;
  }

  await NotificationService.instance.show(
    title: title,
    body: body,
    payload: message.data,
  );
}

Future<void> _handleNotificationTap(
  RemoteMessage message, {
  bool navigate = true,
}) async {
  if (kDebugMode) {
    log('[FCM][tap] messageId=${message.messageId}');
    log('[FCM][tap] data=${message.data}');
  }

  // Cold start (getInitialMessage) lands on the normal start flow: splash,
  // login and lock decide first. Only a warm tap by a signed-in user links.
  if (!navigate) return;
  await openPushNotification(
    Map<String, dynamic>.from(message.data),
    title: _resolveNotificationTitle(message),
    body: _resolveNotificationBody(message),
  );
}

String? _resolveNotificationTitle(RemoteMessage message) {
  final notificationTitle = message.notification?.title;
  if (notificationTitle != null && notificationTitle.trim().isNotEmpty) {
    return notificationTitle.trim();
  }

  final dataTitle = message.data['title']?.toString();
  if (dataTitle != null && dataTitle.trim().isNotEmpty) {
    return dataTitle.trim();
  }

  return null;
}

String? _resolveNotificationBody(RemoteMessage message) {
  final notificationBody = message.notification?.body;
  if (notificationBody != null && notificationBody.trim().isNotEmpty) {
    return notificationBody.trim();
  }

  final dataBody = message.data['body']?.toString();
  if (dataBody != null && dataBody.trim().isNotEmpty) {
    return dataBody.trim();
  }

  return null;
}
