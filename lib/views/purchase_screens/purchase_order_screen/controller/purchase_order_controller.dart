import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart' hide ItemVariant;
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetAllVendors_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/model/GetAllPurchaseOrder_model.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllProduct_model.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

/// Cart item for purchase order with calculation logic matching purchase entry
class PurchaseOrderCartItem {
  final Items item;
  double quantity;
  double discount; // Discount percent (0-100)
  double? customPurchaseRate;
  double? customSaleRate;
  double? customMrp;
  int? variantId;
  double? multiplier;
  String? variantName;

  PurchaseOrderCartItem({
    required this.item,
    this.quantity = 1,
    this.discount = 0.0,
    this.customPurchaseRate,
    this.customSaleRate,
    this.customMrp,
    this.variantId,
    this.multiplier,
    this.variantName,
  });

  bool get isPurchaseInclusive => item.purchaseInclusive == true;
  bool get isSalesInclusive => item.salesInclusive == true;

  double get purchaseRate {
    if (customPurchaseRate != null && customPurchaseRate! > 0) {
      return customPurchaseRate!;
    }
    if (isPurchaseInclusive) {
      return (item.gstInPurchaseRate ?? item.purchaseRate ?? 0).toDouble();
    }
    return (item.purchaseRate ?? 0).toDouble();
  }

  double get saleRate {
    if (customSaleRate != null && customSaleRate! > 0) {
      return customSaleRate!;
    }
    if (isSalesInclusive) {
      return (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
    }
    return (item.salesRate ?? 0).toDouble();
  }

  double get mrp {
    if (customMrp != null && customMrp! > 0) {
      return customMrp!;
    }
    return (item.mrp ?? 0).toDouble();
  }

  double get taxRate => (item.tax ?? 0).toDouble();

  double get cost {
    if (isPurchaseInclusive && taxRate > 0) {
      return purchaseRate / (1 + taxRate / 100);
    }
    return purchaseRate;
  }

  double get costInc => cost * (1 + taxRate / 100);
  double get grossAmount => cost * quantity;
  double get discountAmount => grossAmount * (discount / 100);
  double get taxableAmount => grossAmount - discountAmount;
  double get taxAmount => taxableAmount * (taxRate / 100);
  double get totalPrice => taxableAmount + taxAmount;
}

class PurchaseOrderController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ==================== FETCH ORDERS ====================
  List<GetAllPurchaseOrder> _getAllPurchaseOrder = [];
  List<GetAllPurchaseOrder> get getAllPurchaseOrder => _getAllPurchaseOrder;

  // ==================== ORDER LIST PAGINATION ====================
  int _orderListPage = 1;
  int _orderListTotalPages = 1;
  int _orderListTotalCount = 0;
  bool _orderListHasNextPage = false;
  bool _isLoadingOrderList = false;
  bool _isSearchingOrderList = false;
  String _orderSearchQuery = '';

  int get orderListPage => _orderListPage;
  int get orderListTotalPages => _orderListTotalPages;
  int get orderListTotalCount => _orderListTotalCount;
  bool get orderListHasNextPage => _orderListHasNextPage;
  bool get isLoadingOrderList => _isLoadingOrderList;
  bool get isSearchingOrderList => _isSearchingOrderList;
  String get orderSearchQuery => _orderSearchQuery;

