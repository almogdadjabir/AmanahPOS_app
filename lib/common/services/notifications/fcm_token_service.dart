import 'dart:async';
import 'dart:developer';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class FcmTokenService {
  final CacheStorage _cacheStorage;

  static const String _fcmTokenKey = 'fcm_token';
  static const String _fcmTokenTimestampKey = 'fcm_token_timestamp';
  static const String _fcmTokenSyncedKey = 'fcm_token_synced';

  /// Tries at startup. A caller that is waiting (sign in) gets one.
  static const int _maxRetries = 3;

  String? _cachedToken;
  bool _isInitialized = false;
  StreamSubscription<String>? _tokenRefreshSubscription;

  /// Called whenever the token is first obtained or rotated; wired to
  /// `DeviceRegistrar.registerIfSignedIn` (same device_id, new token).
  Future<void> Function()? onTokenChanged;

  FcmTokenService({
    required CacheStorage cacheStorage,
    Duration retryDelay = const Duration(seconds: 5),
    Future<String?> Function()? fetchToken,
    Stream<String> Function()? tokenRefreshes,
    Future<void> Function()? deleteFirebaseToken,
  }) : _cacheStorage = cacheStorage,
       _retryDelay = retryDelay,
       _fetchToken = fetchToken ?? _firebaseToken,
       _deleteFirebaseToken =
           deleteFirebaseToken ??
           (() => FirebaseMessaging.instance.deleteToken()),
       _tokenRefreshes =
           tokenRefreshes ?? (() => FirebaseMessaging.instance.onTokenRefresh);

  final Duration _retryDelay;
  final Future<String?> Function() _fetchToken;
  final Future<void> Function() _deleteFirebaseToken;
  Future<void>? _deleting;
  final Stream<String> Function() _tokenRefreshes;

  /// Null while Google has none to give (offline, or iOS without its Apple
  /// token yet).
  static Future<String?> _firebaseToken() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final apns = await FirebaseMessaging.instance.getAPNSToken().timeout(
        const Duration(seconds: 10),
      );
      if (apns == null) return null;
    }
    return FirebaseMessaging.instance.getToken().timeout(
      const Duration(seconds: 10),
    );
  }

  Future<void> initialize() async {
    if (_isInitialized) {
      if (kDebugMode) {
        log('FCM Token Service already initialized');
      }
      return;
    }

    try {
      final token = await _getTokenWithRetry();
      if (token != null) {
        // The caller registers the device once this returns.
        await _saveToken(token);
        _cachedToken = token;

        if (kDebugMode) {
          log('FCM Token initialized');
        }
      }

      _tokenRefreshSubscription = _tokenRefreshes().listen(
        _handleTokenRefresh,
        onError: (error) {
          if (kDebugMode) {
            log('FCM Token refresh error: $error');
          }
        },
      );

      _isInitialized = true;
    } catch (e) {
      if (kDebugMode) {
        log('Failed to initialize FCM token: $e');
      }
      // Don't throw - allow app to continue
    }
  }

  /// Get token with retry logic for network issues
  Future<String?> _getTokenWithRetry([int attempts = _maxRetries]) async {
    for (int attempt = 0; attempt < attempts; attempt++) {
      try {
        final token = await _fetchToken();
        if (token != null) return token;
      } catch (e) {
        if (kDebugMode) {
          log('FCM Token fetch attempt ${attempt + 1} failed: $e');
        }
      }
      if (attempt < attempts - 1) await Future.delayed(_retryDelay);
    }
    return null;
  }

  /// Handle token refresh event
  Future<void> _handleTokenRefresh(String newToken) async {
    if (kDebugMode) {
      log('FCM Token refreshed: ${newToken.substring(0, 20)}...');
    }

    await _saveToken(newToken);
    _cachedToken = newToken;
    await _notifyChanged();
  }

  /// Save token to cache with timestamp and validation
  Future<void> _saveToken(String token) async {
    if (token.isEmpty || token.length < 20) {
      if (kDebugMode) {
        log('Invalid FCM token, not saving');
      }
      return;
    }

    try {
      final currentToken = await _cacheStorage.getValue(_fcmTokenKey);

      if (currentToken != token) {
        await _cacheStorage.save(_fcmTokenKey, token);
        await _cacheStorage.save(
          _fcmTokenTimestampKey,
          DateTime.now().millisecondsSinceEpoch.toString(),
        );
        await _cacheStorage.setBool(_fcmTokenSyncedKey, false);

        if (kDebugMode) {
          log('FCM Token saved to cache');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to save FCM token: $e');
      }
      // Don't throw - continue operation
    }
  }

  /// Get cached token with validation
  Future<String?> getToken() async {
    // A logout is deleting the token: never hand the old one back.
    await _deleting;
    if (_cachedToken != null && _cachedToken!.isNotEmpty) {
      return _cachedToken;
    }

    try {
      final token = await _cacheStorage.getValue(_fcmTokenKey);
      if (token != null && token.isNotEmpty && token.length > 20) {
        _cachedToken = token;
        return token;
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to get cached FCM token: $e');
      }
    }

    // Fallback: Try to get fresh token
    try {
      final freshToken = await _getTokenWithRetry(1);
      if (freshToken != null) {
        await _saveToken(freshToken);
        _cachedToken = freshToken;
        return freshToken;
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to get fresh FCM token: $e');
      }
    }

    return null;
  }

  /// Check if token is synced with backend
  Future<bool> _isTokenSynced() async {
    try {
      final synced = await _cacheStorage.getBool(_fcmTokenSyncedKey);
      return synced ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<void> _notifyChanged() async {
    try {
      await onTokenChanged?.call();
    } catch (e) {
      if (kDebugMode) log('FCM token change handler failed: $e');
    }
  }

  /// Get token timestamp
  Future<DateTime?> getTokenTimestamp() async {
    try {
      final timestampStr = await _cacheStorage.getValue(_fcmTokenTimestampKey);
      if (timestampStr != null) {
        final timestamp = int.tryParse(timestampStr);
        if (timestamp != null) {
          return DateTime.fromMillisecondsSinceEpoch(timestamp);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to get token timestamp: $e');
      }
    }
    return null;
  }

  /// Check if token needs refresh (older than 60 days for production)
  Future<bool> shouldRefreshToken() async {
    final timestamp = await getTokenTimestamp();
    if (timestamp == null) return true;

    final daysSinceUpdate = DateTime.now().difference(timestamp).inDays;
    return daysSinceUpdate > 60;
  }

  /// Force token refresh - use sparingly
  Future<String?> refreshToken() async {
    try {
      await FirebaseMessaging.instance.deleteToken();

      await Future.delayed(const Duration(seconds: 2));

      final newToken = await _getTokenWithRetry();
      if (newToken != null) {
        await _saveToken(newToken);
        _cachedToken = newToken;
        await _notifyChanged();

        if (kDebugMode) {
          log('FCM Token force refreshed');
        }
        return newToken;
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to refresh FCM token: $e');
      }
    }
    return null;
  }

  /// Logout: forget the token here AND have Firebase invalidate it. This is
  /// the only thing that stops pushes when the server logout call did not
  /// get through (offline). Never throws; the next [getToken] asks Firebase
  /// for a fresh token (the next sign-in registers with it).
  Future<void> deleteToken() => _deleting = _delete().whenComplete(() {
    _deleting = null;
  });

  Future<void> _delete() async {
    await clearToken();
    try {
      await _deleteFirebaseToken().timeout(const Duration(seconds: 10));
    } catch (e) {
      if (kDebugMode) log('Failed to delete FCM token: $e');
    }
  }

  /// Clear cached token - call on logout
  Future<void> clearToken() async {
    try {
      await _cacheStorage.save(_fcmTokenKey, null);
      await _cacheStorage.save(_fcmTokenTimestampKey, null);
      await _cacheStorage.save(_fcmTokenSyncedKey, null);
      _cachedToken = null;

      if (kDebugMode) {
        log('FCM Token cleared from cache');
      }
    } catch (e) {
      if (kDebugMode) {
        log('Failed to clear FCM token: $e');
      }
    }
  }

  /// Get token info for debugging/monitoring
  Future<Map<String, dynamic>> getTokenInfo() async {
    final token = await getToken();
    final timestamp = await getTokenTimestamp();
    final shouldRefresh = await shouldRefreshToken();
    final isSynced = await _isTokenSynced();

    return {
      'hasToken': token != null,
      'tokenLength': token?.length ?? 0,
      'timestamp': timestamp?.toIso8601String(),
      'shouldRefresh': shouldRefresh,
      'daysSinceUpdate': timestamp != null
          ? DateTime.now().difference(timestamp).inDays
          : null,
      'isSynced': isSynced,
      'isInitialized': _isInitialized,
    };
  }

  Future<void> dispose() async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _isInitialized = false;
  }
}
