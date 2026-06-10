import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/quotation_dao.dart';
import 'package:accounting_flutter/model/request_model/quatation_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/quatation_model/get_quatation_response_model.dart' hide Items;
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/quatation_model/get_quatation_response_model.dart' as q_model;
import 'package:accounting_flutter/views/sales_screens/quatation_screen/model/quotation_filter_params.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/model/paginated_quotation_response.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart' as category_data;
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class QuotationItem {
  int? productId;
  String? productName;
  int? variantId;
  String? variantName;
  int quantity;
  double rate;           // Base rate (salesRate)
  double gstInSalesRate; // Rate with GST included
  double tax;            // Tax percentage
  double taxAmount;      // Calculated tax amount
  double totalAmount;
  bool salesInclusive;   // Whether rate is inclusive of tax

  QuotationItem({
    this.productId,
    this.productName,
    this.variantId,
    this.variantName,
    this.quantity = 1,
    this.rate = 0.0,
    this.gstInSalesRate = 0.0,
    this.tax = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.salesInclusive = false,
  });
}

class QuotationCartItem {
  int cartId;
  int itemId;
  String itemName;
  int? variantId;
  String? variantName;
  double quantity;
  double rate;
  double gstInSalesRate;
  double tax;
  double taxAmount;
  double totalAmount;
  bool salesInclusive;
  String? imageUrl;
  double? multiplier;
  bool serialNumberAvailable;
  List<String> availableSerialNumbers;
  List<String> selectedSerialNumbers;

  QuotationCartItem({
    required this.cartId,
    required this.itemId,
    required this.itemName,
    this.variantId,
    this.variantName,
    this.quantity = 1,
    this.rate = 0.0,
    this.gstInSalesRate = 0.0,
    this.tax = 0.0,
    this.taxAmount = 0.0,
    this.totalAmount = 0.0,
    this.salesInclusive = false,
    this.imageUrl,
    this.multiplier,
    this.serialNumberAvailable = false,
    this.availableSerialNumbers = const [],
    this.selectedSerialNumbers = const [],
  });
}

class QuatationController extends ChangeNotifier {
  /// True when the device should use local DB (offline plan OR no connectivity)
  bool get _useLocalDb => OfflineManager.isOffline || !ConnectivityService().isConnected;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isDetailLoading = false;
  bool get isDetailLoading => _isDetailLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Get Quotations List
  List<GetQuatationResponseModel> _allQuotations = [];
  List<GetQuatationResponseModel> get allQuotations => _allQuotations;

  // Separate lists for open and converted (server-side filtered)
  List<GetQuatationResponseModel> _openQuotations = [];
  List<GetQuatationResponseModel> get openQuotations => _openQuotations;

  List<GetQuatationResponseModel> _convertedQuotations = [];
  List<GetQuatationResponseModel> get convertedQuotations => _convertedQuotations;

  // Pagination state for open tab
  int _openCurrentPage = 1;
  bool _openHasNextPage = false;
  bool _isLoadingMoreOpen = false;
  bool get isLoadingMoreOpen => _isLoadingMoreOpen;
  bool get openHasNextPage => _openHasNextPage;
  int _openTotalCount = 0;
  int get openTotalCount => _openTotalCount;

  // Pagination state for converted tab
  int _convertedCurrentPage = 1;
  bool _convertedHasNextPage = false;
  bool _isLoadingMoreConverted = false;
  bool get isLoadingMoreConverted => _isLoadingMoreConverted;
  bool get convertedHasNextPage => _convertedHasNextPage;
  int _convertedTotalCount = 0;
  int get convertedTotalCount => _convertedTotalCount;

  // Search functionality
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  QuotationFilterParams _filters = const QuotationFilterParams();
  QuotationFilterParams get filters => _filters;

  // Server-side date filters
  DateTime? _filterFromDate;
  DateTime? get filterFromDate => _filterFromDate;

  DateTime? _filterToDate;
  DateTime? get filterToDate => _filterToDate;

  bool get hasActiveFilters => !_filters.isEmpty;

