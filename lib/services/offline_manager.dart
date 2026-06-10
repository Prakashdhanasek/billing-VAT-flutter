import 'dart:developer';

import 'package:accounting_flutter/utils/secure_storage.dart';

/// Centralized manager for offline mode state.
/// Call [init] once at app startup (splash screen) to cache the value.
class OfflineManager {
  static bool _isOffline = false;
  static bool _initialized = false;

  /// Whether the current user's subscription is an offline plan.
  static bool get isOffline => _isOffline;

  /// Whether [init] has been called.
  static bool get isInitialized => _initialized;

  /// Load offline state from SecureStorage. Call once on app start.
  static Future<void> init() async {
    _isOffline = await SecureStorage.isOfflineMode();
    _initialized = true;
    log('OfflineManager initialized: isOffline=$_isOffline');
  }

  /// Update offline state (call after login when planType is known).
  static Future<void> setOffline(bool value) async {
    _isOffline = value;
    await SecureStorage.storePlanType(value ? 'Offline' : '');
    log('OfflineManager updated: isOffline=$_isOffline');
  }

  /// Reset state on logout.
  static void reset() {
    _isOffline = false;
    _initialized = false;
  }
}
