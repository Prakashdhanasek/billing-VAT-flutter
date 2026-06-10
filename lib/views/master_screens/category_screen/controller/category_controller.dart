import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/category_dao.dart';
import 'package:drift/drift.dart' show Value;
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class CategoryController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ✅ Master list (original from API) - PosCategory from new API
  List<PosCategory> _allCategory = [];

  // ✅ Filtered list (what UI should show)
  List<PosCategory> _getAllCategory = [];
  List<PosCategory> get getAllCategory => _getAllCategory;

  // 🔍 optional: store current query
  String _searchQuery = "";
  String get searchQuery => _searchQuery;

  // ==================== BRANCH SELECTION ====================
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // ==================== CATEGORY ITEMS STATE ====================
  List<Items> _categoryItems = [];
  List<Items> get categoryItems => _categoryItems;

  bool _isLoadingItems = false;
  bool get isLoadingItems => _isLoadingItems;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  int _totalPages = 1;
  int get totalPages => _totalPages;

  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;

  // ==================== ITEM SEARCH STATE ====================
  bool _isSearchingItems = false;
  bool get isSearchingItems => _isSearchingItems;

  String _itemSearchQuery = '';
  String get itemSearchQuery => _itemSearchQuery;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _allCategory = [];
    _getAllCategory = [];
    _searchQuery = "";
    _selectedBranchId = null;
    _categoryItems = [];
    _isLoadingItems = false;
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _isSearchingItems = false;
    _itemSearchQuery = '';
    notifyListeners();
  }

  // ------------------- GET ALL (using api/Pos/categories?branchId=) -------------------

  Future<void> fetchAllCategory({required BuildContext context}) async {
    _isLoading = true;
    LoaderOverlay.show(context);
    _errorMessage = null;

    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.categories).get();
        final allItems = await db.select(db.items).get();
        // Build a count map: categoryId -> item count
        final countMap = <int, int>{};
        for (final item in allItems) {
          countMap[item.categoryId] = (countMap[item.categoryId] ?? 0) + 1;
        }
        _allCategory = rows
            .where((c) => c.categoryCode.toUpperCase() != 'ALL')
            .map((r) => PosCategory(
                  id: r.id,
                  categoryCode: r.categoryCode,
                  categoryName: r.categoryName,
                  itemCount: countMap[r.id] ?? 0,
                ))
            .toList();
      } else {
        final apiProvider = ApiProvider();
        String url = ApiEndpoint.posCategories;
        if (_selectedBranchId != null) {
          url += "?branchId=$_selectedBranchId";
        }
        final response = await apiProvider.get(
          url,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _allCategory = PosCategory.fromJsonList(response)
              .where((c) => c.categoryCode?.toUpperCase() != 'ALL')
              .toList();
        } else {
          _allCategory = [];
        }
      }

      // ✅ keep search applied after refresh
      if (_searchQuery.isEmpty) {
        _getAllCategory = List.from(_allCategory);
      } else {
        _applySearch(_searchQuery);
      }

      log("Category get count ---> ${_allCategory.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("Category get error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ------------------- FETCH CATEGORY ITEMS (api/Pos/categories/{id}/items) -------------------

  Future<void> fetchCategoryItems({
    required BuildContext context,
    required int categoryId,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (!loadMore) {
      _isLoadingItems = true;
      _categoryItems = [];
      _currentPage = 1;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final rows = await itemDao.getByCategory(categoryId);
        final items = rows.map((r) => Items(
              id: r.id,
              itemCode: r.itemCode,
              barcode: r.barcode,
              itemName: r.itemName,
              categoryId: r.categoryId,
              salesRate: r.salesRate,
              purchaseRate: r.purchaseRate,
              mrp: r.mrp,
              stock: r.stock,
              tax: r.tax,
              imageUrl: r.imageUrl,
              branchId: r.branchId,
              isActive: r.isActive,
              variantType: r.variantType.index,
              baseUnit: r.baseUnit,
              hasVariants: r.hasVariants,
            )).toList();
        if (loadMore) {
          _categoryItems.addAll(items);
        } else {
          _categoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
      } else {
        String url = "${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          url += "&branchId=$_selectedBranchId";
        }
        final response = await ApiProvider().get(
          url,
          requiresAuth: true,
        );

        if (response != null && response is Map<String, dynamic>) {
          final parsed = PosCategoryItemsResponse.fromJson(response);
          if (loadMore) {
            _categoryItems.addAll(parsed.data ?? []);
          } else {
            _categoryItems = parsed.data ?? [];
          }
          _currentPage = parsed.page ?? 1;
          _totalPages = parsed.totalPages ?? 1;
          _hasNextPage = parsed.hasNextPage ?? false;

          log('Fetched ${parsed.data?.length ?? 0} items for category $categoryId (page $page/$_totalPages)');
        } else {
          log('Failed to fetch category items: Invalid response');
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching category items: $e');
      log('StackTrace: $stackTrace');
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Load next page of category items
  Future<void> loadMoreCategoryItems({
    required BuildContext context,
    required int categoryId,
  }) async {
    if (!_hasNextPage || _isLoadingItems) return;

    if (_isSearchingItems && _itemSearchQuery.isNotEmpty) {
      await searchItems(
        context: context,
        query: _itemSearchQuery,
        page: _currentPage + 1,
        loadMore: true,
      );
    } else {
      await fetchCategoryItems(
        context: context,
        categoryId: categoryId,
        page: _currentPage + 1,
        loadMore: true,
      );
    }
  }

  // ------------------- SEARCH ITEMS (api/Pos/items/search) -------------------

  Future<void> searchItems({
    required BuildContext context,
    required String query,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (query.trim().isEmpty) {
      _isSearchingItems = false;
      _itemSearchQuery = '';
      return;
    }

    if (!loadMore) {
      _isLoadingItems = true;
      _categoryItems = [];
      _currentPage = 1;
      _isSearchingItems = true;
      _itemSearchQuery = query;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final rows = await itemDao.search(query);
        final items = rows.map((r) => Items(
              id: r.id,
              itemCode: r.itemCode,
              barcode: r.barcode,
              itemName: r.itemName,
              categoryId: r.categoryId,
              salesRate: r.salesRate,
              purchaseRate: r.purchaseRate,
              mrp: r.mrp,
              stock: r.stock,
              tax: r.tax,
              imageUrl: r.imageUrl,
              branchId: r.branchId,
              isActive: r.isActive,
              variantType: r.variantType.index,
              baseUnit: r.baseUnit,
              hasVariants: r.hasVariants,
            )).toList();
        if (loadMore) {
          _categoryItems.addAll(items);
        } else {
          _categoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
      } else {
        String url = "${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          url += "&branchId=$_selectedBranchId";
        }
        final response = await ApiProvider().get(
          url,
          requiresAuth: true,
        );

        if (response != null && response is Map<String, dynamic>) {
          final parsed = PosCategoryItemsResponse.fromJson(response);
          if (loadMore) {
            _categoryItems.addAll(parsed.data ?? []);
          } else {
            _categoryItems = parsed.data ?? [];
          }
          _currentPage = parsed.page ?? 1;
          _totalPages = parsed.totalPages ?? 1;
          _hasNextPage = parsed.hasNextPage ?? false;

          log('Search "$query" returned ${parsed.data?.length ?? 0} items (page $page/$_totalPages)');
        } else {
          log('Failed to search items: Invalid response');
        }
      }
    } catch (e, stackTrace) {
      log('Error searching items: $e');
      log('StackTrace: $stackTrace');
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Clear item search and reload category items
  Future<void> clearItemSearch({
    required BuildContext context,
    required int categoryId,
  }) async {
    _isSearchingItems = false;
    _itemSearchQuery = '';
    await fetchCategoryItems(context: context, categoryId: categoryId);
  }

  /// Silent reset for use in dispose() — does NOT call notifyListeners() or fetch
  void resetItemSearchOnDispose() {
    _isSearchingItems = false;
    _itemSearchQuery = '';
    _categoryItems = [];
  }

  // ------------------- SEARCH -------------------

  void searchCategory(String query) {
    _searchQuery = query.trim();
    _applySearch(_searchQuery);
    notifyListeners();
  }

  void _applySearch(String query) {
    if (query.isEmpty) {
      _getAllCategory = List.from(_allCategory);
      return;
    }

    final q = query.toLowerCase();
    _getAllCategory = _allCategory.where((cat) {
      final name = (cat.categoryName ?? "").toLowerCase();
      return name.contains(q);
    }).toList();
  }

  void clearSearch() {
    _searchQuery = "";
    _getAllCategory = List.from(_allCategory);
    notifyListeners();
  }

  /// Silent reset for use in dispose() — does NOT call notifyListeners()
  void resetSearchOnDispose() {
    _searchQuery = "";
    _getAllCategory = List.from(_allCategory);
  }

  // ------------------- ADD -------------------

  Future<void> addCategory({
    required BuildContext context,
    required String categoryName,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        notifyListeners();
        final categoryDao = CategoryDao(AppDatabase.instance);
        final existing = await categoryDao.getAll();
        final nextNum = existing.length + 1;
        final code = 'CAT${nextNum.toString().padLeft(2, '0')}';
        await categoryDao.insertCategory(CategoriesCompanion(
          categoryCode: Value(code),
          categoryName: Value(categoryName),
        ));
        _errorMessage = null;
      } catch (e) {
        _errorMessage = e.toString();
      } finally {
        _isLoading = false;
        notifyListeners();
        if (_errorMessage == null) {
          await fetchAllCategory(context: context);
        }
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/Category",
        body: {"categoryName": categoryName},
        requiresAuth: true,
      );

      log("Category created response ---> ${jsonEncode(response)}");

      // Check if response contains error field
      if (response is Map && response.containsKey('error')) {
        _errorMessage = response['error'];
        log("Category add error ---> $_errorMessage");
        return;
      }
    } on DioException catch (e) {
      if (e.response?.data is Map && e.response!.data.containsKey('error')) {
        _errorMessage = e.response!.data['error'];
      } else {
        _errorMessage = e.message ?? e.toString();
      }
      log("Category add error ---> $_errorMessage");
    } catch (e) {
      _errorMessage = e.toString();
      log("Category add error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------- UPDATE -------------------

  Future<void> updateCategory({
    required BuildContext context,
    required int id,
    required String categoryName,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        notifyListeners();
        final categoryDao = CategoryDao(AppDatabase.instance);
        await categoryDao.updateCategory(CategoriesCompanion(
          id: Value(id),
          categoryName: Value(categoryName),
        ));
        _errorMessage = null;
      } catch (e) {
        _errorMessage = e.toString();
      } finally {
        _isLoading = false;
        notifyListeners();
        if (_errorMessage == null) {
          await fetchAllCategory(context: context);
        }
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "/api/Category/$id",
        body: {"categoryName": categoryName},
        requiresAuth: true,
      );

      log("Category Update response ---> ${jsonEncode(response)}");
      // Check if response contains error field
      if (response is Map && response.containsKey('error')) {
        _errorMessage = response['error'];
        log("Category Update error ---> $_errorMessage");
        return;
      }
    } on DioException catch (e) {
      final responseData = e.response?.data;
      if (responseData is Map && responseData.containsKey('error')) {
        _errorMessage = responseData['error'];
      } else {
        _errorMessage = 'Failed to update category. Please try again.';
      }
      log("Category Update error ---> $_errorMessage");
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
      log("Category Update error ---> $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------- DELETE -------------------

  Future<bool> deleteCategory({
    required BuildContext context,
    required int id,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        LoaderOverlay.show(context);
        notifyListeners();
        final categoryDao = CategoryDao(AppDatabase.instance);
        await categoryDao.deleteCategory(id);
        _errorMessage = null;
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        await fetchAllCategory(context: context);
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.delete("/api/Category/$id", requiresAuth: true);

      // Check if response contains an error (e.g. 409 Conflict)
      if (response is Map && response.containsKey('error')) {
        _errorMessage = response['error'];
        log("Category delete error ---> $_errorMessage");
        return false;
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Category delete error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
