import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/response_model/held_cart_response_model/held_cart_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class HeldCartController extends ChangeNotifier {
  final ApiProvider _apiProvider = ApiProvider();

  // State
  bool _isLoading = false;
  bool _isLoadingBranches = false;
  List<HeldCartResponseModel> _allHeldCarts = [];
  List<HeldCartResponseModel> _filteredHeldCarts = [];
  List<Map<String, dynamic>> _branches = [];
  String? _selectedBranchId;
  String _searchQuery = '';

  // Getters
  bool get isLoading => _isLoading;
  bool get isLoadingBranches => _isLoadingBranches;
  List<HeldCartResponseModel> get heldCarts => _filteredHeldCarts;
  List<HeldCartResponseModel> get allHeldCarts => _allHeldCarts;
  List<Map<String, dynamic>> get branches => _branches;
  String? get selectedBranchId => _selectedBranchId;
  String get searchQuery => _searchQuery;

  // Check if any filter is active
  bool get hasActiveFilters => _selectedBranchId != null;

  void resetData() {
    _isLoading = false;
    _isLoadingBranches = false;
    _allHeldCarts = [];
    _filteredHeldCarts = [];
    _branches = [];
    _selectedBranchId = null;
    _searchQuery = '';
    notifyListeners();
  }

  // Fetch all held carts
  Future<void> fetchHeldCarts({
    required BuildContext context,
    bool showLoader = true,
  }) async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      try {
        if (showLoader) {
          _isLoading = true;
          LoaderOverlay.show(context);
        }
        notifyListeners();

        final db = AppDatabase.instance;

        // Query held carts, optionally filtered by branch
        var query = db.select(db.heldCarts);
        if (_selectedBranchId != null) {
          final branchIdInt = int.tryParse(_selectedBranchId!);
          if (branchIdInt != null) {
            query = query..where((t) => t.branchId.equals(branchIdInt));
          }
        }
        final localCarts = await query.get();

        List<HeldCartResponseModel> results = [];
        for (final cart in localCarts) {
          // Fetch items for this held cart
          final localItems = await (db.select(db.heldCartItems)
                ..where((t) => t.heldCartId.equals(cart.id)))
              .get();

          // Look up customer name
          String? customerName;
          if (cart.customerId != null) {
            final customer = await (db.select(db.customers)
                  ..where((c) => c.id.equals(cart.customerId!)))
                .getSingleOrNull();
            customerName = customer?.name;
          }

          // Look up branch name
          String? branchName;
          if (cart.branchId != null) {
            final branch = await (db.select(db.branches)
                  ..where((b) => b.id.equals(cart.branchId!)))
                .getSingleOrNull();
            branchName = branch?.branchName;
          }

          // Calculate total amount from items
          double totalAmount = 0;
          List<HeldCartItemModel> itemModels = [];
          for (final item in localItems) {
            totalAmount += item.amount;

            // Look up item name
            String? itemName;
            String? itemCode;
            final dbItem = await (db.select(db.items)
                  ..where((i) => i.id.equals(item.itemId)))
                .getSingleOrNull();
            itemName = dbItem?.itemName;
            itemCode = dbItem?.itemCode;

            itemModels.add(HeldCartItemModel(
              id: item.id,
              itemId: item.itemId,
              itemName: itemName,
              itemCode: itemCode,
              variantId: item.variantId,
              quantity: item.quantity,
              rate: item.rate,
              discountPercent: item.discountPercent,
              tax: item.tax,
              amount: item.amount,
              gstType: item.gstType,
              multiplier: item.multiplier,
            ));
          }

          results.add(HeldCartResponseModel(
            id: cart.id,
            customerId: cart.customerId,
            customerName: customerName,
            branchId: cart.branchId,
            branchName: branchName,
            reference: cart.reference,
            notes: cart.notes,
            paymentMethod: cart.paymentMethod,
            heldByUserId: cart.heldByUserId,
            createdAt: cart.createdAt.toIso8601String(),
            expiresAt: cart.expiresAt?.toIso8601String(),
            totalAmount: totalAmount,
            itemCount: localItems.length,
            items: itemModels,
          ));
        }

        _allHeldCarts = results;
        _applyFilters();

        if (showLoader) {
          LoaderOverlay.hide();
        }
        _isLoading = false;
        notifyListeners();
      } catch (e) {
        log('Error fetching offline held carts: $e');
        if (showLoader) {
          LoaderOverlay.hide();
        }
        _isLoading = false;
        _allHeldCarts = [];
        _filteredHeldCarts = [];
        notifyListeners();
      }
      return;
    }

    // ── ONLINE: Fetch from API ──
    try {
      if (showLoader) {
        _isLoading = true;
        LoaderOverlay.show(context);
      }
      notifyListeners();

      // Build query string with filters
      String endpoint = ApiEndpoint.getHeldCarts;
      List<String> queryParams = [];

      if (_selectedBranchId != null) {
        queryParams.add('branchId=$_selectedBranchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Held Carts API endpoint: $endpoint');

      final response = await _apiProvider.get(
        endpoint,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _allHeldCarts = response
            .map((item) => HeldCartResponseModel.fromJson(item))
            .toList();
        _applyFilters();
      } else {
        _allHeldCarts = [];
        _filteredHeldCarts = [];
      }

      if (showLoader) {
        LoaderOverlay.hide();
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching held carts: $e');
      if (showLoader) {
        LoaderOverlay.hide();
      }
      _isLoading = false;
      notifyListeners();
      NotifySnackBar.show('Failed to load held carts', SnackBarType.Fail);
    }
  }

  // Fetch branches and auto-select first branch
  Future<void> loadBranches() async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      try {
        _isLoadingBranches = true;
        notifyListeners();

        final db = AppDatabase.instance;
        final localBranches = await db.select(db.branches).get();

        _branches = localBranches.map((b) => {
          'id': b.id.toString(),
          'name': b.branchName ?? 'Unknown Branch',
        }).toList();

        if (_selectedBranchId == null && _branches.isNotEmpty) {
          _selectedBranchId = _branches.first['id']?.toString();
        }

        _isLoadingBranches = false;
        notifyListeners();
      } catch (e) {
        _isLoadingBranches = false;
        notifyListeners();
      }
      return;
    }

    // ── ONLINE: Fetch from API ──
    try {
      _isLoadingBranches = true;
      notifyListeners();

      final response = await _apiProvider.get(
        ApiEndpoint.getBranch,
        requiresAuth: true,
      );

      _branches = [];

      if (response != null) {
        List<dynamic> branchList = [];

        if (response is Map &&
            (response['branch'] is List || response['branches'] is List)) {
          branchList = (response['branch'] is List)
              ? response['branch']
              : response['branches'];
        } else if (response is List) {
          branchList = response;
        }

        for (var branch in branchList) {
          if (branch is Map) {
            _branches.add({
              'id': branch['id']?.toString() ?? '',
              'name': branch['branchName']?.toString() ?? 'Unknown Branch',
            });
          }
        }

        // Auto-select first branch if not already selected
        if (_selectedBranchId == null && _branches.isNotEmpty) {
          _selectedBranchId = _branches.first['id']?.toString();
        }
      }

      _isLoadingBranches = false;
      notifyListeners();
    } catch (e) {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  // Select branch filter
  void selectBranch(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // Search held carts
  void searchHeldCarts(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // Apply local filters
  void _applyFilters() {
    _filteredHeldCarts = List.from(_allHeldCarts);

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      _filteredHeldCarts = _filteredHeldCarts.where((cart) {
        return (cart.customerName?.toLowerCase().contains(query) ?? false) ||
            (cart.reference?.toLowerCase().contains(query) ?? false) ||
            (cart.totalAmount?.toString().contains(query) ?? false) ||
            (cart.paymentMethod?.toLowerCase().contains(query) ?? false);
      }).toList();
    }
  }

  // Clear all filters
  void clearFilters() {
    _selectedBranchId =
        _branches.isNotEmpty ? _branches.first['id']?.toString() : null;
    _searchQuery = '';
    _filteredHeldCarts = List.from(_allHeldCarts);
    notifyListeners();
  }

  // Initialize defaults
  void initDefaults() {
    if (_branches.isNotEmpty && _selectedBranchId == null) {
      _selectedBranchId = _branches.first['id']?.toString();
    }
    notifyListeners();
  }

  // Reset
  void resetAll() {
    _allHeldCarts = [];
    _filteredHeldCarts = [];
    _branches = [];
    _selectedBranchId = null;
    _searchQuery = '';
    _isLoading = false;
    _isLoadingBranches = false;
    notifyListeners();
  }

  // Delete held cart by ID
  Future<bool> deleteHeldCart({
    required BuildContext context,
    required int cartId,
    bool showMessage = true,
  }) async {
    // ── OFFLINE: Delete from local DB ──
    if (OfflineManager.isOffline) {
      try {
        if (showMessage) LoaderOverlay.show(context);

        final db = AppDatabase.instance;
        // Delete items first, then the cart
        await (db.delete(db.heldCartItems)
              ..where((t) => t.heldCartId.equals(cartId)))
            .go();
        await (db.delete(db.heldCarts)
              ..where((t) => t.id.equals(cartId)))
            .go();

        if (showMessage) LoaderOverlay.hide();
        if (showMessage) {
          NotifySnackBar.show(
            'Held cart deleted successfully',
            SnackBarType.Success,
          );
        }
        return true;
      } catch (e) {
        log('Error deleting offline held cart: $e');
        if (showMessage) LoaderOverlay.hide();
        if (showMessage) {
          NotifySnackBar.show(
            'Error deleting held cart',
            SnackBarType.Fail,
          );
        }
        return false;
      }
    }

    // ── ONLINE: Delete via API ──
    try {
      if (showMessage) LoaderOverlay.show(context);

      final response = await _apiProvider.delete(
        '${ApiEndpoint.deleteHeldCart}$cartId',
        requiresAuth: true,
      );

      if (showMessage) LoaderOverlay.hide();

      if (response != null) {
        if (showMessage) {
          NotifySnackBar.show(
            'Held cart deleted successfully',
            SnackBarType.Success,
          );
        }
        return true;
      } else {
        if (showMessage) {
          NotifySnackBar.show(
            'Failed to delete held cart',
            SnackBarType.Fail,
          );
        }
        return false;
      }
    } catch (e) {
      log('Error deleting held cart: $e');
      if (showMessage) LoaderOverlay.hide();
      if (showMessage) {
        NotifySnackBar.show(
          'Error deleting held cart: ${e.toString()}',
          SnackBarType.Fail,
        );
      }
      return false;
    }
  }
}
