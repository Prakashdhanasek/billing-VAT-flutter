import 'dart:developer';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/model/price_list_name_model.dart';
import 'package:flutter/material.dart';

class RetailPriceUpdaterController extends ChangeNotifier {
  // ==================== BRANCH STATE ====================
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // ==================== PRICE LIST STATE ====================
  List<PriceListNameModel> _priceListNames = [];
  List<PriceListNameModel> get priceListNames => _priceListNames;

  String _selectedPriceListName = 'Default';
  String get selectedPriceListName => _selectedPriceListName;

  void setSelectedPriceListName(String name) {
    _selectedPriceListName = name;
    notifyListeners();
  }

  // ==================== CATEGORY STATE ====================
  List<PosCategory> _categories = [];
  List<PosCategory> get categories => _categories;

  int _selectedCategoryIndex = 0;
  int get selectedCategoryIndex => _selectedCategoryIndex;

  int _selectedCategoryId = 0;
  int get selectedCategoryId => _selectedCategoryId;

  bool _isCategoriesLoading = false;
  bool get isCategoriesLoading => _isCategoriesLoading;

  // ==================== ITEMS STATE ====================
  List<Items> _items = [];
  List<Items> get items => _items;

  bool _isItemsLoading = false;
  bool get isItemsLoading => _isItemsLoading;

  // ==================== SEARCH STATE ====================
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  // ==================== UPDATE STATE ====================
  bool _isUpdating = false;
  bool get isUpdating => _isUpdating;

  // ==================== PAGINATION ====================
  int _currentPage = 1;
  int _totalPages = 1;
  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;

  // ==================== FETCH PRICE LIST NAMES ====================
  Future<void> fetchPriceListNames({required BuildContext context}) async {
    try {
      if (_selectedBranchId == null) return;
      final url =
          '${ApiEndpoint.priceListNames}?branchId=$_selectedBranchId';
      final response = await ApiProvider().get(url, requiresAuth: true);
      if (response != null && response is List) {
        _priceListNames = PriceListNameModel.fromJsonList(response);
        final hasDefault = _priceListNames.any((p) => p.priceListName == 'Default');
        if (hasDefault) {
          _selectedPriceListName = 'Default';
        } else if (_priceListNames.isNotEmpty) {
          _selectedPriceListName = _priceListNames.first.priceListName;
        }
        log('RetailPriceUpdater: fetched ${_priceListNames.length} price list names');
      }
    } catch (e) {
      log('RetailPriceUpdater fetchPriceListNames error: $e');
    }
    notifyListeners();
  }

  // ==================== FETCH CATEGORIES ====================
  Future<void> fetchCategories({required BuildContext context}) async {
    _isCategoriesLoading = true;
    notifyListeners();
    try {
      String url = ApiEndpoint.posCategories;
      if (_selectedBranchId != null) {
        url += '?branchId=$_selectedBranchId';
      }
      final response = await ApiProvider().get(url, requiresAuth: true);
      if (response != null && response is List) {
        _categories = PosCategory.fromJsonList(response);
        log('RetailPriceUpdater: fetched ${_categories.length} categories');
      }
    } catch (e) {
      log('RetailPriceUpdater fetchCategories error: $e');
    } finally {
      _isCategoriesLoading = false;
      notifyListeners();
    }
  }

  // ==================== FETCH ITEMS ====================
  Future<void> fetchItems({
    required BuildContext context,
    required int categoryId,
    bool loadMore = false,
  }) async {
    if (loadMore && !_hasNextPage) return;
    if (_isItemsLoading) return;

    if (!loadMore) {
      _items = [];
      _currentPage = 1;
      _totalPages = 1;
      _hasNextPage = false;
      _selectedCategoryId = categoryId;
    }

    _isItemsLoading = true;
    notifyListeners();

    try {
      final page = loadMore ? _currentPage + 1 : 1;
      String url =
          '${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=30';
      if (_selectedBranchId != null) {
        url += '&branchId=$_selectedBranchId';
      }
      if (_selectedPriceListName != 'Default') {
        url += '&priceListName=${Uri.encodeComponent(_selectedPriceListName)}';
      }

      final response = await ApiProvider().get(url, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        if (loadMore) {
          _items.addAll(parsed.data ?? []);
        } else {
          _items = parsed.data ?? [];
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;
        log('RetailPriceUpdater: fetched ${parsed.data?.length ?? 0} items (page $_currentPage/$_totalPages)');
      }
    } catch (e) {
      log('RetailPriceUpdater fetchItems error: $e');
    } finally {
      _isItemsLoading = false;
      notifyListeners();
    }
  }

  void selectCategory({
    required int index,
    required int categoryId,
    required BuildContext context,
  }) {
    _selectedCategoryIndex = index;
    _searchQuery = '';
    _isSearching = false;
    notifyListeners();
    fetchItems(context: context, categoryId: categoryId);
  }

  // ==================== SEARCH ITEMS ====================
  Future<void> searchItems({
    required BuildContext context,
    required String query,
  }) async {
    _searchQuery = query;

    if (query.trim().isEmpty) {
      _isSearching = false;
      notifyListeners();
      await fetchItems(context: context, categoryId: _selectedCategoryId);
      return;
    }

    _isSearching = true;
    _isItemsLoading = true;
    _items = [];
    _currentPage = 1;
    _hasNextPage = false;
    notifyListeners();

    try {
      String url =
          '${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query.trim())}&page=1&pageSize=30';
      if (_selectedBranchId != null) {
        url += '&branchId=$_selectedBranchId';
      }
      if (_selectedPriceListName != 'Default') {
        url += '&priceListName=${Uri.encodeComponent(_selectedPriceListName)}';
      }

      final response = await ApiProvider().get(url, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        _items = parsed.data ?? [];
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;
        log('RetailPriceUpdater search: ${_items.length} results for "$query"');
      }
    } catch (e) {
      log('RetailPriceUpdater searchItems error: $e');
    } finally {
      _isItemsLoading = false;
      notifyListeners();
    }
  }

  // ==================== UPDATE SALE RATES ====================
  /// POST /api/Pos/items/update-sale-rate
  /// items: [{ "itemId": int?, "variantId": int?, "saleRate": double }]
  Future<bool> updateSaleRates({
    required BuildContext context,
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) return false;
    _isUpdating = true;
    notifyListeners();
    try {
      final Map<String, dynamic> body = {'items': items};
      if (_selectedPriceListName != 'Default') {
        body['priceListName'] = _selectedPriceListName;
      }
      final response = await ApiProvider().post(
        ApiEndpoint.updateItemSaleRate,
        body: body,
        requiresAuth: true,
      );
      log('RetailPriceUpdater updateSaleRates: response=$response');
      return response != null;
    } catch (e) {
      log('RetailPriceUpdater updateSaleRates error: $e');
      return false;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  void resetData({bool notify = true}) {
    _selectedBranchId = null;
    _categories = [];
    _selectedCategoryIndex = 0;
    _selectedCategoryId = 0;
    _items = [];
    _isCategoriesLoading = false;
    _isItemsLoading = false;
    _searchQuery = '';
    _isSearching = false;
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _priceListNames = [];
    _selectedPriceListName = 'Default';
    if (notify) notifyListeners();
  }
}