  Future<void> fetchAllPurchaseOrder({
    required BuildContext context,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseOrder = [];
    _orderListPage = 1;
    _orderListHasNextPage = false;
    _isSearchingOrderList = false;
    _orderSearchQuery = '';
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final allHeaders = await db.select(db.purchaseOrderHeaders).get();
        // Only show not-converted orders (matching online behaviour)
        final headers = allHeaders.where((h) => h.convertedToPurchaseId == null).toList();
        // Build vendor and branch lookup maps
        final allVendors = await VendorDao(db).getAll();
        final allBranches = await StoreDataDao(db).getAllBranches();
        final vendorMap = {for (final v in allVendors) v.id: v.vendorName};
        final branchMap = {for (final b in allBranches) b.id: b.branchName ?? ''};
        _getAllPurchaseOrder = headers.map((h) => GetAllPurchaseOrder(
              purchaseOrderId: h.purchaseOrderId,
              branchId: h.branchId,
              branchName: h.branchId != null ? branchMap[h.branchId] : null,
              vendorId: h.vendorId,
              vendorName: vendorMap[h.vendorId],
              orderNumber: h.orderNumber,
              orderDate: h.orderDate,
              subTotal: h.subTotal,
              taxAmount: h.taxAmount,
              discountAmount: h.discountAmount,
              grandTotal: h.grandTotal,
              paymentType: h.paymentType,
              taxType: h.taxType,
              remarks: h.remarks,
              createdDate: h.createdDate,
              convertedToPurchaseId: h.convertedToPurchaseId,
              isConverted: h.convertedToPurchaseId != null,
            )).toList();
        _orderListTotalCount = _getAllPurchaseOrder.length;
        _orderListPage = 1;
        _orderListTotalPages = 1;
        _orderListHasNextPage = false;
        log("Offline fetchAllPurchaseOrder count ---> ${_getAllPurchaseOrder.length}");
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/PurchaseOrder?page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseOrderListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseOrder = paginatedResponse.data;
      _orderListPage = paginatedResponse.page;
      _orderListTotalPages = paginatedResponse.totalPages;
      _orderListTotalCount = paginatedResponse.totalCount;
      _orderListHasNextPage = paginatedResponse.hasNextPage;

      log("fetchAllPurchaseOrder count ---> ${_getAllPurchaseOrder.length} / $_orderListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchAllPurchaseOrder error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== FILTER STATE ====================
  int? _filterVendorId;
  int? _filterBranchId;
  String? _filterOrderNumber;
  DateTime? _filterOrderDate;
  bool _isFilterActive = false;

  int? get filterVendorId => _filterVendorId;
  int? get filterBranchId => _filterBranchId;
  String? get filterOrderNumber => _filterOrderNumber;
  DateTime? get filterOrderDate => _filterOrderDate;
  bool get hasActiveFilters => _isFilterActive;

  /// Apply filters using server-side /api/PurchaseOrder/filter API
  Future<void> applyFilters({
    required BuildContext context,
    int? vendorId,
    int? branchId,
    String? orderNumber,
    DateTime? orderDate,
  }) async {
    if (OfflineManager.isOffline) return;
    _filterVendorId = vendorId;
    _filterBranchId = branchId;
    _filterOrderNumber = (orderNumber == null || orderNumber.trim().isEmpty)
        ? null
        : orderNumber.trim();
    _filterOrderDate = orderDate;
    _isFilterActive = true;

    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseOrder = [];
    _orderListPage = 1;
    _orderListHasNextPage = false;
    notifyListeners();

    try {
      final queryParams = <String, String>{};
      if (vendorId != null) queryParams['vendorId'] = vendorId.toString();
      if (branchId != null) queryParams['branchId'] = branchId.toString();
      if (_filterOrderNumber != null) queryParams['orderNumber'] = _filterOrderNumber!;
      if (orderDate != null) {
        queryParams['orderDate'] =
            '${orderDate.year}-${orderDate.month.toString().padLeft(2, '0')}-${orderDate.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = '1';
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/PurchaseOrder/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseOrderListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseOrder = paginatedResponse.data;
      _orderListPage = paginatedResponse.page;
      _orderListTotalPages = paginatedResponse.totalPages;
      _orderListTotalCount = paginatedResponse.totalCount;
      _orderListHasNextPage = paginatedResponse.hasNextPage;

      log('FilterPurchaseOrder count=${_getAllPurchaseOrder.length} / $_orderListTotalCount');
    } catch (e) {
      _errorMessage = e.toString();
      log('FilterPurchaseOrder error ---> $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more filtered purchase orders (next page)
  Future<void> loadMoreFilteredOrders({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    if (_isLoadingOrderList || !_orderListHasNextPage) return;

    _isLoadingOrderList = true;
    notifyListeners();

    try {
      final nextPage = _orderListPage + 1;
      final queryParams = <String, String>{};
      if (_filterVendorId != null) queryParams['vendorId'] = _filterVendorId.toString();
      if (_filterBranchId != null) queryParams['branchId'] = _filterBranchId.toString();
      if (_filterOrderNumber != null) queryParams['orderNumber'] = _filterOrderNumber!;
      if (_filterOrderDate != null) {
        queryParams['orderDate'] =
            '${_filterOrderDate!.year}-${_filterOrderDate!.month.toString().padLeft(2, '0')}-${_filterOrderDate!.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = nextPage.toString();
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/PurchaseOrder/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseOrderListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseOrder.addAll(paginatedResponse.data);
      _orderListPage = paginatedResponse.page;
      _orderListTotalPages = paginatedResponse.totalPages;
      _orderListTotalCount = paginatedResponse.totalCount;
      _orderListHasNextPage = paginatedResponse.hasNextPage;

      log('LoadMoreFilterOrder page=$nextPage, total=${_getAllPurchaseOrder.length}');
    } catch (e) {
      log('LoadMoreFilterOrder error ---> $e');
    } finally {
      _isLoadingOrderList = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _filterVendorId = null;
    _filterBranchId = null;
    _filterOrderNumber = null;
    _filterOrderDate = null;
    _isFilterActive = false;
    notifyListeners();
  }

  /// Load more purchase orders (next page)
  Future<void> loadMorePurchaseOrders({required BuildContext context}) async {
    if (_isLoadingOrderList || !_orderListHasNextPage) return;

    // Delegate to filter-specific loader when filters are active
    if (_isFilterActive) {
      return loadMoreFilteredOrders(context: context);
    }

    _isLoadingOrderList = true;
    notifyListeners();

    try {
      final nextPage = _orderListPage + 1;
      final apiProvider = ApiProvider();

      final String url;
      if (_isSearchingOrderList && _orderSearchQuery.isNotEmpty) {
        url = "/api/PurchaseOrder/search?search=${Uri.encodeComponent(_orderSearchQuery)}&page=$nextPage&pageSize=20";
      } else {
        url = "/api/PurchaseOrder?page=$nextPage&pageSize=20";
      }

      final response = await apiProvider.get(url, requiresAuth: true);

      final paginatedResponse = PurchaseOrderListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseOrder.addAll(paginatedResponse.data);
      _orderListPage = paginatedResponse.page;
      _orderListTotalPages = paginatedResponse.totalPages;
      _orderListTotalCount = paginatedResponse.totalCount;
      _orderListHasNextPage = paginatedResponse.hasNextPage;

      log("LoadMore PurchaseOrder page=$nextPage, total=${_getAllPurchaseOrder.length}");
    } catch (e) {
      log("LoadMore PurchaseOrder error ---> $e");
    } finally {
      _isLoadingOrderList = false;
      notifyListeners();
    }
  }

  /// Search purchase orders using server-side search API
  Future<void> searchPurchaseOrders({
    required BuildContext context,
    required String query,
  }) async {
    if (OfflineManager.isOffline) return;
    _isSearchingOrderList = true;
    _orderSearchQuery = query;
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseOrder = [];
    _orderListPage = 1;
    _orderListHasNextPage = false;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/PurchaseOrder/search?search=${Uri.encodeComponent(query)}&page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseOrderListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseOrder = paginatedResponse.data;
      _orderListPage = paginatedResponse.page;
      _orderListTotalPages = paginatedResponse.totalPages;
      _orderListTotalCount = paginatedResponse.totalCount;
      _orderListHasNextPage = paginatedResponse.hasNextPage;

      log("SearchPurchaseOrder query='$query' count=${_getAllPurchaseOrder.length} / $_orderListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("SearchPurchaseOrder error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear purchase order search and reload all entries
  Future<void> clearPurchaseOrderSearch({required BuildContext context}) async {
    _isSearchingOrderList = false;
    _orderSearchQuery = '';
    await fetchAllPurchaseOrder(context: context);
  }

  // ==================== VENDORS ====================
  List<GetAllVendor> _getAllVendor = [];
  List<GetAllVendor> get getAllVendor => _getAllVendor;

  Future<void> fetchAllVendor({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllVendor = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final vendorDao = VendorDao(AppDatabase.instance);
        final rows = await vendorDao.getAll();
        _getAllVendor = rows.map((r) => GetAllVendor(
              id: r.id,
              vendorCode: r.vendorCode,
              vendorName: r.vendorName,
              contactPerson: r.contactPerson,
              mobileNumber: r.mobileNumber,
              email: r.email,
              gstNumber: r.gstNumber,
              address: r.address,
              openingBalance: r.openingBalance,
              currentBalance: r.currentBalance,
              creditLimit: r.creditLimit,
              bankName: r.bankName,
              accountNumber: r.accountNumber,
              ifscCode: r.ifscCode,
              vendorType: r.vendorType,
            )).toList();
        log("PO Offline fetchAllVendor count ---> ${_getAllVendor.length}");
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Vendor", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getAllVendor = getAllVendorFromJson(jsonString);

      log("PO fetchAllVendor count ---> ${_getAllVendor.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("PO fetchAllVendor error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== CATEGORIES & ITEMS ====================
  List<CategoriesItemsResponseModel> _categories = [];
  List<CategoriesItemsResponseModel> get categories => _categories;

  Future<void> getCategoriesWithItems({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        ApiEndpoint.getCategoriesWithItems,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _categories = CategoriesItemsResponseModel.fromJsonList(response);
        log('PO Fetched ${_categories.length} categories with items');
        notifyListeners();
      } else {
        log('PO Failed to fetch categories with items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load categories');
        }
      }
    } catch (e, stackTrace) {
      log('PO Error fetching categories with items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== NEW POS CATEGORY APIs ====================

  List<PosCategory> _posCategories = [];
  List<PosCategory> get posCategories => _posCategories;

  List<Items> _posCategoryItems = [];
  List<Items> get posCategoryItems => _posCategoryItems;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  int _totalPages = 1;
  int get totalPages => _totalPages;

  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;

  int _selectedCategoryId = 0;
  int get selectedCategoryId => _selectedCategoryId;

  bool _isLoadingItems = false;
  bool get isLoadingItems => _isLoadingItems;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  /// Fetch POS categories from /api/Pos/categories
  Future<void> fetchPosCategories({required BuildContext context}) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.categories).get();
        // Count items per category from the items table
        final allItems = await db.select(db.items).get();
        final Map<int, int> itemCountByCategory = {};
        for (final item in allItems) {
          itemCountByCategory[item.categoryId] =
              (itemCountByCategory[item.categoryId] ?? 0) + 1;
        }
        final totalItemCount = allItems.length;
        _posCategories = rows.map((r) => PosCategory(
              id: r.id,
              categoryCode: r.categoryCode,
              categoryName: r.categoryName,
              itemCount: itemCountByCategory[r.id] ?? 0,
            )).toList();
        // Prepend an "All" virtual category with totalItemCount
        _posCategories.insert(
          0,
          PosCategory(
            id: 0,
            categoryCode: 'ALL',
            categoryName: 'All',
            itemCount: totalItemCount,
          ),
        );
        log('PO Offline fetchPosCategories count=${_posCategories.length} totalItems=$totalItemCount');
        return;
      }

      String categoriesUrl = ApiEndpoint.posCategories;
      if (_selectedBranchId != null) {
        categoriesUrl += "?branchId=$_selectedBranchId&type=purchase";
      }
      final response = await ApiProvider().get(
        categoriesUrl,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _posCategories = PosCategory.fromJsonList(response);
        log('PO Fetched ${_posCategories.length} POS categories');
      } else {
        log('PO Failed to fetch POS categories: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load categories');
        }
      }
    } catch (e, stackTrace) {
      log('PO Error fetching POS categories: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch items by category from /api/Pos/categories/{categoryId}/items
  Future<void> fetchCategoryItems({
    required BuildContext context,
    required int categoryId,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _selectedCategoryId = categoryId;
      _isSearching = false;
      _searchQuery = '';
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final itemDao = ItemDao(AppDatabase.instance);
        final db = AppDatabase.instance;
        final rows = await (categoryId == 0
            ? itemDao.getAll()
            : itemDao.getByCategory(categoryId));
        // Pre-fetch all variants and group by itemId for variant type 2 items
        final allDbVariants = await db.select(db.itemVariants).get();
        final variantsByItemId = <int, List<ItemVariant>>{};
        for (final v in allDbVariants) {
          variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
            id: v.id,
            itemId: v.itemId,
            name: v.name,
            multiplier: v.multiplier,
            price: v.price,
            mrp: v.mrp,
            saleRate: v.saleRate,
            purchaseRate: v.purchaseRate,
            tax: v.tax,
            stock: v.stock,
            barcode: v.barcode,
            gstInSalesRate: v.gstInSalesRate,
            gstInPurchaseRate: v.gstInPurchaseRate,
            sortOrder: v.sortOrder,
            isActive: v.isActive,
          ));
        }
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
              salesInclusive: r.salesInclusive,
              purchaseInclusive: r.purchaseInclusive,
              gstType: r.gstType,
              gstInPurchaseRate: r.gstInPurchaseRate ??
                  (r.purchaseInclusive
                      ? r.purchaseRate
                      : r.purchaseRate * (1 + r.tax / 100)),
              variants: (r.hasVariants == true && r.variantType.index == 2)
                  ? variantsByItemId[r.id]
                  : null,
            )).toList();
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('PO Offline fetchCategoryItems category=$categoryId count=${items.length}');
        return;
      }

      String url = "${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=$pageSize";
      if (_selectedBranchId != null) {
        url += "&branchId=$_selectedBranchId&type=purchase";
      }
      final response = await ApiProvider().get(
        url,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        if (loadMore) {
          _posCategoryItems.addAll(parsed.data ?? []);
        } else {
          _posCategoryItems = parsed.data ?? [];
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('PO Fetched ${parsed.data?.length ?? 0} items for category $categoryId (page $page/$_totalPages)');
      } else {
        log('PO Failed to fetch category items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load items');
        }
      }
    } catch (e, stackTrace) {
      log('PO Error fetching category items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Load next page of items for current category
  Future<void> loadMoreCategoryItems({required BuildContext context}) async {
    if (!_hasNextPage || _isLoadingItems) return;

    if (_isSearching && _searchQuery.isNotEmpty) {
      await searchItems(
        context: context,
        query: _searchQuery,
        page: _currentPage + 1,
        loadMore: true,
      );
    } else {
      await fetchCategoryItems(
        context: context,
        categoryId: _selectedCategoryId,
        page: _currentPage + 1,
        loadMore: true,
      );
    }
  }

  /// Search items from /api/Pos/items/search
  Future<void> searchItems({
    required BuildContext context,
    required String query,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (query.trim().isEmpty) {
      _isSearching = false;
      _searchQuery = '';
      await fetchCategoryItems(
        context: context,
        categoryId: _selectedCategoryId,
      );
      return;
    }

    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _isSearching = true;
      _searchQuery = query;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final itemDao = ItemDao(AppDatabase.instance);
        final db = AppDatabase.instance;
        final rows = await itemDao.search(query.trim());
        // Pre-fetch all variants and group by itemId for variant type 2 items
        final allDbVariants = await db.select(db.itemVariants).get();
        final variantsByItemId = <int, List<ItemVariant>>{};
        for (final v in allDbVariants) {
          variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
            id: v.id,
            itemId: v.itemId,
            name: v.name,
            multiplier: v.multiplier,
            price: v.price,
            mrp: v.mrp,
            saleRate: v.saleRate,
            purchaseRate: v.purchaseRate,
            tax: v.tax,
            stock: v.stock,
            barcode: v.barcode,
            gstInSalesRate: v.gstInSalesRate,
            gstInPurchaseRate: v.gstInPurchaseRate,
            sortOrder: v.sortOrder,
            isActive: v.isActive,
          ));
        }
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
              salesInclusive: r.salesInclusive,
              purchaseInclusive: r.purchaseInclusive,
              gstType: r.gstType,
              gstInPurchaseRate: r.gstInPurchaseRate ??
                  (r.purchaseInclusive
                      ? r.purchaseRate
                      : r.purchaseRate * (1 + r.tax / 100)),
              variants: (r.hasVariants == true && r.variantType.index == 2)
                  ? variantsByItemId[r.id]
                  : null,
            )).toList();
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('PO Offline searchItems "$query" count=${items.length}');
        return;
      }

      String searchUrl = "${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=$page&pageSize=$pageSize";
      if (_selectedBranchId != null) {
        searchUrl += "&branchId=$_selectedBranchId";
      }
      final response = await ApiProvider().get(
        searchUrl,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        if (loadMore) {
          _posCategoryItems.addAll(parsed.data ?? []);
        } else {
          _posCategoryItems = parsed.data ?? [];
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('PO Search "$query" returned ${parsed.data?.length ?? 0} items (page $page/$_totalPages)');
      } else {
        log('PO Failed to search items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to search items');
        }
      }
    } catch (e, stackTrace) {
      log('PO Error searching items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error searching items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  // ==================== CART FUNCTIONALITY ====================
  final Map<int, PurchaseOrderCartItem> _cart = {};
  Map<int, PurchaseOrderCartItem> get cart => _cart;

  bool _showRegionalName = false;
  bool get showRegionalName => _showRegionalName;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllPurchaseOrder = [];
    _orderListPage = 1;
    _orderListTotalPages = 1;
    _orderListTotalCount = 0;
    _orderListHasNextPage = false;
    _isLoadingOrderList = false;
    _isSearchingOrderList = false;
    _orderSearchQuery = '';
    _getAllVendor = [];
    _categories = [];
    _cart.clear();
    _showRegionalName = false;
    notifyListeners();
  }

  void toggleRegionalName() {
    _showRegionalName = !_showRegionalName;
    notifyListeners();
  }

  String getItemDisplayName(Items item) {
    if (item.switchToRegionalLanguage == true &&
        item.regionalName != null &&
        item.regionalName!.isNotEmpty) {
      return item.regionalName!;
    }
    return item.itemName?.capitalizeFirst() ?? 'Item';
  }

  int get totalItems => _cart.length;
  double get totalQuantity =>
      _cart.values.fold(0, (sum, item) => sum + item.quantity);

  double get simpleTotal =>
      _cart.values.fold(0.0, (sum, item) => sum + (item.costInc * item.quantity));

  double get totalGrossAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.grossAmount);

  double get totalDiscount =>
      _cart.values.fold(0, (sum, item) => sum + item.discountAmount);

  double get totalTaxableAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.taxableAmount);

  double get totalTax =>
      _cart.values.fold(0, (sum, item) => sum + item.taxAmount);

  double get totalAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.totalPrice);

  void addToCart(Items item, BuildContext context) {
    if (item.id == null) return;

    if (item.hasVariants == true &&
        item.variantType == 2 &&
        item.variants != null &&
        item.variants!.isNotEmpty) {
      return;
    }

    if (_cart.containsKey(item.id)) {
      _cart[item.id]!.quantity++;
    } else {
      _cart[item.id!] = PurchaseOrderCartItem(item: item, quantity: 1);
    }
    notifyListeners();
  }

  void addVariantToCart(Items item, ItemVariant variant, BuildContext context) {
    if (item.id == null || variant.id == null) return;

    final variantCartId = (item.id! * 10000) + variant.id!;

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity++;
    } else {
      final effectivePurchaseRate = variant.purchaseRate ?? item.purchaseRate;
      final effectiveMrp = variant.mrp ?? item.mrp;
      final effectiveTax = variant.tax ?? item.tax;
      final effectiveSaleRate =
          variant.saleRate ?? variant.price ?? item.salesRate;
      final effectiveGstInPurchaseRate =
          variant.purchaseRate ?? item.gstInPurchaseRate;
      final effectiveGstInSalesRate = variant.saleRate ??
          (item.salesInclusive == true
              ? (variant.price ?? item.gstInSalesRate)
              : ((variant.price ?? 0) * (1 + (effectiveTax ?? 0) / 100)));

      final variantItem = Items(
        id: item.id,
        itemCode: item.itemCode,
        barcode: variant.barcode ?? item.barcode,
        itemName: '${item.itemName} (${variant.name})',
        regionalName: item.regionalName != null
            ? '${item.regionalName} (${variant.name})'
            : null,
        itemClass: item.itemClass,
        stock: variant.stock?.toDouble(),
        salesRate: effectiveSaleRate,
        purchaseRate: effectivePurchaseRate,
        mrp: effectiveMrp,
        tax: effectiveTax,
        imageUrl: item.imageUrl,
        branchId: item.branchId,
        gstType: item.gstType,
        gstInPurchaseRate: effectiveGstInPurchaseRate,
        gstInSalesRate: effectiveGstInSalesRate,
        salesInclusive: item.salesInclusive,
        purchaseInclusive: item.purchaseInclusive,
        costValue: item.costValue,
        saleValue: effectiveSaleRate,
        switchToRegionalLanguage: item.switchToRegionalLanguage,
        negativeStockEntry: item.negativeStockEntry,
        variantType: item.variantType,
        baseUnit: item.baseUnit,
        hasVariants: false,
        variants: null,
      );

      _cart[variantCartId] = PurchaseOrderCartItem(
        item: variantItem,
        quantity: 1,
        variantId: variant.id,
        multiplier: variant.multiplier?.toDouble(),
        variantName: variant.name,
      );
    }
    notifyListeners();
  }

  void setVariantItemQuantity(
    Items item,
    ItemVariant variant,
    double quantity,
    BuildContext context,
  ) {
    if (item.id == null || variant.id == null) return;

    final variantCartId = (item.id! * 10000) + variant.id!;

    if (quantity <= 0) {
      _cart.remove(variantCartId);
      notifyListeners();
      return;
    }

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity = quantity;
    } else {
      final effectivePurchaseRate = variant.purchaseRate ?? item.purchaseRate;
      final effectiveMrp = variant.mrp ?? item.mrp;
      final effectiveTax = variant.tax ?? item.tax;
      final effectiveSaleRate =
          variant.saleRate ?? variant.price ?? item.salesRate;
      final effectiveGstInPurchaseRate =
          variant.purchaseRate ?? item.gstInPurchaseRate;
      final effectiveGstInSalesRate = variant.saleRate ??
          (item.salesInclusive == true
              ? (variant.price ?? item.gstInSalesRate)
              : ((variant.price ?? 0) * (1 + (effectiveTax ?? 0) / 100)));

      final variantItem = Items(
        id: item.id,
        itemCode: item.itemCode,
        barcode: variant.barcode ?? item.barcode,
        itemName: '${item.itemName} (${variant.name})',
        regionalName: item.regionalName != null
            ? '${item.regionalName} (${variant.name})'
            : null,
        itemClass: item.itemClass,
        stock: variant.stock?.toDouble(),
        salesRate: effectiveSaleRate,
        purchaseRate: effectivePurchaseRate,
        mrp: effectiveMrp,
        tax: effectiveTax,
        imageUrl: item.imageUrl,
        branchId: item.branchId,
        gstType: item.gstType,
        gstInPurchaseRate: effectiveGstInPurchaseRate,
        gstInSalesRate: effectiveGstInSalesRate,
        salesInclusive: item.salesInclusive,
        purchaseInclusive: item.purchaseInclusive,
        costValue: item.costValue,
        saleValue: effectiveSaleRate,
        switchToRegionalLanguage: item.switchToRegionalLanguage,
        negativeStockEntry: item.negativeStockEntry,
        variantType: item.variantType,
        baseUnit: item.baseUnit,
        hasVariants: false,
        variants: null,
      );

      _cart[variantCartId] = PurchaseOrderCartItem(
        item: variantItem,
        quantity: quantity,
        variantId: variant.id,
        multiplier: variant.multiplier?.toDouble(),
        variantName: variant.name,
      );
    }
    notifyListeners();
  }

  void removeFromCart(int? itemId) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (_cart[itemId]!.quantity > 1) {
      _cart[itemId]!.quantity--;
    } else {
      _cart.remove(itemId);
    }
    notifyListeners();
  }

  void deleteFromCart(int? itemId) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    _cart.remove(itemId);
    notifyListeners();
  }

  double getItemQuantity(int? itemId) {
    if (itemId == null) return 0;
    return _cart[itemId]?.quantity ?? 0;
  }

  void setItemQuantity(int? itemId, double quantity) {
    if (itemId == null) return;
    if (quantity <= 0) {
      _cart.remove(itemId);
      notifyListeners();
      return;
    }
    if (_cart.containsKey(itemId)) {
      _cart[itemId]!.quantity = quantity;
    }
    notifyListeners();
  }

  void updateDiscount(int? itemId, double discount) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    if (discount < 0) {
      NotifySnackBar.show('Discount cannot be negative');
      return;
    }
    if (discount > 100) {
      NotifySnackBar.show('Discount cannot exceed 100%');
      return;
    }
    _cart[itemId]!.discount = discount;
    notifyListeners();
  }

  void updatePurchaseRate(int? itemId, double newRate) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    if (newRate < 0) {
      NotifySnackBar.show('Rate cannot be negative');
      return;
    }
    _cart[itemId]!.customPurchaseRate = newRate;
    notifyListeners();
  }

