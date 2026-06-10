import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'package:accounting_flutter/services/initial_sync_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/sync_back_service.dart';

/// Monitors real-time network connectivity and triggers sync when network is restored.
/// This is separate from OfflineManager which is a plan-based flag.
class ConnectivityService extends ChangeNotifier {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isConnected = true;
  bool get isConnected => _isConnected;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  int _pendingSyncCount = 0;
  int get pendingSyncCount => _pendingSyncCount;

  /// Initialize and start listening for connectivity changes
  Future<void> init() async {
    // Cancel existing subscription to prevent duplicates
    await _subscription?.cancel();

    // Check current status
    final results = await _connectivity.checkConnectivity();
    _isConnected = !results.contains(ConnectivityResult.none);

    // Listen for changes
    _subscription = _connectivity.onConnectivityChanged.listen(_onConnectivityChanged);

    // Update pending count
    await refreshPendingCount();

    log('ConnectivityService: initialized, connected=$_isConnected');
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) async {
    final wasConnected = _isConnected;
    _isConnected = !results.contains(ConnectivityResult.none);

    log('ConnectivityService: connectivity changed, connected=$_isConnected');

    // Network just restored — verify with actual DNS lookup
    if (!wasConnected && _isConnected) {
      final reachable = await _checkInternetReachable();
      _isConnected = reachable;

      if (_isConnected) {
        log('ConnectivityService: network restored, triggering sync');
        await _syncPendingData();
      }
    }

    notifyListeners();
  }

  /// Verify actual internet connectivity (not just WiFi connected)
  Future<bool> _checkInternetReachable() async {
    try {
      final result = await InternetAddress.lookup('www.google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Sync all pending data when network is restored
  Future<void> _syncPendingData() async {
    if (_isSyncing) return;
    if (OfflineManager.isOffline) return; // Don't sync for offline-plan users

    _isSyncing = true;
    notifyListeners();

    try {
      final syncService = SyncBackService();

      final salesSynced = await syncService.syncPendingSales();
      log('ConnectivityService: auto-synced $salesSynced sales');

      final itemsSynced = await syncService.syncPendingItems();
      log('ConnectivityService: auto-synced $itemsSynced items');

      final purchasesSynced = await syncService.syncPendingPurchases();
      log('ConnectivityService: auto-synced $purchasesSynced purchases');

      final quotationsSynced = await syncService.syncPendingQuotations();
      log('ConnectivityService: auto-synced $quotationsSynced quotations');

      final salesReturnsSynced = await syncService.syncPendingSalesReturns();
      log('ConnectivityService: auto-synced $salesReturnsSynced sales returns');

      // Refresh master data (categories, items) so offline fallback stays current
      await _refreshMasterData();
    } catch (e) {
      log('ConnectivityService: sync error — $e');
    } finally {
      _isSyncing = false;
      try {
        await refreshPendingCount();
      } catch (e) {
        log('ConnectivityService: refreshPendingCount error — $e');
      }
      notifyListeners();
    }
  }

  /// Manually trigger sync (e.g., from pull-to-refresh)
  Future<void> triggerSync() async {
    if (!_isConnected) return;
    await _syncPendingData();
  }

  /// Refresh the pending sync count for UI display
  Future<void> refreshPendingCount() async {
    final syncService = SyncBackService();
    final salesCount = await syncService.pendingCount();
    final itemsCount = await syncService.pendingItemsCount();
    final purchasesCount = await syncService.pendingPurchasesCount();
    final quotationsCount = await syncService.pendingQuotationsCount();
    final salesReturnsCount = await syncService.pendingSalesReturnsCount();
    _pendingSyncCount = salesCount + itemsCount + purchasesCount + quotationsCount + salesReturnsCount;
    notifyListeners();
  }

  /// Refresh master data (categories, items, customers) in background for offline fallback
  Future<void> _refreshMasterData() async {
    try {
      final syncService = InitialSyncService();
      await syncService.syncCategories();
      await syncService.syncItems();
      await syncService.syncCustomers();
      await syncService.syncAreas();
      log('ConnectivityService: master data refreshed');
    } catch (e) {
      log('ConnectivityService: master data refresh error — $e');
    }
  }

  /// Reset state on logout to prevent stale data
  void resetState() {
    _pendingSyncCount = 0;
    _isSyncing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