  List<GetQuatationResponseModel> get filteredQuotations {
    // With server-side pagination, we combine both lists for backward compat
    final combined = [..._openQuotations, ..._convertedQuotations];
    if (_filters.isEmpty) {
      return combined;
    }

    final filterCustomerLower = _filters.customerName.trim().toLowerCase();

    DateTime? fromDate;
    DateTime? toDate;
    if (_filters.fromDate != null) {
      fromDate = DateTime(
        _filters.fromDate!.year,
        _filters.fromDate!.month,
        _filters.fromDate!.day,
      );
    }
    if (_filters.toDate != null) {
      toDate = DateTime(
        _filters.toDate!.year,
        _filters.toDate!.month,
        _filters.toDate!.day,
      );
    }
    if (fromDate != null && toDate != null && fromDate.isAfter(toDate)) {
      final tmp = fromDate;
      fromDate = toDate;
      toDate = tmp;
    }

    return combined.where((quotation) {
      if (filterCustomerLower.isNotEmpty) {
        final customerName = quotation.customerName?.toLowerCase() ?? '';
        if (!customerName.contains(filterCustomerLower)) return false;
      }

      if (fromDate != null || toDate != null) {
        final dateStr = quotation.quotationDate;
        if (dateStr == null || dateStr.isEmpty) return false;

        DateTime parsed;
        try {
          parsed = DateTime.parse(dateStr);
        } catch (_) {
          return false;
        }

        final qDate = DateTime(parsed.year, parsed.month, parsed.day);
        if (fromDate != null && qDate.isBefore(fromDate)) return false;
        if (toDate != null && qDate.isAfter(toDate)) return false;
      }

      return true;
    }).toList();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// Triggers a fresh fetch with the current search query from the API
  Future<void> searchQuotations({required BuildContext context}) async {
    await getAllQuotations(context: context);
  }

  void applyFilters(QuotationFilterParams params, {required BuildContext context}) {
    _filters = params;
    _filterFromDate = params.fromDate;
    _filterToDate = params.toDate;
    notifyListeners();
    getAllQuotations(context: context);
  }

  void clearFilters({required BuildContext context}) {
    _filters = const QuotationFilterParams();
    _filterFromDate = null;
    _filterToDate = null;
    notifyListeners();
    getAllQuotations(context: context);
  }

  // Quotation Detail
  GetQuatationResponseModel? _quotationDetail;
  GetQuatationResponseModel? get quotationDetail => _quotationDetail;

  String? _selectedCustomer;
  String? get selectedCustomer => _selectedCustomer;

  int? _selectedCustomerId;
  int? get selectedCustomerId => _selectedCustomerId;

  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  int? _convertQuotationId;
  int? get convertQuotationId => _convertQuotationId;

  DateTime _quotationDate = DateTime.now();
  DateTime get quotationDate => _quotationDate;

  String _remarks = '';
  String get remarks => _remarks;

  List<QuotationItem> _quotationItems = [];
  List<QuotationItem> get quotationItems => _quotationItems;

  double _totalQuotationAmount = 0.0;
  double get totalQuotationAmount => _totalQuotationAmount;

  Map<int, TextEditingController> quantityControllers = {};
  Map<int, TextEditingController> rateControllers = {};
  Map<int, TextEditingController> taxControllers = {};

  // ===== CATEGORY BROWSING STATE =====
  List<category_data.CategoriesItemsResponseModel> _categories = [];
  List<category_data.CategoriesItemsResponseModel> get categories => _categories;

  int _selectedCategoryIndex = 0;
  int get selectedCategoryIndex => _selectedCategoryIndex;

  String _itemSearchQuery = '';
  String get itemSearchQuery => _itemSearchQuery;

  bool _isCategoryLoading = false;
  bool get isCategoryLoading => _isCategoryLoading;

  // ===== POS PAGINATION STATE =====
  List<PosCategory> _posCategories = [];
  List<PosCategory> get posCategories => _posCategories;

  List<category_data.Items> _posCategoryItems = [];
  List<category_data.Items> get posCategoryItems => _posCategoryItems;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  int _totalPages = 1;
  int get totalPages => _totalPages;

  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;

  int _selectedPosCategoryId = 0;
  int get selectedPosCategoryId => _selectedPosCategoryId;

  bool _isLoadingItems = false;
  bool get isLoadingItems => _isLoadingItems;

  bool _isSearchingApi = false;
  bool get isSearchingApi => _isSearchingApi;

  String _apiSearchQuery = '';
  String get apiSearchQuery => _apiSearchQuery;

  // ===== CART-BASED QUOTATION ITEMS =====
  final Map<int, QuotationCartItem> _quotationCart = {};
  Map<int, QuotationCartItem> get quotationCart => _quotationCart;

  int get totalCartItems => _quotationCart.length;
  double get totalCartQuantity =>
      _quotationCart.values.fold(0.0, (sum, item) => sum + item.quantity);

  void resetData() {
    _isLoading = false;
    _isDetailLoading = false;
    _errorMessage = null;
    _allQuotations = [];
    _openQuotations = [];
    _convertedQuotations = [];
    _openCurrentPage = 1;
    _openHasNextPage = false;
    _isLoadingMoreOpen = false;
    _convertedCurrentPage = 1;
    _convertedHasNextPage = false;
    _isLoadingMoreConverted = false;
    _openTotalCount = 0;
    _convertedTotalCount = 0;
    _searchQuery = '';
    _quotationDate = DateTime.now();
    _remarks = '';
    _quotationItems = [];
    _totalQuotationAmount = 0.0;
    _categories = [];
    _selectedCategoryIndex = 0;
    _itemSearchQuery = '';
    _isCategoryLoading = false;
    _quotationCart.clear();
    notifyListeners();
  }

  void setSelectedCustomer(String? customer, {int? customerId}) {
    _selectedCustomer = customer;
    _selectedCustomerId = customerId;
    notifyListeners();
  }

  void setSelectedBranch(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  void setQuotationDate(DateTime date) {
    _quotationDate = date;
    notifyListeners();
  }

  void setRemarks(String remarks) {
    _remarks = remarks;
    notifyListeners();
  }

  void addNewQuotationItem() {
    final index = _quotationItems.length;
    _quotationItems.add(QuotationItem(quantity: 1));
    quantityControllers[index] = TextEditingController(text: '1');
    notifyListeners();
  }

  void removeQuotationItem(int index) {
    quantityControllers[index]?.dispose();
    rateControllers[index]?.dispose();
    taxControllers[index]?.dispose();
    quantityControllers.remove(index);
    rateControllers.remove(index);
    taxControllers.remove(index);
    _quotationItems.removeAt(index);
    calculateTotal();
    notifyListeners();
  }

  void updateQuotationItem(int index, {
    int? productId,
    String? productName,
    int? variantId,
    String? variantName,
    int? quantity,
    double? rate,
    double? gstInSalesRate,
    double? tax,
    bool? salesInclusive,
  }) {
    if (index < _quotationItems.length) {
      final item = _quotationItems[index];
      if (productId != null) item.productId = productId;
      if (productName != null) item.productName = productName;
      if (variantId != null) item.variantId = variantId;
      if (variantName != null) item.variantName = variantName;
      if (quantity != null) item.quantity = quantity;
      if (rate != null) item.rate = rate;
      if (gstInSalesRate != null) item.gstInSalesRate = gstInSalesRate;
      if (tax != null) item.tax = tax;
      if (salesInclusive != null) item.salesInclusive = salesInclusive;
      calculateTotal();
      notifyListeners();
    }
  }

  void calculateTotal() {
    _totalQuotationAmount = _quotationItems.fold(
      0.0,
      (sum, item) {
        // Use gstInSalesRate (inclusive rate) for total calculation
        final inclusiveRate = item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate;
        final totalWithTax = inclusiveRate * item.quantity;
        
        // Calculate tax amount from inclusive rate
        // Tax amount = Total - (Total / (1 + tax%))
        if (item.tax > 0) {
          final baseAmount = totalWithTax / (1 + (item.tax / 100));
          item.taxAmount = totalWithTax - baseAmount;
        } else {
          item.taxAmount = 0.0;
        }
        
        item.totalAmount = totalWithTax;
        return sum + totalWithTax;
      },
    );
  }

  double getSubtotal() {
    return _quotationItems.fold(
      0.0,
      (sum, item) {
        // Calculate base amount (excluding tax) from inclusive rate
        final inclusiveRate = item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate;
        final totalWithTax = inclusiveRate * item.quantity;
        if (item.tax > 0) {
          final baseAmount = totalWithTax / (1 + (item.tax / 100));
          return sum + baseAmount;
        }
        return sum + totalWithTax;
      },
    );
  }

  double getTotalTax() {
    return _quotationItems.fold(
      0.0,
      (sum, item) => sum + item.taxAmount,
    );
  }

  // ===== CATEGORY METHODS =====
  void setSelectedCategoryIndex(int index) {
    _selectedCategoryIndex = index;
    notifyListeners();
  }

  void setItemSearchQuery(String query) {
    _itemSearchQuery = query;
    notifyListeners();
  }

  void clearItemSearchQuery() {
    _itemSearchQuery = '';
    notifyListeners();
  }

  Future<void> getCategoriesWithItems({required BuildContext context}) async {
    _isCategoryLoading = true;
    notifyListeners();
    try {
      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.categories).get();
        _categories = rows.map((r) => category_data.CategoriesItemsResponseModel(
          id: r.id,
          categoryName: r.categoryName,
          categoryCode: r.categoryCode,
        )).toList();
        log('Quotation: Fetched ${_categories.length} categories from local DB');
      } else {
        final response = await ApiProvider().get(
          ApiEndpoint.getCategoriesWithItems,
          requiresAuth: true,
        );
        if (response != null && response is List) {
          _categories = category_data.CategoriesItemsResponseModel.fromJsonList(response);
          log('Quotation: Fetched ${_categories.length} categories with items');
        }
      }
    } catch (e) {
      log('Error fetching categories for quotation: $e');
    } finally {
      _isCategoryLoading = false;
      notifyListeners();
    }
  }