  void updateSaleRate(int? itemId, double newRate) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    if (newRate < 0) {
      NotifySnackBar.show('Rate cannot be negative');
      return;
    }
    _cart[itemId]!.customSaleRate = newRate;
    notifyListeners();
  }

  void updateMrp(int? itemId, double newMrp) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    if (newMrp < 0) {
      NotifySnackBar.show('MRP cannot be negative');
      return;
    }
    _cart[itemId]!.customMrp = newMrp;
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // ==================== GET PURCHASE ORDER BY ID ====================

  Map<String, dynamic>? _purchaseOrderDetail;
  Map<String, dynamic>? get purchaseOrderDetail => _purchaseOrderDetail;

  Future<Map<String, dynamic>?> getPurchaseOrderById({
    required BuildContext context,
    required int orderId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final list = await (db.select(db.purchaseOrderHeaders)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .get();
        if (list.isEmpty) return null;
        final h = list.first;
        final items = await (db.select(db.purchaseOrderItems)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .get();
        // Lookup maps for vendor, branch, and item master
        final allVendors = await VendorDao(db).getAll();
        final allBranches = await StoreDataDao(db).getAllBranches();
        final allDbItems = await ItemDao(db).getAll();
        final vendorMap = {for (final v in allVendors) v.id: v};
        final branchMap = {for (final b in allBranches) b.id: b};
        final itemMap = {for (final i in allDbItems) i.id: i};
        final vendor = vendorMap[h.vendorId];
        final branch = h.branchId != null ? branchMap[h.branchId] : null;
        final result = <String, dynamic>{
          'purchaseOrderId': h.purchaseOrderId,
          'branchId': h.branchId,
          'branchName': branch?.branchName,
          'vendorId': h.vendorId,
          'vendorName': vendor?.vendorName,
          'vendorCode': vendor?.vendorCode,
          'orderNumber': h.orderNumber,
          'orderDate': h.orderDate.toIso8601String(),
          'subTotal': h.subTotal,
          'taxAmount': h.taxAmount,
          'discountAmount': h.discountAmount,
          'grandTotal': h.grandTotal,
          'paymentType': h.paymentType,
          'taxType': h.taxType,
          'remarks': h.remarks,
          'convertedToPurchaseId': h.convertedToPurchaseId,
          'isConverted': h.convertedToPurchaseId != null,
          'purchaseOrderItems': items.map((i) {
                final dbItem = itemMap[i.itemId];
                return {
                  'purchaseOrderItemId': i.purchaseOrderItemId,
                  'itemId': i.itemId,
                  'itemName': dbItem?.itemName,
                  'itemCode': dbItem?.itemCode,
                  'itemImageUrl': dbItem?.imageUrl,
                  'quantity': i.quantity,
                  'rate': i.rate,
                  'saleRate': i.saleRate,
                  'mrp': i.mrp,
                  'cost': i.cost,
                  'costInc': i.costInc,
                  'gross': i.gross,
                  'discountPercent': i.discountPercent,
                  'discountAmount': i.discountAmount,
                  'taxPercent': dbItem?.tax ?? i.taxPercent,
                  'taxAmount': i.taxAmount,
                  'lineTotal': i.lineTotal,
                  'saleTaxInclusive': dbItem?.salesInclusive ?? i.saleTaxInclusive,
                  'purchaseTaxInclusive': dbItem?.purchaseInclusive ?? i.purchaseTaxInclusive,
                  'variantId': i.variantId,
                  'variantName': i.variantName,
                  'multiplier': i.multiplier,
                };
              }).toList(),
        };
        _purchaseOrderDetail = result;
        return result;
      } catch (e) {
        log("Offline getPurchaseOrderById error ---> $e");
        return null;
      }
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "${ApiEndpoint.purchaseOrder}/$orderId",
        requiresAuth: true,
      );

      log("Purchase Order detail response ---> ${jsonEncode(response)}");

      if (response != null && response is Map<String, dynamic>) {
        _purchaseOrderDetail = response;
        return response;
      }
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      log("Get Purchase Order error ---> $_errorMessage");
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== ADD PURCHASE ORDER (NEW API) ====================

  Future<int?> addPurchaseOrder({
    required BuildContext context,
    required int branchId,
    required int vendorId,
    required DateTime orderDate,
    required num subTotal,
    required num taxAmount,
    required num discountAmount,
    required num grandTotal,
    required String remarks,
    required List<Map<String, dynamic>> purchaseOrderItems,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final existing = await db.select(db.purchaseOrderHeaders).get();
        final now = DateTime.now();
        final datePart = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
        final seq = (existing.length + 1).toString().padLeft(4, '0');
        final orderNumber = 'PO-$datePart-$seq';
        final headerId = await db.into(db.purchaseOrderHeaders).insert(
              PurchaseOrderHeadersCompanion(
                branchId: Value(branchId),
                vendorId: Value(vendorId),
                orderNumber: Value(orderNumber),
                orderDate: Value(orderDate),
                subTotal: Value(subTotal.toDouble()),
                taxAmount: Value(taxAmount.toDouble()),
                discountAmount: Value(discountAmount.toDouble()),
                grandTotal: Value(grandTotal.toDouble()),
                remarks: Value(remarks.isEmpty ? null : remarks),
                createdDate: Value(now),
              ),
            );
        final itemCompanions = purchaseOrderItems.map((item) {
          final qty = (item['quantity'] as num?)?.toDouble() ?? 1.0;
          final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
          final saleRate = (item['saleRate'] as num?)?.toDouble() ?? 0.0;
          final mrp = (item['mrp'] as num?)?.toDouble() ?? 0.0;
          final discPct = (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
          final taxPct = (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
          final isPurchaseInclusive = item['purchaseTaxInclusive'] as bool? ?? false;
          final cost = (isPurchaseInclusive && taxPct > 0)
              ? rate / (1 + taxPct / 100)
              : rate;
          final gross = cost * qty;
          final discAmt = gross * (discPct / 100);
          final taxable = gross - discAmt;
          final txAmt = taxable * (taxPct / 100);
          final lineTotal = taxable + txAmt;
          return PurchaseOrderItemsCompanion(
            purchaseOrderId: Value(headerId),
            itemId: Value((item['itemId'] as num).toInt()),
            quantity: Value(qty),
            rate: Value(rate),
            saleRate: Value(saleRate),
            mrp: Value(mrp),
            cost: Value(cost),
            costInc: Value(cost * (1 + taxPct / 100)),
            gross: Value(gross),
            taxPercent: Value(taxPct),
            taxAmount: Value(txAmt),
            discountPercent: Value(discPct),
            discountAmount: Value(discAmt),
            lineTotal: Value(lineTotal),
            saleTaxInclusive: Value(item['saleTaxInclusive'] as bool? ?? false),
            purchaseTaxInclusive: Value(item['purchaseTaxInclusive'] as bool? ?? false),
            variantId: Value(item['variantId'] as int?),
            multiplier: Value((item['multiplier'] as num?)?.toDouble() ?? 1.0),
            variantName: Value(item['variantName'] as String?),
          );
        }).toList();
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.purchaseOrderItems, itemCompanions);
        });
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseOrder(context: context);
        log("Offline purchase order created id=$headerId orderNumber=$orderNumber");
        return headerId;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline purchase order add error ---> $_errorMessage");
        return null;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      final apiItems = purchaseOrderItems.map((item) {
        final Map<String, dynamic> apiItem = {
          'itemId': item['itemId'],
          'quantity': item['quantity'],
          'rate': item['rate'],
          'saleRate': item['saleRate'] ?? 0,
          'mrp': item['mrp'] ?? 0,
          'discountPercent': item['discountPercent'] ?? 0,
          'saleTaxInclusive': item['saleTaxInclusive'] ?? true,
          'purchaseTaxInclusive': item['purchaseTaxInclusive'] ?? true,
        };

        if (item['variantId'] != null) {
          apiItem['variantId'] = item['variantId'];
        }
        if (item['multiplier'] != null) {
          apiItem['multiplier'] = item['multiplier'];
        }
        if (item['variantName'] != null) {
          apiItem['variantName'] = item['variantName'];
        }

        return apiItem;
      }).toList();

      final response = await apiProvider.post(
        "/api/PurchaseOrder",
        body: {
          "branchId": branchId,
          "vendorId": vendorId,
          "orderDate": orderDate.toIso8601String(),
          "subTotal": subTotal,
          "taxAmount": taxAmount,
          "discountAmount": discountAmount,
          "grandTotal": grandTotal,
          "remarks": remarks,
          "purchaseOrderItems": apiItems,
        },
        requiresAuth: true,
      );

      log("Purchase Order created response ---> ${jsonEncode(response)}");

      int? orderId;
      if (response != null && response['purchaseOrderId'] != null) {
        orderId = response['purchaseOrderId'];
      }

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseOrder(context: context);
      return orderId;
    } catch (e) {
      _errorMessage = e.toString();
      log("Purchase Order entry error ---> $_errorMessage");
      return null;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== DELETE PURCHASE ORDER ====================

  Future<bool> deletePurchaseOrder({
    required BuildContext context,
    required int orderId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        await (db.delete(db.purchaseOrderItems)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .go();
        await (db.delete(db.purchaseOrderHeaders)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .go();
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseOrder(context: context);
        log("Offline deleted purchase order id=$orderId");
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline delete purchase order error ---> $_errorMessage");
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      await apiProvider.delete(
        "${ApiEndpoint.purchaseOrder}/$orderId",
        requiresAuth: true,
      );

      log("Deleted purchase order id=$orderId");

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseOrder(context: context);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Delete purchase order error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== DELETE PURCHASE ORDER ITEM ====================

  Future<bool> deletePurchaseOrderItem({
    required BuildContext context,
    required int purchaseOrderItemId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        await (db.delete(db.purchaseOrderItems)
              ..where((t) => t.purchaseOrderItemId.equals(purchaseOrderItemId)))
            .go();
        log("Offline deleted purchase order item id=$purchaseOrderItemId");
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline delete purchase order item error ---> $_errorMessage");
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      await apiProvider.delete(
        "${ApiEndpoint.purchaseOrder}/item/$purchaseOrderItemId",
        requiresAuth: true,
      );

      log("Deleted purchase order item id=$purchaseOrderItemId");
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Delete purchase order item error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== UPDATE PURCHASE ORDER ====================

  Future<bool> updatePurchaseOrder({
    required BuildContext context,
    required int orderId,
    required Map<String, dynamic> body,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        await (db.update(db.purchaseOrderHeaders)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .write(PurchaseOrderHeadersCompanion(
          vendorId: body['vendorId'] != null ? Value((body['vendorId'] as num).toInt()) : const Value.absent(),
          orderDate: body['orderDate'] != null ? Value(DateTime.parse(body['orderDate'])) : const Value.absent(),
          subTotal: body['subTotal'] != null ? Value((body['subTotal'] as num).toDouble()) : const Value.absent(),
          taxAmount: body['taxAmount'] != null ? Value((body['taxAmount'] as num).toDouble()) : const Value.absent(),
          discountAmount: body['discountAmount'] != null ? Value((body['discountAmount'] as num).toDouble()) : const Value.absent(),
          grandTotal: body['grandTotal'] != null ? Value((body['grandTotal'] as num).toDouble()) : const Value.absent(),
          remarks: body['remarks'] != null ? Value(body['remarks'] as String?) : const Value.absent(),
        ));
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseOrder(context: context);
        log("Offline updated purchase order id=$orderId");
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline update purchase order error ---> $_errorMessage");
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "${ApiEndpoint.purchaseOrder}/$orderId",
        body: body,
        requiresAuth: true,
      );

      log("Update Purchase Order response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseOrder(context: context);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Update Purchase Order error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== CONVERT TO PURCHASE ====================

  Future<bool> convertToPurchase({
    required BuildContext context,
    required int orderId,
    required Map<String, dynamic> body,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        // Load the order and its items
        final orderList = await (db.select(db.purchaseOrderHeaders)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .get();
        if (orderList.isEmpty) throw Exception('Purchase order not found');
        final order = orderList.first;
        final orderItems = await (db.select(db.purchaseOrderItems)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .get();
        // Create a purchase header from the order
        final allPurchaseHeaders = await db.select(db.purchaseHeaders).get();
        final seq = (allPurchaseHeaders.length + 1).toString();
        final invoiceNumber = 'INO$seq';
        final now = DateTime.now();
        final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final seqLetter = String.fromCharCode('A'.codeUnitAt(0) + (allPurchaseHeaders.length % 26));
        final autoBatchNo = 'BATCH-$dateStr-$seqLetter';
        final headerId = await db.into(db.purchaseHeaders).insert(
              PurchaseHeadersCompanion(
                branchId: Value(order.branchId),
                vendorId: Value(order.vendorId),
                invoiceNumber: Value(invoiceNumber),
                invoiceDate: Value(now),
                subTotal: Value(order.subTotal),
                taxAmount: Value(order.taxAmount),
                discountAmount: Value(order.discountAmount),
                grandTotal: Value(order.grandTotal),
                returnedQuantityTotal: const Value(0.0),
                paymentType: Value(order.paymentType ?? 'Cash'),
                taxType: Value(order.taxType ?? 'GST'),
                remarks: Value(order.remarks),
                createdDate: Value(now),
                updatedAt: Value(now),
              ),
            );
        // Insert purchase items from order items
        final purchaseItemCompanions = orderItems.map((oi) => PurchaseItemsCompanion(
              purchaseId: Value(headerId),
              itemId: Value(oi.itemId),
              quantity: Value(oi.quantity),
              rate: Value(oi.rate),
              saleRate: Value(oi.saleRate),
              mrp: Value(oi.mrp),
              cost: Value(oi.cost),
              costInc: Value(oi.costInc),
              gross: Value(oi.gross),
              taxPercent: Value(oi.taxPercent),
              taxAmount: Value(oi.taxAmount),
              discountPercent: Value(oi.discountPercent),
              discountAmount: Value(oi.discountAmount),
              lineTotal: Value(oi.lineTotal),
              batchNo: Value(autoBatchNo),
              saleTaxInclusive: Value(oi.saleTaxInclusive),
              purchaseTaxInclusive: Value(oi.purchaseTaxInclusive),
              variantId: Value(oi.variantId),
              multiplier: Value(oi.multiplier),
            )).toList();
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.purchaseItems, purchaseItemCompanions);
        });
        // Mark the order as converted
        await (db.update(db.purchaseOrderHeaders)
              ..where((t) => t.purchaseOrderId.equals(orderId)))
            .write(PurchaseOrderHeadersCompanion(
          convertedToPurchaseId: Value(headerId),
        ));
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseOrder(context: context);
        log("Offline convertToPurchase orderId=$orderId -> purchaseId=$headerId invoice=$invoiceNumber");
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline convertToPurchase error ---> $_errorMessage");
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "${ApiEndpoint.purchaseOrder}/$orderId/convert-to-purchase",
        body: body,
        requiresAuth: true,
      );

      log("Convert to Purchase response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseOrder(context: context);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Convert to Purchase error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
