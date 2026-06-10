import 'dart:developer';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_transfer_history_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_transfer_item_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class StockTransferCartItem {
  final StockTransferItemModel item;
  final int? variantId;
  final String? variantName;
  num transferQty;

  StockTransferCartItem({
    required this.item,
    this.variantId,
    this.variantName,
    required this.transferQty,
  });

  String get displayName {
    if (variantName != null && variantName!.isNotEmpty) {
      return '${item.itemName ?? ''} ($variantName)';
    }
    return item.itemName ?? '';
  }
}

class StockTransferController extends ChangeNotifier {
  // Branch selection
  GetBranchResponseModel? _fromBranch;
  GetBranchResponseModel? _toBranch;
  GetBranchResponseModel? get fromBranch => _fromBranch;
  GetBranchResponseModel? get toBranch => _toBranch;

  // Items list (paginated)
  List<StockTransferItemModel> _items = [];
  List<StockTransferItemModel> get items => _items;

  // Pagination
  int _currentPage = 1;
  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;
  int _totalCount = 0;
  int get totalCount => _totalCount;

  // Loading states
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;

  // Search
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  // Cart (selected items with quantities)
  final List<StockTransferCartItem> _cart = [];
  List<StockTransferCartItem> get cart => _cart;

  // Submit loading
  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  // History
  List<StockTransferHistoryModel> _history = [];
  List<StockTransferHistoryModel> get history => _history;
  bool _isLoadingHistory = false;
  bool get isLoadingHistory => _isLoadingHistory;

  void setFromBranch(GetBranchResponseModel? branch) {
    _fromBranch = branch;
    _items = [];
    _currentPage = 1;
    _hasNextPage = false;
    _searchQuery = '';
    notifyListeners();
  }

  void setToBranch(GetBranchResponseModel? branch) {
    _toBranch = branch;
    notifyListeners();
  }

  Future<void> fetchItems({
    required BuildContext context,
    bool reset = false,
  }) async {
    if (_fromBranch == null) return;

    if (reset) {
      _currentPage = 1;
      _items = [];
      _hasNextPage = false;
    }

    if (_currentPage == 1) {
      _isLoading = true;
    } else {
      _isLoadingMore = true;
    }
    notifyListeners();

    try {
      final branchId = _fromBranch!.id;
      String endpoint =
          '${ApiEndpoint.stockTransferItems}?branchId=$branchId&page=$_currentPage&pageSize=20';
      if (_searchQuery.isNotEmpty) {
        endpoint += '&search=${Uri.encodeComponent(_searchQuery)}';
      }

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        final parsed = StockTransferItemsResponse.fromJson(
            Map<String, dynamic>.from(response as Map));
        if (reset || _currentPage == 1) {
          _items = parsed.data;
        } else {
          _items = [..._items, ...parsed.data];
        }
        _hasNextPage = parsed.hasNextPage;
        _totalCount = parsed.totalCount;
        _currentPage++;
        log('Stock transfer items fetched: ${parsed.data.length}');
      } else {
        log('No items received for stock transfer');
      }
    } catch (e) {
      log('Error fetching stock transfer items: $e');
    }

    _isLoading = false;
    _isLoadingMore = false;
    notifyListeners();
  }

  void onSearchChanged(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> searchItems({required BuildContext context}) async {
    await fetchItems(context: context, reset: true);
  }

  void loadMore({required BuildContext context}) {
    if (_hasNextPage && !_isLoadingMore) {
      fetchItems(context: context);
    }
  }

  // Cart management
  void addToCart(StockTransferItemModel item, {int? variantId, String? variantName}) {
    final existing = _cart.indexWhere((c) =>
        c.item.itemId == item.itemId && c.variantId == variantId);
    if (existing >= 0) {
      _cart[existing].transferQty += 1;
    } else {
      _cart.add(StockTransferCartItem(
        item: item,
        variantId: variantId,
        variantName: variantName,
        transferQty: 1,
      ));
    }
    notifyListeners();
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
    notifyListeners();
  }

  void updateCartQty(int index, num qty) {
    if (qty <= 0) {
      _cart.removeAt(index);
    } else {
      _cart[index].transferQty = qty;
    }
    notifyListeners();
  }

  num cartQtyForItem(int itemId, {int? variantId}) {
    final idx = _cart.indexWhere(
        (c) => c.item.itemId == itemId && c.variantId == variantId);
    return idx >= 0 ? _cart[idx].transferQty : 0;
  }

  Future<bool> submitTransfer({required BuildContext context}) async {
    if (_fromBranch == null) {
      NotifySnackBar.show(
          'Please select a From Store before transferring', SnackBarType.Fail);
      return false;
    }
    if (_toBranch == null) {
      NotifySnackBar.show(
          'Please select a To Store before transferring', SnackBarType.Fail);
      return false;
    }
    if (_cart.isEmpty) {
      NotifySnackBar.show(
          'Please add at least one item to transfer', SnackBarType.Fail);
      return false;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final items = _cart.map((c) => {
            'fromItemId': c.item.itemId,
            if (c.variantId != null) 'variantId': c.variantId,
            'quantity': c.transferQty,
          }).toList();

      final body = {
        'fromBranchId': _fromBranch!.id,
        'toBranchId': _toBranch!.id,
        'remarks': '',
        'items': items,
      };

      final response = await ApiProvider()
          .post(ApiEndpoint.stockTransferCreate, body: body, requiresAuth: true);

      _isSubmitting = false;
      notifyListeners();

      if (response != null) {
        NotifySnackBar.show('Stock transferred successfully', SnackBarType.Success);
        _cart.clear();
        notifyListeners();
        await fetchItems(context: context, reset: true);
        return true;
      } else {
        NotifySnackBar.show('Failed to submit stock transfer', SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log('Error submitting stock transfer: $e');
      _isSubmitting = false;
      notifyListeners();
      NotifySnackBar.show('Error: $e', SnackBarType.Fail);
      return false;
    }
  }

  Future<void> fetchHistory({
    required int branchId,
    required String fromDate,
    required String toDate,
  }) async {
    _isLoadingHistory = true;
    _history = [];
    notifyListeners();
    try {
      final endpoint =
          '${ApiEndpoint.stockTransferHistory}?page=1&pageSize=100&branchId=$branchId&fromDate=$fromDate&toDate=$toDate';
      final response = await ApiProvider().get(endpoint, requiresAuth: true);
      if (response != null) {
        final parsed = StockTransferHistoryResponse.fromJson(
            Map<String, dynamic>.from(response as Map));
        _history = parsed.data;
        log('Stock transfer history fetched: ${parsed.data.length}');
      } else {
        log('No history received');
      }
    } catch (e) {
      log('Error fetching stock transfer history: $e');
    }
    _isLoadingHistory = false;
    notifyListeners();
  }

  void resetData({bool notify = true}) {
    _fromBranch = null;
    _toBranch = null;
    _items = [];
    _cart.clear();
    _currentPage = 1;
    _hasNextPage = false;
    _totalCount = 0;
    _searchQuery = '';
    _isLoading = false;
    _isLoadingMore = false;
    _isSubmitting = false;
    if (notify) notifyListeners();
  }
}