  // ===== POS PAGINATION API METHODS =====

  /// Fetch POS categories from /api/Pos/categories
  Future<void> fetchPosCategories({required BuildContext context}) async {
    _isCategoryLoading = true;
    notifyListeners();

    try {
      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.categories).get();
        _posCategories = rows.map((r) => PosCategory(
          id: r.id,
          categoryName: r.categoryName,
          categoryCode: r.categoryCode,
        )).toList();
        log('Quotation: Fetched ${_posCategories.length} POS categories from local DB');
      } else {
        String categoriesUrl = ApiEndpoint.posCategories;
        if (_selectedBranchId != null) {
          categoriesUrl += '?branchId=$_selectedBranchId&type=sale';
        }
        final response = await ApiProvider().get(
          categoriesUrl,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _posCategories = PosCategory.fromJsonList(response);
          log('Quotation: Fetched ${_posCategories.length} POS categories');
        } else {
          log('Failed to fetch POS categories: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to load categories');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching POS categories: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isCategoryLoading = false;
      notifyListeners();
    }
  }

  /// Fetch items by category from /api/Pos/categories/{categoryId}/items
  Future<void> fetchPosCategoryItems({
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
      _selectedPosCategoryId = categoryId;
      _isSearchingApi = false;
      _apiSearchQuery = '';
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final variantDao = ItemVariantDao(db);
        final rows = categoryId == 0
            ? await itemDao.getAll()
            : await itemDao.getByCategory(categoryId);
        final List<category_data.Items> items = [];
        for (final r in rows) {
          List<category_data.ItemVariant>? variants;
          if (r.hasVariants) {
            final vRows = await variantDao.getByItem(r.id);
            if (vRows.isNotEmpty) {
              variants = vRows.map((v) => category_data.ItemVariant(
                id: v.id, itemId: v.itemId, name: v.name,
                multiplier: v.multiplier, price: v.price, mrp: v.mrp,
                saleRate: v.saleRate, purchaseRate: v.purchaseRate,
                tax: v.tax, stock: v.stock, barcode: v.barcode,
                gstInSalesRate: v.gstInSalesRate,
                gstInPurchaseRate: v.gstInPurchaseRate,
                sortOrder: v.sortOrder, isActive: v.isActive,
              )).toList();
            }
          }
          items.add(category_data.Items(
            id: r.id, itemCode: r.itemCode, barcode: r.barcode,
            itemName: r.itemName, categoryId: r.categoryId,
            salesRate: r.salesRate, purchaseRate: r.purchaseRate,
            mrp: r.mrp, stock: r.stock, tax: r.tax,
            imageUrl: r.imageUrl, branchId: r.branchId,
            isActive: r.isActive, variantType: r.variantType.index,
            baseUnit: r.baseUnit, hasVariants: r.hasVariants,
            salesInclusive: r.salesInclusive, gstType: r.gstType,
            gstInSalesRate: r.gstInSalesRate,
            gstInPurchaseRate: r.gstInPurchaseRate,
            variants: variants,
          ));
        }
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('Quotation: Fetched ${items.length} items for category $categoryId from local DB');
      } else {
        String url = "${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          url += '&branchId=$_selectedBranchId&type=sale';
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

          log('Quotation: Fetched ${parsed.data?.length ?? 0} items for category $categoryId (page $page/$_totalPages)');
        } else {
          log('Failed to fetch category items: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to load items');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching category items: $e');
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

    if (_isSearchingApi && _apiSearchQuery.isNotEmpty) {
      await searchItemsApi(
        context: context,
        query: _apiSearchQuery,
        page: _currentPage + 1,
        loadMore: true,
      );
    } else {
      await fetchPosCategoryItems(
        context: context,
        categoryId: _selectedPosCategoryId,
        page: _currentPage + 1,
        loadMore: true,
      );
    }
  }

  /// Search items from /api/Pos/items/search (server-side)
  Future<void> searchItemsApi({
    required BuildContext context,
    required String query,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (query.trim().isEmpty) {
      _isSearchingApi = false;
      _apiSearchQuery = '';
      await fetchPosCategoryItems(
        context: context,
        categoryId: _selectedPosCategoryId,
      );
      return;
    }

    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _isSearchingApi = true;
      _apiSearchQuery = query;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final variantDao = ItemVariantDao(db);
        final rows = await itemDao.search(query);
        final List<category_data.Items> items = [];
        for (final r in rows) {
          List<category_data.ItemVariant>? variants;
          if (r.hasVariants) {
            final vRows = await variantDao.getByItem(r.id);
            if (vRows.isNotEmpty) {
              variants = vRows.map((v) => category_data.ItemVariant(
                id: v.id, itemId: v.itemId, name: v.name,
                multiplier: v.multiplier, price: v.price, mrp: v.mrp,
                saleRate: v.saleRate, purchaseRate: v.purchaseRate,
                tax: v.tax, stock: v.stock, barcode: v.barcode,
                gstInSalesRate: v.gstInSalesRate,
                gstInPurchaseRate: v.gstInPurchaseRate,
                sortOrder: v.sortOrder, isActive: v.isActive,
              )).toList();
            }
          }
          items.add(category_data.Items(
            id: r.id, itemCode: r.itemCode, barcode: r.barcode,
            itemName: r.itemName, categoryId: r.categoryId,
            salesRate: r.salesRate, purchaseRate: r.purchaseRate,
            mrp: r.mrp, stock: r.stock, tax: r.tax,
            imageUrl: r.imageUrl, branchId: r.branchId,
            isActive: r.isActive, variantType: r.variantType.index,
            baseUnit: r.baseUnit, hasVariants: r.hasVariants,
            salesInclusive: r.salesInclusive, gstType: r.gstType,
            gstInSalesRate: r.gstInSalesRate,
            gstInPurchaseRate: r.gstInPurchaseRate,
            variants: variants,
          ));
        }
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('Quotation search "$query" returned ${items.length} items from local DB');
      } else {
        String searchUrl = "${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          searchUrl += '&branchId=$_selectedBranchId';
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

          log('Quotation search "$query" returned ${parsed.data?.length ?? 0} items (page $page/$_totalPages)');
        } else {
          log('Failed to search items: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to search items');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error searching items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error searching items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Get the selected category ID based on current selection index
  int getSelectedPosCategoryId() {
    if (_selectedCategoryIndex == 0) return 0;
    final nonAllCategories = _posCategories
        .where((c) => c.categoryCode != "ALL")
        .toList();
    if (_selectedCategoryIndex - 1 < nonAllCategories.length) {
      return nonAllCategories[_selectedCategoryIndex - 1].id ?? 0;
    }
    return 0;
  }

  /// Get display name for an item based on switchToRegionalLanguage
  String getItemDisplayName(category_data.Items item) {
    if (item.switchToRegionalLanguage == true &&
        item.regionalName != null &&
        item.regionalName!.isNotEmpty) {
      return item.regionalName!;
    }
    return item.itemName ?? 'Item';
  }

  // ===== CART METHODS =====
  void addToQuotationCart({
    required int itemId,
    required String itemName,
    double salesRate = 0.0,
    double gstInSalesRate = 0.0,
    double tax = 0.0,
    bool salesInclusive = false,
    String? imageUrl,
  }) {
    if (_quotationCart.containsKey(itemId)) {
      _quotationCart[itemId]!.quantity++;
    } else {
      _quotationCart[itemId] = QuotationCartItem(
        cartId: itemId,
        itemId: itemId,
        itemName: itemName,
        quantity: 1,
        rate: salesRate,
        gstInSalesRate: gstInSalesRate,
        tax: tax,
        salesInclusive: salesInclusive,
        imageUrl: imageUrl,
      );
    }
    _calculateCartTotal();
    notifyListeners();
  }

  void removeFromQuotationCart(int cartId) {
    if (!_quotationCart.containsKey(cartId)) return;
    if (_quotationCart[cartId]!.quantity > 1) {
      _quotationCart[cartId]!.quantity--;
    } else {
      _quotationCart.remove(cartId);
    }
    _calculateCartTotal();
    notifyListeners();
  }

  void setQuotationItemQuantity(int cartId, double quantity) {
    if (quantity <= 0) {
      _quotationCart.remove(cartId);
    } else if (_quotationCart.containsKey(cartId)) {
      _quotationCart[cartId]!.quantity = quantity;
    }
    _calculateCartTotal();
    notifyListeners();
  }

  double getQuotationItemQuantity(int? cartId) {
    if (cartId == null) return 0.0;
    return _quotationCart[cartId]?.quantity ?? 0.0;
  }

  void updateCartItemRate({
    required int cartId,
    required double newRate,
  }) {
    if (!_quotationCart.containsKey(cartId)) return;
    final item = _quotationCart[cartId]!;
    item.gstInSalesRate = newRate;
    item.rate = newRate;
    _calculateCartTotal();
    notifyListeners();
  }

  void removeCartItemCompletely(int cartId) {
    _quotationCart.remove(cartId);
    _calculateCartTotal();
    notifyListeners();
  }

  void setVariantQuantityInCart({
    required int itemId,
    required int variantId,
    required double quantity,
    required String itemName,
    String? variantName,
    double rate = 0.0,
    double gstInSalesRate = 0.0,
    double tax = 0.0,
    bool salesInclusive = false,
    String? imageUrl,
    double? multiplier,
  }) {
    final cartId = itemId * 10000 + variantId;
    if (quantity <= 0) {
      _quotationCart.remove(cartId);
    } else if (_quotationCart.containsKey(cartId)) {
      _quotationCart[cartId]!.quantity = quantity;
    } else {
      _quotationCart[cartId] = QuotationCartItem(
        cartId: cartId,
        itemId: itemId,
        itemName: itemName,
        variantId: variantId,
        variantName: variantName,
        quantity: quantity,
        rate: rate,
        gstInSalesRate: gstInSalesRate,
        tax: tax,
        salesInclusive: salesInclusive,
        imageUrl: imageUrl,
        multiplier: multiplier,
      );
    }
    _calculateCartTotal();
    notifyListeners();
  }

  // Serial number selection for convert-to-sale
  void updateCartItemSerialNumbers(int cartId, List<String> serialNumbers) {
    final cartItem = _quotationCart[cartId];
    if (cartItem == null) return;
    final requiredCount = cartItem.quantity.toInt();
    final filtered = serialNumbers
        .where((s) => cartItem.availableSerialNumbers.contains(s))
        .toSet()
        .take(requiredCount)
        .toList();
    cartItem.selectedSerialNumbers = filtered;
    notifyListeners();
  }

  String? validateSerialNumbersForSale() {
    for (final cartItem in _quotationCart.values) {
      if (cartItem.serialNumberAvailable) {
        final requiredCount = cartItem.quantity.toInt();
        if (cartItem.selectedSerialNumbers.length != requiredCount) {
          final displayName = (cartItem.variantName != null && cartItem.variantName!.isNotEmpty)
              ? '${cartItem.itemName} (${cartItem.variantName})'
              : cartItem.itemName;
          return 'Please select exactly $requiredCount serial number(s) for "$displayName"';
        }
      }
    }
    return null;
  }

  void _calculateCartTotal() {
    _totalQuotationAmount = _quotationCart.values.fold(0.0, (sum, item) {
      final inclusiveRate = item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate;
      final totalWithTax = inclusiveRate * item.quantity;
      if (item.tax > 0) {
        final baseAmount = totalWithTax / (1 + (item.tax / 100));
        item.taxAmount = totalWithTax - baseAmount;
      } else {
        item.taxAmount = 0.0;
      }
      item.totalAmount = totalWithTax;
      return sum + totalWithTax;
    });
  }

  double getCartSubtotal() {
    return _quotationCart.values.fold(0.0, (sum, item) {
      final inclusiveRate = item.gstInSalesRate > 0 ? item.gstInSalesRate : item.rate;
      final totalWithTax = inclusiveRate * item.quantity;
      if (item.tax > 0) {
        final baseAmount = totalWithTax / (1 + (item.tax / 100));
        return sum + baseAmount;
      }
      return sum + totalWithTax;
    });
  }

  double getCartTotalTax() {
    return _quotationCart.values.fold(0.0, (sum, item) => sum + item.taxAmount);
  }

  // Populate quotation cart from quotation detail (for convert to sale)
  void populateCartFromDetail() {
    final detail = _quotationDetail;
    if (detail == null) return;

    _quotationCart.clear();
    _convertQuotationId = detail.quotationId;

    for (final item in (detail.items ?? [])) {
      final itemId = item.itemId ?? 0;
      if (itemId == 0) continue;

      final variantId = item.variantId;
      final cartId = (variantId != null && variantId > 0)
          ? (itemId * 10000) + variantId
          : itemId;

      final double qty = (item.quantity ?? 1).toDouble();
      final double itemAmount = item.amount ?? 0.0;
      final double perUnitAmount = qty > 0 ? itemAmount / qty : (item.rate ?? 0.0);

      _quotationCart[cartId] = QuotationCartItem(
        cartId: cartId,
        itemId: itemId,
        itemName: item.itemName ?? 'Unknown',
        variantId: variantId,
        variantName: item.variantName,
        quantity: qty,
        rate: item.rate ?? 0.0,
        gstInSalesRate: perUnitAmount,
        tax: item.tax ?? 0.0,
        multiplier: item.multiplier,
        serialNumberAvailable: item.serialNumberAvailable ?? false,
        availableSerialNumbers: item.serialNumbers ?? [],
        selectedSerialNumbers: [],
      );
    }

    _selectedCustomerId = detail.customerId;
    _selectedCustomer = detail.customerName;
    _selectedBranchId = detail.branchId;

    _calculateCartTotal();
    notifyListeners();
  }

  void clearQuotation() {
    _selectedCustomer = null;
    _selectedCustomerId = null;
    // Note: _selectedBranchId is NOT cleared here as it's shared with the listing screen
    _quotationDate = DateTime.now();
    _remarks = '';
    _quotationItems.clear();
    _totalQuotationAmount = 0.0;
    quantityControllers.values.forEach((controller) => controller.dispose());
    rateControllers.values.forEach((controller) => controller.dispose());
    taxControllers.values.forEach((controller) => controller.dispose());
    quantityControllers.clear();
    rateControllers.clear();
    taxControllers.clear();
    // Clear cart and category state
    _quotationCart.clear();
    _convertQuotationId = null;
    _selectedCategoryIndex = 0;
    _itemSearchQuery = '';
    // Clear POS pagination state
    _posCategories = [];
    _posCategoryItems = [];
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _selectedPosCategoryId = 0;
    _isLoadingItems = false;
    _isSearchingApi = false;
    _apiSearchQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    quantityControllers.values.forEach((controller) => controller.dispose());
    rateControllers.values.forEach((controller) => controller.dispose());
    taxControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  // Get All Quotations (paginated from API)
  Future<void> getAllQuotations({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _openQuotations = [];
    _convertedQuotations = [];
    _allQuotations = [];
    _openCurrentPage = 1;
    _convertedCurrentPage = 1;
    _openHasNextPage = false;
    _convertedHasNextPage = false;
    _openTotalCount = 0;
    _convertedTotalCount = 0;
    if (!_useLocalDb) LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (_useLocalDb) {
        await _fetchQuotationsOffline();
      } else {
        // Fetch open quotations (page 1)
        await _fetchQuotationsPage(
          isConverted: false,
          page: 1,
          isLoadMore: false,
        );

        // Fetch converted quotations (page 1)
        await _fetchQuotationsPage(
          isConverted: true,
          page: 1,
          isLoadMore: false,
        );

        _allQuotations = [..._openQuotations, ..._convertedQuotations];
      }
      log("Quotations fetched: open=${_openQuotations.length}, converted=${_convertedQuotations.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("Get quotations error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      if (!_useLocalDb) LoaderOverlay.hide();
      notifyListeners();
    }
  }

  /// Fetch a single page of quotations from the API
  Future<void> _fetchQuotationsPage({
    required bool isConverted,
    required int page,
    required bool isLoadMore,
  }) async {
    final apiProvider = ApiProvider();
    final params = <String, String>{
      'page': page.toString(),
      'pageSize': '20',
      'isConverted': isConverted.toString(),
    };

    if (_selectedBranchId != null) {
      params['branchId'] = _selectedBranchId.toString();
    }

    if (_searchQuery.trim().isNotEmpty) {
      params['search'] = _searchQuery.trim();
    }

    if (_filterFromDate != null) {
      params['fromDate'] = '${_filterFromDate!.year}-${_filterFromDate!.month.toString().padLeft(2, '0')}-${_filterFromDate!.day.toString().padLeft(2, '0')}';
    }

    if (_filterToDate != null) {
      params['toDate'] = '${_filterToDate!.year}-${_filterToDate!.month.toString().padLeft(2, '0')}-${_filterToDate!.day.toString().padLeft(2, '0')}';
    }

    final queryString = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');

    final response = await apiProvider.get(
      '${ApiEndpoint.getQuatation}?$queryString',
      requiresAuth: true,
    );

    if (response is Map<String, dynamic>) {
      final paginated = PaginatedQuotationResponse.fromJson(response);

      if (isConverted) {
        if (isLoadMore) {
          _convertedQuotations.addAll(paginated.data);
        } else {
          _convertedQuotations = paginated.data;
        }
        _convertedCurrentPage = paginated.page;
        _convertedHasNextPage = paginated.hasNextPage;
        _convertedTotalCount = paginated.totalCount;
      } else {
        if (isLoadMore) {
          _openQuotations.addAll(paginated.data);
        } else {
          _openQuotations = paginated.data;
        }
        _openCurrentPage = paginated.page;
        _openHasNextPage = paginated.hasNextPage;
        _openTotalCount = paginated.totalCount;
      }
    }
  }

  /// Load next page of quotations for the given tab
  Future<void> loadMoreQuotations({
    required bool isConverted,
  }) async {
    if (isConverted) {
      if (_isLoadingMoreConverted || !_convertedHasNextPage) return;
      _isLoadingMoreConverted = true;
    } else {
      if (_isLoadingMoreOpen || !_openHasNextPage) return;
      _isLoadingMoreOpen = true;
    }
    notifyListeners();

    try {
      final nextPage = isConverted
          ? _convertedCurrentPage + 1
          : _openCurrentPage + 1;

      await _fetchQuotationsPage(
        isConverted: isConverted,
        page: nextPage,
        isLoadMore: true,
      );

      _allQuotations = [..._openQuotations, ..._convertedQuotations];
    } catch (e) {
      log("Load more quotations error ---> $e");
    } finally {
      if (isConverted) {
        _isLoadingMoreConverted = false;
      } else {
        _isLoadingMoreOpen = false;
      }
      notifyListeners();
    }
  }

  Future<void> _fetchQuotationsOffline() async {
    final db = AppDatabase.instance;
    final headerDao = QuotationHeaderDao(db);
    final itemDaoQ = QuotationItemDao(db);
    final driftItemDao = ItemDao(db);

    final headers = await headerDao.getAll();
    final List<GetQuatationResponseModel> results = [];

    for (final h in headers) {
      final items = await itemDaoQ.getByHeader(h.quotationId);
      final responseItems = <q_model.Items>[];
      for (final qi in items) {
        String? itemName;
        String? variantName;
        try {
          final item = await driftItemDao.getById(qi.itemId);
          itemName = item.itemName;
        } catch (_) {}
        if (qi.variantId != null) {
          try {
            final variantDao = ItemVariantDao(db);
            final variants = await variantDao.getByItem(qi.itemId);
            final match = variants.where((v) => v.id == qi.variantId);
            if (match.isNotEmpty) variantName = match.first.name;
          } catch (_) {}
        }
        responseItems.add(q_model.Items(
          id: qi.quotationItemId,
          quotationId: qi.quotationId,
          itemId: qi.itemId,
          itemName: itemName,
          variantId: qi.variantId,
          variantName: variantName,
          multiplier: qi.multiplier,
          quantity: qi.quantity.toInt(),
          rate: qi.rate,
          tax: qi.tax,
          amount: qi.amount,
        ));
      }

      // Resolve customer name
      String? customerName;
      if (h.customerId != null) {
        try {
          final customer = await (db.select(db.customers)
            ..where((c) => c.id.equals(h.customerId!)))
            .getSingleOrNull();
          customerName = customer?.name;
        } catch (_) {}
      }

      results.add(GetQuatationResponseModel(
        quotationId: h.quotationId,
        customerId: h.customerId,
        customerName: customerName,
        branchId: h.branchId,
        quotationNo: h.quotationNo,
        quotationDate: h.quotationDate.toIso8601String(),
        subTotal: h.subTotal,
        taxAmount: h.taxAmount,
        grandTotal: h.grandTotal,
        remarks: h.remarks,
        items: responseItems,
        createdDate: h.createdDate.toIso8601String(),
        isConvertedToSale: h.isConvertedToSale,
        convertedSaleId: h.convertedSaleId,
      ));
    }

    _allQuotations = results;
    _openQuotations = results.where((q) => q.isConvertedToSale != true).toList();
    _convertedQuotations = results.where((q) => q.isConvertedToSale == true).toList();
    _openTotalCount = _openQuotations.length;
    _convertedTotalCount = _convertedQuotations.length;
  }

  // ===== DETAIL SCREEN ITEM METHODS =====
  void updateDetailItemQuantity(int itemIndex, int newQuantity) {
    if (_quotationDetail == null) return;
    final items = _quotationDetail!.items;
    if (items == null || itemIndex < 0 || itemIndex >= items.length) return;

    final item = items[itemIndex];
    item.quantity = newQuantity;
    // Recalculate item amount
    final rate = item.rate ?? 0.0;
    final tax = item.tax ?? 0.0;
    item.amount = rate * newQuantity;

    // Recalculate totals
    _recalculateDetailTotals();
    notifyListeners();
  }

  void removeDetailItem(int itemIndex) {
    if (_quotationDetail == null) return;
    final items = _quotationDetail!.items;
    if (items == null || itemIndex < 0 || itemIndex >= items.length) return;

    items.removeAt(itemIndex);
    _recalculateDetailTotals();
    notifyListeners();
  }

  void _recalculateDetailTotals() {
    if (_quotationDetail == null) return;
    final items = _quotationDetail!.items ?? [];

    double subTotal = 0.0;
    double taxTotal = 0.0;

    for (final item in items) {
      final rate = item.rate ?? 0.0;
      final qty = item.quantity ?? 0;
      final tax = item.tax ?? 0.0;
      final lineTotal = rate * qty;
      final lineTax = tax > 0 ? lineTotal - (lineTotal / (1 + (tax / 100))) : 0.0;
      subTotal += (lineTotal - lineTax);
      taxTotal += lineTax;
    }

    _quotationDetail!.subTotal = subTotal;
    _quotationDetail!.taxAmount = taxTotal;
    _quotationDetail!.grandTotal = subTotal + taxTotal;
  }

  // Fetch Quotation Detail
  Future<void> fetchQuotationDetail({
    required BuildContext context,
    required int id,
  }) async {
    _isDetailLoading = true;
    _errorMessage = null;
    _quotationDetail = null;
    notifyListeners();

    try {
      if (_useLocalDb) {
        // Try in-memory list first
        _quotationDetail = _allQuotations.where((q) => q.quotationId == id).firstOrNull;
        if (_quotationDetail == null) {
          // Fall back to DB
          final db = AppDatabase.instance;
          final headerDao = QuotationHeaderDao(db);
          final itemDaoQ = QuotationItemDao(db);
          final driftItemDao = ItemDao(db);

          final h = await headerDao.getById(id);
          final items = await itemDaoQ.getByHeader(h.quotationId);
          final responseItems = <q_model.Items>[];
          for (final qi in items) {
            String? itemName;
            String? variantName;
            try {
              final item = await driftItemDao.getById(qi.itemId);
              itemName = item.itemName;
            } catch (_) {}
            if (qi.variantId != null) {
              try {
                final variantDao = ItemVariantDao(db);
                final variants = await variantDao.getByItem(qi.itemId);
                final match = variants.where((v) => v.id == qi.variantId);
                if (match.isNotEmpty) variantName = match.first.name;
              } catch (_) {}
            }
            responseItems.add(q_model.Items(
              id: qi.quotationItemId,
              quotationId: qi.quotationId,
              itemId: qi.itemId,
              itemName: itemName,
              variantId: qi.variantId,
              variantName: variantName,
              multiplier: qi.multiplier,
              quantity: qi.quantity.toInt(),
              rate: qi.rate,
              tax: qi.tax,
              amount: qi.amount,
            ));
          }

          String? customerName;
          if (h.customerId != null) {
            try {
              final customer = await (db.select(db.customers)
                ..where((c) => c.id.equals(h.customerId!)))
                .getSingleOrNull();
              customerName = customer?.name;
            } catch (_) {}
          }

          _quotationDetail = GetQuatationResponseModel(
            quotationId: h.quotationId,
            customerId: h.customerId,
            customerName: customerName,
            branchId: h.branchId,
            quotationNo: h.quotationNo,
            quotationDate: h.quotationDate.toIso8601String(),
            subTotal: h.subTotal,
            taxAmount: h.taxAmount,
            grandTotal: h.grandTotal,
            remarks: h.remarks,
            items: responseItems,
            createdDate: h.createdDate.toIso8601String(),
            isConvertedToSale: h.isConvertedToSale,
            convertedSaleId: h.convertedSaleId,
          );
        }
        log("Quotation detail fetched offline ---> ID: $id");
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          '${ApiEndpoint.getQuatation}/$id',
          requiresAuth: true,
        );

        if (response != null) {
          _quotationDetail = GetQuatationResponseModel.fromJson(response);
          log("Quotation detail fetched successfully ---> ID: $id");
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Get quotation detail error ---> $_errorMessage");

      NotifySnackBar.show(
        "Failed to fetch quotation details: $_errorMessage",
        SnackBarType.Fail,
      );
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  // Create Quotation
  Future<bool> createQuotation({
    required BuildContext context,
    required QuatationRequestModel quotationData,
  }) async {
    if (_useLocalDb) {
      return _createQuotationOffline(context: context, quotationData: quotationData);
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.createQuatation,
        body: quotationData.toJson(),
        requiresAuth: true,
      );

      log("Quotation created response ---> ${jsonEncode(response)}");

      NotifySnackBar.show(
        "Quotation created successfully",
        SnackBarType.Success,
      );

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Quotation creation error ---> $_errorMessage");

      NotifySnackBar.show(
        "Failed to create quotation: $_errorMessage",
        SnackBarType.Fail,
      );

      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<bool> _createQuotationOffline({
    required BuildContext context,
    required QuatationRequestModel quotationData,
  }) async {
    try {
      LoaderOverlay.show(context);
      final db = AppDatabase.instance;
      final headerDao = QuotationHeaderDao(db);
      final itemDaoQ = QuotationItemDao(db);

      final branchIdStr = await SecureStorage.getBranchId();
      final branchId = int.tryParse(branchIdStr ?? '');

      // Generate quotation number (QT001, QT002, ...)
      final now = DateTime.now();
      final existing = await headerDao.getAll();
      int maxSeq = 0;
      for (final h in existing) {
        final qn = h.quotationNo;
        if (qn.startsWith('QT')) {
          final num = int.tryParse(qn.substring(2));
          if (num != null && num > maxSeq) maxSeq = num;
        }
      }
      final quotationNo = 'QT${(maxSeq + 1).toString().padLeft(3, '0')}';

      final headerId = await headerDao.insertHeader(QuotationHeadersCompanion(
        customerId: Value(quotationData.customerId),
        branchId: Value(branchId),
        quotationNo: Value(quotationNo),
        quotationDate: Value(now),
        subTotal: Value(quotationData.subTotal ?? 0),
        taxAmount: Value(quotationData.taxAmount ?? 0),
        grandTotal: Value(quotationData.grandTotal ?? 0),
        remarks: Value(quotationData.remarks),
        createdDate: Value(now),
        updatedAt: Value(now),
      ));

      for (final item in quotationData.items ?? []) {
        await itemDaoQ.insertItem(QuotationItemsCompanion(
          quotationId: Value(headerId),
          itemId: Value(item.itemId ?? 0),
          variantId: Value(item.variantId),
          multiplier: Value(item.multiplier ?? 1.0),
          quantity: Value(item.quantity ?? 0),
          rate: Value(item.rate ?? 0),
          tax: Value(item.tax ?? 0),
          amount: Value(item.amount ?? 0),
        ));
      }

      // Queue for sync-back
      final jsonPayload = jsonEncode(quotationData.toJson());
      await db.into(db.pendingQuotations).insert(PendingQuotationsCompanion(
        localQuotationId: Value(headerId),
        jsonPayload: Value(jsonPayload),
        createdAt: Value(now),
      ));

      NotifySnackBar.show('Quotation saved locally', SnackBarType.Success);
      return true;
    } catch (e) {
      log('Offline createQuotation error: $e');
      NotifySnackBar.show('Error saving quotation: $e', SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Update Quotation
  Future<bool> updateQuotation({
    required BuildContext context,
  }) async {
    if (_quotationDetail == null) return false;

    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final detail = _quotationDetail!;
      final items = detail.items ?? [];

      final requestItems = items.map((item) {
        return Items(
          itemId: item.itemId,
          variantId: (item.variantId != null && item.variantId != 0)
              ? item.variantId
              : null,
          multiplier: item.multiplier,
          quantity: (item.quantity ?? 0).toDouble(),
          rate: item.rate,
          tax: item.tax,
          amount: item.amount,
        );
      }).toList();

      final requestData = QuatationRequestModel(
        quotationId: detail.quotationId,
        customerId: detail.customerId ?? 0,
        quotationDate: detail.quotationDate ?? DateTime.now().toIso8601String(),
        subTotal: detail.subTotal ?? 0.0,
        taxAmount: detail.taxAmount ?? 0.0,
        grandTotal: detail.grandTotal ?? 0.0,
        remarks: detail.remarks ?? '',
        items: requestItems,
      );

      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final headerDao = QuotationHeaderDao(db);
        final itemDaoQ = QuotationItemDao(db);
        final qId = detail.quotationId!;

        await headerDao.updateHeader(QuotationHeadersCompanion(
          quotationId: Value(qId),
          customerId: Value(detail.customerId),
          subTotal: Value(detail.subTotal ?? 0),
          taxAmount: Value(detail.taxAmount ?? 0),
          grandTotal: Value(detail.grandTotal ?? 0),
          remarks: Value(detail.remarks),
          updatedAt: Value(DateTime.now()),
        ));

        await itemDaoQ.deleteByHeader(qId);
        for (final item in requestItems) {
          await itemDaoQ.insertItem(QuotationItemsCompanion(
            quotationId: Value(qId),
            itemId: Value(item.itemId ?? 0),
            variantId: Value(item.variantId),
            multiplier: Value(item.multiplier ?? 1.0),
            quantity: Value(item.quantity ?? 0),
            rate: Value(item.rate ?? 0),
            tax: Value(item.tax ?? 0),
            amount: Value(item.amount ?? 0),
          ));
        }

        NotifySnackBar.show('Quotation updated locally', SnackBarType.Success);
      } else {
        final apiProvider = ApiProvider();
        await apiProvider.put(
          ApiEndpoint.updateQuatation,
          body: requestData.toJson(),
          requiresAuth: true,
        );

        NotifySnackBar.show(
          "Quotation updated successfully",
          SnackBarType.Success,
        );
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Quotation update error ---> $_errorMessage");

      NotifySnackBar.show(
        "Failed to update quotation: $_errorMessage",
        SnackBarType.Fail,
      );

      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Delete Quotation
  Future<bool> deleteQuotation({
    required BuildContext context,
    required int quotationId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (_useLocalDb) {
        final db = AppDatabase.instance;
        final headerDao = QuotationHeaderDao(db);
        final itemDaoQ = QuotationItemDao(db);
        await itemDaoQ.deleteByHeader(quotationId);
        await headerDao.deleteHeader(quotationId);
      } else {
        final apiProvider = ApiProvider();
        await apiProvider.delete(
          '${ApiEndpoint.getQuatation}/$quotationId',
          requiresAuth: true,
        );
      }

      NotifySnackBar.show(
        "Quotation deleted successfully",
        SnackBarType.Success,
      );

      // Remove from local list
      _allQuotations.removeWhere((q) => q.quotationId == quotationId);

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Quotation delete error ---> $_errorMessage");

      NotifySnackBar.show(
        "Failed to delete quotation: $_errorMessage",
        SnackBarType.Fail,
      );

      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
