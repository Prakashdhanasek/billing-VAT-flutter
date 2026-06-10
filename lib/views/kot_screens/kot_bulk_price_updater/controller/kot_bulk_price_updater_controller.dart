import 'dart:developer';

import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/kot_screens/model/order_type_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// Represents a single item in the bulk price updater list with
/// its current price and the new price the user wants to set.
class BulkPriceItem {
  final Items item;
  final ItemVariant? variant;
  double newSalesRate;

  BulkPriceItem({
    required this.item,
    this.variant,
    required this.newSalesRate,
  });

  String get displayName {
    final baseName = item.itemName ?? 'Item';
    if (variant != null && variant!.name != null) {
      return '$baseName (${variant!.name})';
    }
    return baseName;
  }

  double get currentSalesRate {
    if (variant != null) {
      return (variant!.gstInSalesRate ?? variant!.price ?? variant!.saleRate ?? item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
    }
    return (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
  }

  double get priceChange => newSalesRate - currentSalesRate;

  double get priceChangePercent {
    if (currentSalesRate == 0) return 0;
    return (priceChange / currentSalesRate) * 100;
  }
}

class KotBulkPriceUpdaterController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // ==================== BRANCH STATE ====================
  int? _branchId;
  int? get branchId => _branchId;

  void setBranchId(int? branchId) {
    _branchId = branchId;
  }

  // ==================== ORDER TYPE STATE ====================
  List<OrderTypeResponseModel> _orderTypes = [];
  List<OrderTypeResponseModel> get orderTypes => _orderTypes;

  OrderTypeResponseModel? _selectedOrderType;
  OrderTypeResponseModel? get selectedOrderType => _selectedOrderType;

  // ==================== ITEMS STATE ====================
  List<BulkPriceItem> _items = [];
  List<BulkPriceItem> get items => _items;

  List<BulkPriceItem> _filteredItems = [];
  List<BulkPriceItem> get filteredItems =>
      _searchQuery.isEmpty && _selectedCategoryId == null ? _items : _filteredItems;

  // ==================== CATEGORIES STATE ====================
  List<PosCategory> _categories = [];
  List<PosCategory> get categories => _categories;

  // ==================== FILTER STATE ====================
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int? _selectedCategoryId;
  int? get selectedCategoryId => _selectedCategoryId;

  String? _selectedCategoryName;
  String? get selectedCategoryName => _selectedCategoryName;

  // ==================== PAGINATION ====================
  int _currentPage = 1;
  bool _hasMorePages = true;
  bool get hasMorePages => _hasMorePages;
  static const int _pageSize = 30;

  // ==================== FETCH ORDER TYPES ====================
  Future<void> fetchOrderTypes() async {
    if (OfflineManager.isOffline) return;
    try {
      final response = await ApiProvider().get(
        ApiEndpoint.getOrderTypes,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _orderTypes = response
            .map((e) => OrderTypeResponseModel.fromJson(e))
            .where((e) => e.isActive == true)
            .toList();

        _orderTypes.sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));

        // Select first order type by default
        if (_orderTypes.isNotEmpty && _selectedOrderType == null) {
          _selectedOrderType = _orderTypes.first;
        }
        notifyListeners();
      }
    } catch (e) {
      log('Error fetching order types: $e');
    }
  }

  // ==================== SET ORDER TYPE ====================
  void setSelectedOrderType(OrderTypeResponseModel orderType, BuildContext context) {
    if (_selectedOrderType?.id == orderType.id) return;
    _selectedOrderType = orderType;
    _items = [];
    _filteredItems = [];
    _currentPage = 1;
    _hasMorePages = true;
    notifyListeners();
    fetchItems();
  }

  // ==================== FETCH CATEGORIES ====================
  Future<void> fetchCategories({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    try {
      final response = await ApiProvider().get(
        ApiEndpoint.kotCategories,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _categories = response.map((e) => PosCategory.fromJson(e)).toList();
        notifyListeners();
      }
    } catch (e) {
      log('Error fetching categories: $e');
    }
  }

  // ==================== FETCH ITEMS ====================
  /// Uses /api/Kot/items/search with optional orderTypeId when searching,
  /// or /api/Kot/categories/{categoryId}/items when a category is selected.
  Future<void> fetchItems({
    bool loadMore = false,
  }) async {
    if (OfflineManager.isOffline) return;
    if (_isLoading) return;
    if (_selectedOrderType == null) return;
    if (loadMore && !_hasMorePages) return;

    _isLoading = true;
    if (!loadMore) {
      _currentPage = 1;
      _hasMorePages = true;
    }
    notifyListeners();

    try {
      final orderTypeId = _selectedOrderType!.id;
      String url;

      if (_searchQuery.trim().isNotEmpty) {
        // Use search endpoint (requires non-empty search)
        final params = <String, String>{
          'search': _searchQuery.trim(),
          'orderTypeId': orderTypeId.toString(),
          'page': _currentPage.toString(),
          'pageSize': _pageSize.toString(),
        };
        if (_branchId != null) {
          params['branchId'] = _branchId.toString();
        }
        if (_selectedCategoryId != null) {
          params['categoryId'] = _selectedCategoryId.toString();
        }
        final queryString = params.entries
            .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
            .join('&');
        url = '${ApiEndpoint.kotItemsSearch}?$queryString';
      } else {
        // Use category items endpoint for browsing (no search query)
        final categoryId = _selectedCategoryId ?? 0;
        final params = <String, String>{
          'orderTypeId': orderTypeId.toString(),
          'page': _currentPage.toString(),
          'pageSize': _pageSize.toString(),
        };
        if (_branchId != null) {
          params['branchId'] = _branchId.toString();
        }
        final queryString = params.entries
            .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
            .join('&');
        url = '${ApiEndpoint.kotCategoryItems}$categoryId/items?$queryString';
      }

      final response = await ApiProvider().get(url, requiresAuth: true);

      if (response != null) {
        List<dynamic> itemsList = [];
        if (response is List) {
          itemsList = response;
        } else if (response is Map && response['data'] is List) {
          itemsList = response['data'];
        } else if (response is Map && response['items'] is List) {
          itemsList = response['items'];
        }

        final newItems = <BulkPriceItem>[];
        for (final json in itemsList) {
          final item = Items.fromJson(json);

          if (item.hasVariants == true &&
              item.variants != null &&
              item.variants!.isNotEmpty) {
            for (final variant in item.variants!) {
              newItems.add(BulkPriceItem(
                item: item,
                variant: variant,
                newSalesRate: (variant.gstInSalesRate ??
                        variant.price ??
                        variant.saleRate ??
                        item.gstInSalesRate ??
                        item.salesRate ??
                        0)
                    .toDouble(),
              ));
            }
          } else {
            newItems.add(BulkPriceItem(
              item: item,
              newSalesRate:
                  (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble(),
            ));
          }
        }

        if (loadMore) {
          _items.addAll(newItems);
        } else {
          _items = newItems;
        }

        _hasMorePages = newItems.length >= _pageSize;
        _currentPage++;
        _applyFilters();
      }
    } catch (e) {
      log('Error fetching items: $e');
      NotifySnackBar.show(
        'Error fetching items: ${e.toString()}',
        SnackBarType.Fail,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== SEARCH & FILTER ====================
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void setSelectedCategory(int? categoryId, String? categoryName, {bool refresh = false}) {
    _selectedCategoryId = categoryId;
    _selectedCategoryName = categoryName;
    _currentPage = 1;
    _applyFilters();
    notifyListeners();
    if (refresh) {
      fetchItems();
    }
  }

  void clearFilters({bool refresh = false}) {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedCategoryName = null;
    _filteredItems = [];
    _currentPage = 1;
    notifyListeners();
    if (refresh) {
      fetchItems();
    }
  }

  void _applyFilters() {
    _filteredItems = _items.where((item) {
      bool matchesSearch = true;
      bool matchesCategory = true;

      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        matchesSearch =
            (item.item.itemName ?? '').toLowerCase().contains(query) ||
                (item.item.itemCode ?? '').toLowerCase().contains(query) ||
                (item.variant?.name ?? '').toLowerCase().contains(query);
      }

      if (_selectedCategoryId != null) {
        matchesCategory = item.item.categoryId == _selectedCategoryId;
      }

      return matchesSearch && matchesCategory;
    }).toList();
  }

  // ==================== PRICE UPDATE ====================
  void updateItemPrice(int index, double newPrice) {
    final list = filteredItems;
    if (index < list.length) {
      list[index].newSalesRate = newPrice;
      notifyListeners();
    }
  }

  /// Apply a percentage increase/decrease to all items via API
  Future<bool> applyBulkPercentage(double percentage, {required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    if (_selectedOrderType == null || _items.isEmpty) return false;

    _isLoading = true;
    notifyListeners();
    LoaderOverlay.show(context);

    try {
      final body = <String, dynamic>{
        'orderTypeId': _selectedOrderType!.id,
        'branchId': _branchId ?? _items.first.item.branchId ?? 0,
        'adjustmentPercent': percentage,
      };

      final response = await ApiProvider().post(
        ApiEndpoint.kotBulkUpdateAllPrices,
        body: body,
        requiresAuth: true,
      );

      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();

      if (response != null) {
        NotifySnackBar.show(
          'All prices updated by ${percentage > 0 ? '+' : ''}${percentage.toStringAsFixed(1)}%',
          SnackBarType.Success,
        );
        await fetchItems();
        return true;
      } else {
        NotifySnackBar.show('Failed to update prices', SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      log('DioException bulk update all: $e');
      final responseData = e.response?.data;
      final msg = (responseData is Map && responseData.containsKey('error'))
          ? responseData['error']
          : 'Network error: ${e.message}';
      NotifySnackBar.show(msg, SnackBarType.Fail);
      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      log('Error bulk update all: $e');
      NotifySnackBar.show('Error updating prices', SnackBarType.Fail);
      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Save updated prices via POST /api/Kot/item-prices/bulk-update
  Future<bool> saveUpdatedPrices({required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    if (_selectedOrderType == null) return false;

    final changedItems = _items
        .where((item) => item.newSalesRate != item.currentSalesRate)
        .toList();

    if (changedItems.isEmpty) {
      NotifySnackBar.show('No price changes to save', SnackBarType.Fail);
      return false;
    }

    _isLoading = true;
    notifyListeners();
    LoaderOverlay.show(context);

    try {
      final body = <String, dynamic>{
        'orderTypeId': _selectedOrderType!.id,
        'branchId': changedItems.first.item.branchId ?? 0,
        'items': changedItems.map((item) {
          final map = <String, dynamic>{
            'itemId': item.item.id,
            'salesRate': item.newSalesRate,
            'mrp': item.variant?.mrp ?? item.item.mrp ?? 0,
            'tax': item.variant?.tax ?? item.item.tax ?? 0,
            'gstType': item.item.gstType ?? 'Exclusive',
            'salesInclusive': item.item.salesInclusive ?? false,
          };
          if (item.variant?.id != null) {
            map['variantId'] = item.variant!.id;
          }
          return map;
        }).toList(),
      };

      final response = await ApiProvider().post(
        ApiEndpoint.kotBulkUpdatePrices,
        body: body,
        requiresAuth: true,
      );

      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();

      if (response != null) {
        NotifySnackBar.show(
          '${changedItems.length} item(s) updated successfully',
          SnackBarType.Success,
        );
        if (context.mounted) {
          await fetchItems();
        }
        return true;
      } else {
        NotifySnackBar.show('Failed to update prices', SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      log('DioException saving bulk prices: $e');
      NotifySnackBar.show(
        'Network error: ${e.message}',
        SnackBarType.Fail,
      );
      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      log('Error saving bulk prices: $e');
      NotifySnackBar.show(
        'Error saving prices: ${e.toString()}',
        SnackBarType.Fail,
      );
      LoaderOverlay.hide();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ==================== RESET ====================
  void resetAllPrices() {
    for (final item in _items) {
      item.newSalesRate = item.currentSalesRate;
    }
    notifyListeners();
  }

  void clearAll() {
    _items = [];
    _filteredItems = [];
    _categories = [];
    _orderTypes = [];
    _selectedOrderType = null;
    _branchId = null;
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedCategoryName = null;
    _currentPage = 1;
    _hasMorePages = true;
    _isLoading = false;
    notifyListeners();
  }
}
