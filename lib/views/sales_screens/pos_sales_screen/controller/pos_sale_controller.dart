import 'dart:convert';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:accounting_flutter/database/app_database.dart'
    hide ItemVariant, Permission;
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/model/response_model/held_cart_response_model/held_cart_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_invoice_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/model/GetAllPermission_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/model/price_list_name_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

/// Top-level isolate function for parsing categories+items JSON.
/// Must be top-level (not inside a class) to work with compute().
List<CategoriesItemsResponseModel> _parseCategories(List<dynamic> jsonList) {
  return CategoriesItemsResponseModel.fromJsonList(jsonList);
}

class CartItem {
  final Items item;
  double quantity;
  double discount; // Discount percent for this line item (0-100)
  double? customPrice; // Custom price override (if user updates price)
  int? variantId; // Variant ID if this is a variant item (for API submission)
  String? variantName; // Variant name for display purposes
  int?
  cartId; // The key used in the cart map (for variant items: itemId * 10000 + variantId)
  double?
  multiplier; // Multiplier for Qty variants (for stock deduction calculation)
  List<String>
  selectedSerialNumbers; // Selected serial numbers for sale payload
  List<String>
  invoiceSerialNumbers; // Serial numbers already assigned to this invoice item (read-only view)
  List<String>
  remainingSerialNumbers; // Remaining available serial numbers from API

  CartItem({
    required this.item,
    this.quantity = 1.0,
    this.discount = 0.0,
    this.customPrice,
    this.variantId,
    this.variantName,
    this.cartId,
    this.multiplier,
    List<String>? selectedSerialNumbers,
    List<String>? invoiceSerialNumbers,
    List<String>? remainingSerialNumbers,
    }) : selectedSerialNumbers = selectedSerialNumbers ?? [],
      invoiceSerialNumbers = invoiceSerialNumbers ?? [],
      remainingSerialNumbers = remainingSerialNumbers ?? [];

  // Check if product is tax inclusive (salesInclusive = true means inclusive)
  bool get isInclusive => item.salesInclusive == true;

  // Get the inclusive price (always includes tax)
  double get unitPrice {
    if (customPrice != null && customPrice! > 0) {
      return customPrice!;
    }
    final taxRate = (item.tax ?? 0) / 100;
    if (isInclusive) {
      // For inclusive items, gstInSalesRate or salesRate already includes tax
      return (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
    } else {
      // For exclusive items, always compute inclusive from base rate
      final baseRate = (item.salesRate ?? 0).toDouble();
      return baseRate * (1 + taxRate);
    }
  }

  // Gross amount = unit price × quantity
  double get grossAmount => unitPrice * quantity;

  // Calculate base amount (taxable value) from the gross amount
  // For INCLUSIVE (salesInclusive = true): gstInSalesRate already includes tax, back-calculate
  // For EXCLUSIVE (salesInclusive = false): gstInSalesRate already has tax added by backend
  double get baseAmount {
    final taxRate = (item.tax ?? 0) / 100;
    if (taxRate > 0) {
      // Back-calculate: Base Price = Price with Tax / (1 + tax rate)
      return grossAmount / (1 + taxRate);
    }
    return grossAmount;
  }

  // Discount amount calculated on base amount
  double get discountAmount => baseAmount * (discount / 100);

  // Taxable amount = base amount after discount
  double get taxableAmount => baseAmount - discountAmount;

  // Tax amount (back-calculated from the final price for display purposes)
  double get taxAmount {
    final taxRate = (item.tax ?? 0) / 100;
    // Tax on taxable amount (after discount)
    return taxableAmount * taxRate;
  }

  // Total = taxable amount + tax
  // When no discount: this equals grossAmount (since tax is back-calculated)
  // When discount applied: total is reduced accordingly
  double get totalPrice => taxableAmount + taxAmount;

  // Base (ex-tax) unit price for billing summary display
  double get basePricePerUnit {
    final taxRate = (item.tax ?? 0) / 100;
    if (taxRate > 0) {
      return unitPrice / (1 + taxRate);
    }
    return unitPrice;
  }
}

class PosSaleController extends ChangeNotifier {
  List<CategoriesItemsResponseModel> _categories = [];
  List<CategoriesItemsResponseModel> get categories => _categories;

  final Map<int, CartItem> _cart = {};
  Map<int, CartItem> get cart => _cart;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Regional name display toggle
  bool _showRegionalName = false;
  bool get showRegionalName => _showRegionalName;

  // ===================== POS SCREEN STATE =====================

  // Selected category index for filtering
  int _selectedCategoryIndex = 0;
  int get selectedCategoryIndex => _selectedCategoryIndex;

  // Selected branch ID for filtering
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Search query for filtering items
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  // Branch level negative stock entry setting
  bool _branchNegativeStockEntry = false;
  bool get branchNegativeStockEntry => _branchNegativeStockEntry;

  // ==================== POS CATEGORY API STATE ====================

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

  bool _isSearchingApi = false;
  bool get isSearchingApi => _isSearchingApi;

  String _apiSearchQuery = '';
  String get apiSearchQuery => _apiSearchQuery;

  // ==================== PRICE LIST NAME STATE ====================
  List<PriceListNameModel> _priceListNames = [];
  List<PriceListNameModel> get priceListNames => _priceListNames;

  String _selectedPriceListName = 'Default';
  String get selectedPriceListName => _selectedPriceListName;

  void setSelectedPriceListName(String name) {
    _selectedPriceListName = name;
    notifyListeners();
  }

  void resetData() {
    _categories = [];
    _cart.clear();
    _isLoading = false;
    _showRegionalName = false;
    _selectedCategoryIndex = 0;
    _selectedBranchId = null;
    _searchQuery = '';
    _branchNegativeStockEntry = false;
    _posCategories = [];
    _posCategoryItems = [];
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _selectedCategoryId = 0;
    _isLoadingItems = false;
    _isSearchingApi = false;
    _apiSearchQuery = '';
    _priceListNames = [];
    _selectedPriceListName = 'Default';
    _customerId = null;
    _isWalkIn = true;
    _branchId = null;
    _quotationId = null;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    _permissions = [];
    clearCategoriesCache(); // Clear shared cache on reset/logout
    notifyListeners();
  }

  void setSelectedCategoryIndex(int index) {
    _selectedCategoryIndex = index;
    notifyListeners();
  }

  void setSelectedBranchId(int? branchId) {
    // Clear cart when branch changes
    if (_cart.isNotEmpty) {
      clearCart();
    }
    _selectedBranchId = branchId;
    notifyListeners();
  }

  /// Set selected branch without clearing cart (used for edit flow)
  void setSelectedBranchIdWithoutClear(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearchQuery() {
    _searchQuery = '';
    notifyListeners();
  }

  void setBranchNegativeStockEntry(bool value) {
    _branchNegativeStockEntry = value;
    notifyListeners();
  }

  // ===================== BILLING STATE =====================

  // Customer/Branch state
  int? _customerId;
  int? get customerId => _customerId;

  bool _isWalkIn = true;
  bool get isWalkIn => _isWalkIn;

  int? _branchId;
  int? get branchId => _branchId;

  // Quotation ID (when converting quotation to sale)
  int? _quotationId;
  int? get quotationId => _quotationId;

  // Tax type state
  String _taxType = 'GST';
  String get taxType => _taxType;

  // Payment method state
  String _selectedPaymentMethod = 'Cash';
  String get selectedPaymentMethod => _selectedPaymentMethod;

  // Split payments state
  List<Map<String, dynamic>> _splitPayments = [];
  List<Map<String, dynamic>> get splitPayments => _splitPayments;

  // Cash received state
  double _cashReceived = 0.0;
  double get cashReceived => _cashReceived;

  // Invoice discount state (applies to total)
  double _invoiceDiscountPercent = 0.0;
  double get invoiceDiscountPercent => _invoiceDiscountPercent;

  // Calculate balance for cash payment (rounded to avoid floating point issues)
  double get cashBalance =>
      ((_cashReceived - totalAmount) * 100).round() / 100;
  bool get hasCashInput => _cashReceived > 0;
  bool get isCashSufficient =>
      ((_cashReceived * 100).round()) >= ((totalAmount * 100).round());

  // ===================== BILLING SETTERS =====================

  void setCustomerId(int? id) {
    _customerId = id;
    notifyListeners();
  }

  void setIsWalkIn(bool value) {
    _isWalkIn = value;
    notifyListeners();
  }

  void setCustomerInfo(int? customerId, bool isWalkIn) {
    _customerId = customerId;
    _isWalkIn = isWalkIn;
    notifyListeners();
  }

  void setBranchId(int? id) {
    _branchId = id;
    notifyListeners();
  }

  void setTaxType(String type) {
    _taxType = type;
    notifyListeners();
  }

  void setSelectedPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    // Clear cash received if switching away from Cash
    if (method != 'Cash') {
      _cashReceived = 0.0;
    }
    // Clear split payments if switching away from Split Payment
    if (method != 'Split Payment') {
      _splitPayments = [];
    }
    notifyListeners();
  }

  void setCashReceived(double amount) {
    _cashReceived = amount;
    notifyListeners();
  }

  // Invoice discount methods
  void setInvoiceDiscountPercent(double percent) {
    _invoiceDiscountPercent = percent.clamp(0.0, 100.0);
    notifyListeners();
  }

  void clearInvoiceDiscount() {
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }

  // Split payment methods
  void addSplitPayment(Map<String, dynamic> payment) {
    _splitPayments.add(payment);
    notifyListeners();
  }

  void removeSplitPayment(int index) {
    if (index >= 0 && index < _splitPayments.length) {
      _splitPayments.removeAt(index);
      if (_splitPayments.isEmpty) {
        _selectedPaymentMethod = 'Cash';
      }
      notifyListeners();
    }
  }

  void setSplitPayments(List<Map<String, dynamic>> payments) {
    _splitPayments = payments;
    notifyListeners();
  }

  void clearSplitPayments() {
    _splitPayments = [];
    notifyListeners();
  }

  // Reset billing state (call after successful sale or when leaving screen)
  void resetBillingState() {
    _customerId = null;
    _isWalkIn = true;
    _branchId = null;
    _quotationId = null;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }

  // Initialize billing state from widget parameters
  void initBillingState({
    int? customerId,
    bool isWalkIn = false,
    int? branchId,
  }) {
    _customerId = customerId;
    _isWalkIn = customerId == null ? true : isWalkIn;
    _branchId = branchId;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    // Don't call notifyListeners here to avoid build issues during initState
  }

  // ===================== QUICK AMOUNT SUGGESTIONS =====================

  /// Generate smart quick amount suggestions based on total
  List<Map<String, dynamic>> getQuickAmountSuggestions() {
    final total = totalAmount;
    final roundedTotal = (total * 100).round() / 100;
    List<Map<String, dynamic>> suggestions = [];
    Set<double> addedAmounts = {};

    // Helper to add unique suggestions
    void addSuggestion(double amount, String label) {
      amount = (amount * 100).round() / 100;
      if (!addedAmounts.contains(amount) && amount >= roundedTotal) {
        addedAmounts.add(amount);
        suggestions.add({'amount': amount, 'label': label});
      }
    }

    // 1. Exact amount
    addSuggestion(total, 'Exact');

    // 2. Round up to next 10
    double next10 = ((total / 10).ceil() * 10.0);
    if (next10 == total) next10 += 10;
    if (next10 <= 500) addSuggestion(next10, '₹${next10.toStringAsFixed(0)}');

    // 3. Round up to next 50
    double next50 = ((total / 50).ceil() * 50.0);
    if (next50 == total) next50 += 50;
    addSuggestion(next50, '₹${next50.toStringAsFixed(0)}');

    // 4. Round up to next 100
    double next100 = ((total / 100).ceil() * 100.0);
    if (next100 == total) next100 += 100;
    addSuggestion(next100, '₹${next100.toStringAsFixed(0)}');

    // 5. Round up to next 500
    double next500 = ((total / 500).ceil() * 500.0);
    if (next500 == total) next500 += 500;
    addSuggestion(next500, '₹${next500.toStringAsFixed(0)}');

    // 6. Round up to next 1000
    double next1000 = ((total / 1000).ceil() * 1000.0);
    if (next1000 == total) next1000 += 1000;
    addSuggestion(next1000, '₹${next1000.toStringAsFixed(0)}');

    // 7. Common denominations
    if (total < 2000) addSuggestion(2000, '₹2000');
    if (total < 5000 && total > 2000) addSuggestion(5000, '₹5000');

    return suggestions.take(6).toList();
  }

  // ===================== END BILLING STATE =====================

  void toggleRegionalName() {
    _showRegionalName = !_showRegionalName;
    notifyListeners();
  }

  void setShowRegionalName(bool value) {
    _showRegionalName = value;
    notifyListeners();
  }

  /// Get display name for an item based on item's switchToRegionalLanguage setting
  String getItemDisplayName(Items item, {String? variantName}) {
    String name;
    if (item.switchToRegionalLanguage == true &&
        item.regionalName != null &&
        item.regionalName!.isNotEmpty) {
      name = item.regionalName!;
    } else {
      name = item.itemName ?? 'Item';
    }
    if (variantName != null && variantName.isNotEmpty) {
      name = '$name ($variantName)';
    }
    return name;
  }

  // Permission state
  List<GetAllPermissions> _permissions = [];
  List<GetAllPermissions> get permissions => _permissions;

  int get totalItems => _cart.length;
  double get totalQuantity =>
      _cart.values.fold(0.0, (sum, item) => sum + item.quantity);

  // Total base amount before discount (for reference)
  double get totalBaseAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.baseAmount);

  // Total item-level discount amount
  double get totalItemDiscount =>
      _cart.values.fold(0, (sum, item) => sum + item.discountAmount);

  // Total discount amount (item discount + invoice discount)
  double get totalDiscount => totalItemDiscount + invoiceDiscountAmount;

  // Taxable subtotal = base amount - item discount (before invoice discount)
  double get subtotalAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.taxableAmount);

  // Total tax amount
  double get totalTax =>
      _cart.values.fold(0, (sum, item) => sum + item.taxAmount);

  // Subtotal before invoice discount (items total with tax)
  double get subtotalBeforeInvoiceDiscount =>
      _cart.values.fold(0, (sum, item) => sum + item.totalPrice);

  // Invoice discount amount (calculated from percent on subtotal before invoice discount)
  double get invoiceDiscountAmount =>
      (subtotalBeforeInvoiceDiscount * _invoiceDiscountPercent) / 100;

  // Grand total = items total - invoice discount
  double get totalAmount =>
      subtotalBeforeInvoiceDiscount - invoiceDiscountAmount;

  // ==================== POS CATEGORY API METHODS ====================

  bool _requiresSerialNumbers(CartItem cartItem) {
    return cartItem.item.serialNumberAvailable == true;
  }

  List<String> _availableSerialNumbers(CartItem cartItem) {
    return cartItem.item.serialNumbers ?? const [];
  }

  void _trimSelectedSerialsToQuantity(CartItem cartItem) {
    final requiredCount = cartItem.quantity.toInt();
    if (cartItem.selectedSerialNumbers.length > requiredCount) {
      cartItem.selectedSerialNumbers = cartItem.selectedSerialNumbers
          .take(requiredCount)
          .toList();
    }
  }

  List<String> getSelectedSerialNumbers(int? cartId) {
    if (cartId == null || !_cart.containsKey(cartId)) return const [];
    return List<String>.from(_cart[cartId]!.selectedSerialNumbers);
  }

  List<String> getAvailableSerialNumbersForCartItem(int? cartId) {
    if (cartId == null || !_cart.containsKey(cartId)) return const [];
    return List<String>.from(_availableSerialNumbers(_cart[cartId]!));
  }

  void updateCartItemSerialNumbers(int? cartId, List<String> serialNumbers) {
    if (cartId == null || !_cart.containsKey(cartId)) return;
    final cartItem = _cart[cartId]!;
    if (!_requiresSerialNumbers(cartItem)) {
      cartItem.selectedSerialNumbers = [];
      notifyListeners();
      return;
    }

    final allowedSerials = _availableSerialNumbers(cartItem).toSet();
    final requiredCount = cartItem.quantity.toInt();
    final filtered = serialNumbers
        .where((s) => allowedSerials.contains(s))
        .toSet()
        .take(requiredCount)
        .toList();
    cartItem.selectedSerialNumbers = filtered;
    notifyListeners();
  }

  String? validateSerialNumbersForSale() {
    for (final entry in _cart.entries) {
      final cartItem = entry.value;
      if (!_requiresSerialNumbers(cartItem)) continue;

      if (cartItem.quantity % 1 != 0) {
        final itemName = cartItem.item.itemName ?? 'Item';
        return 'Quantity for serial-tracked item "$itemName" must be a whole number';
      }

      final requiredCount = cartItem.quantity.toInt();
      final selected = cartItem.selectedSerialNumbers;
      if (selected.length != requiredCount) {
        final itemName = cartItem.item.itemName ?? 'Item';
        return 'Please select exactly $requiredCount serial number(s) for "$itemName"';
      }
    }
    return null;
  }

  /// Fetch POS categories from /api/Pos/categories
  Future<void> fetchPosCategories({required BuildContext context}) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        await _loadCategoriesFromLocalDb();
      } else {
        String categoriesUrl = ApiEndpoint.posCategories;
        if (_selectedBranchId != null) {
          categoriesUrl += "?branchId=$_selectedBranchId&type=sale";
        }
        final response = await ApiProvider().get(
          categoriesUrl,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _posCategories = PosCategory.fromJsonList(response);
          log('Fetched ${_posCategories.length} POS categories');
        } else {
          log('API failed for POS categories, falling back to local DB');
          await _loadCategoriesFromLocalDb();
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching POS categories: $e');
      log('StackTrace: $stackTrace');
      await _loadCategoriesFromLocalDb();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load categories from local Drift DB (used as fallback)
  Future<void> _loadCategoriesFromLocalDb() async {
    final db = AppDatabase.instance;
    final rows = await db.select(db.categories).get();

    // Count items per category from local DB, filtered by branch
    var allItems = await db.select(db.items).get();
    if (_selectedBranchId != null) {
      allItems = allItems
          .where((i) => i.branchId == _selectedBranchId)
          .toList();
    }
    final Map<int, int> countMap = {};
    for (final item in allItems) {
      final catId = item.categoryId;
      countMap[catId] = (countMap[catId] ?? 0) + 1;
    }

    _posCategories = rows
        .map(
          (r) => PosCategory(
            id: r.id,
            categoryName: r.categoryName,
            categoryCode: r.categoryCode,
            itemCount: countMap[r.id] ?? 0,
          ),
        )
        .toList();
    log('Loaded ${_posCategories.length} POS categories from local DB');
  }

  // ==================== FETCH PRICE LIST NAMES ====================
  Future<void> fetchPriceListNames({
    required BuildContext context,
  }) async {
    try {
      if (_selectedBranchId == null) return;
      final url =
          '${ApiEndpoint.priceListNames}?branchId=$_selectedBranchId';
      final response = await ApiProvider().get(url, requiresAuth: true);
      if (response != null && response is List) {
        _priceListNames = PriceListNameModel.fromJsonList(response);
        // Auto-select Default if available
        final hasDefault = _priceListNames.any((p) => p.priceListName == 'Default');
        if (hasDefault) {
          _selectedPriceListName = 'Default';
        } else if (_priceListNames.isNotEmpty) {
          _selectedPriceListName = _priceListNames.first.priceListName;
        }
        log('PriceListNames: fetched ${_priceListNames.length} names');
      }
    } catch (e) {
      log('PriceListNames fetch error: $e');
    }
    notifyListeners();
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
      _selectedCategoryId = categoryId;
      _isSearchingApi = false;
      _apiSearchQuery = '';
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        final items = await _loadItemsFromLocalDb(categoryId);
        // Local DB returns ALL items (no pagination) — always replace to avoid duplicates
        _posCategoryItems = items;
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
      } else {
        String url =
            "${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          url += "&branchId=$_selectedBranchId&type=sale";
        }
        if (_selectedPriceListName.isNotEmpty && _selectedPriceListName != 'Default') {
          url += "&priceListName=${Uri.encodeComponent(_selectedPriceListName)}";
        }
        final response = await ApiProvider().get(url, requiresAuth: true);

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

          log(
            'Fetched ${parsed.data?.length ?? 0} items for category $categoryId (page $page/$_totalPages)',
          );
        } else {
          log('API failed for category items, falling back to local DB');
          final items = await _loadItemsFromLocalDb(categoryId);
          _posCategoryItems = items;
          _currentPage = 1;
          _totalPages = 1;
          _hasNextPage = false;
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching category items: $e');
      log('StackTrace: $stackTrace');
      final items = await _loadItemsFromLocalDb(categoryId);
      _posCategoryItems = items;
      _currentPage = 1;
      _totalPages = 1;
      _hasNextPage = false;
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Load items from local Drift DB by category (used as fallback)
  Future<List<Items>> _loadItemsFromLocalDb(int categoryId) async {
    final db = AppDatabase.instance;
    final itemDao = ItemDao(db);
    final variantDao = ItemVariantDao(db);
    // Fetch by category, then filter by branch to match the API behaviour
    var rows = categoryId == 0
        ? await itemDao.getAll()
        : await itemDao.getByCategory(categoryId);
    if (_selectedBranchId != null) {
      rows = rows.where((r) => r.branchId == _selectedBranchId).toList();
    }
    final Set<int> seen = {};
    final List<Items> items = [];
    for (final r in rows) {
      if (!seen.add(r.id)) continue; // skip duplicate IDs
      List<ItemVariant>? variants;
      if (r.hasVariants) {
        final vRows = await variantDao.getByItem(r.id);
        if (vRows.isNotEmpty) {
          variants = vRows
              .map(
                (v) => ItemVariant(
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
                  serialNumberAvailable: v.serialNumberAvailable,
                ),
              )
              .toList();
        }
      }
      items.add(
        Items(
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
          serialNumberAvailable: r.serialNumberAvailable,
          variantType: r.variantType.index,
          baseUnit: r.baseUnit,
          hasVariants: r.hasVariants,
          salesInclusive: r.salesInclusive,
          gstType: r.gstType,
          gstInSalesRate: r.gstInSalesRate,
          gstInPurchaseRate: r.gstInPurchaseRate,
          variants: variants,
        ),
      );
    }
    log('Loaded ${items.length} items for category $categoryId from local DB');
    return items;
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
        categoryId: _selectedCategoryId,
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
        categoryId: _selectedCategoryId,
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
      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        final items = await _searchItemsFromLocalDb(query);
        _posCategoryItems = items;
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
      } else {
        String searchUrl =
            "${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=$page&pageSize=$pageSize";
        if (_selectedBranchId != null) {
          searchUrl += "&branchId=$_selectedBranchId";
        }
        if (_selectedPriceListName.isNotEmpty && _selectedPriceListName != 'Default') {
          searchUrl += "&priceListName=${Uri.encodeComponent(_selectedPriceListName)}";
        }
        final response = await ApiProvider().get(searchUrl, requiresAuth: true);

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

          log(
            'Search "$query" returned ${parsed.data?.length ?? 0} items (page $page/$_totalPages)',
          );
        } else {
          log('API search failed, falling back to local DB');
          final items = await _searchItemsFromLocalDb(query);
          _posCategoryItems = items;
          _currentPage = 1;
          _totalPages = 1;
          _hasNextPage = false;
        }
      }
    } catch (e, stackTrace) {
      log('Error searching items: $e');
      log('StackTrace: $stackTrace');
      final items = await _searchItemsFromLocalDb(query);
      _posCategoryItems = items;
      _currentPage = 1;
      _totalPages = 1;
      _hasNextPage = false;
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Search items from local Drift DB (used as fallback)
  Future<List<Items>> _searchItemsFromLocalDb(String query) async {
    final db = AppDatabase.instance;
    final itemDao = ItemDao(db);
    final variantDao = ItemVariantDao(db);
    // Use DAO search, then filter by branch to match API behaviour
    var rows = await itemDao.search(query);
    if (_selectedBranchId != null) {
      rows = rows.where((r) => r.branchId == _selectedBranchId).toList();
    }
    final Set<int> seen = {};
    final List<Items> items = [];
    for (final r in rows) {
      if (!seen.add(r.id)) continue; // skip duplicate IDs
      List<ItemVariant>? variants;
      if (r.hasVariants) {
        final vRows = await variantDao.getByItem(r.id);
        if (vRows.isNotEmpty) {
          variants = vRows
              .map(
                (v) => ItemVariant(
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
                  serialNumberAvailable: v.serialNumberAvailable,
                ),
              )
              .toList();
        }
      }
      items.add(
        Items(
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
          serialNumberAvailable: r.serialNumberAvailable,
          variantType: r.variantType.index,
          baseUnit: r.baseUnit,
          hasVariants: r.hasVariants,
          salesInclusive: r.salesInclusive,
          gstType: r.gstType,
          gstInSalesRate: r.gstInSalesRate,
          gstInPurchaseRate: r.gstInPurchaseRate,
          variants: variants,
        ),
      );
    }
    log('Search "$query" returned ${items.length} items from local DB');
    return items;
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

  // ── In-memory cache for categories+items ──
  static List<CategoriesItemsResponseModel>? _cachedCategories;
  static DateTime? _cacheTimestamp;
  static const _cacheDuration = Duration(minutes: 5);

  bool get _isCacheValid =>
      _cachedCategories != null &&
      _cacheTimestamp != null &&
      DateTime.now().difference(_cacheTimestamp!) < _cacheDuration;

  /// Clear the shared cache (call after item import, add/edit/delete)
  static void clearCategoriesCache() {
    _cachedCategories = null;
    _cacheTimestamp = null;
  }

  /// Fetch categories with items from API.
  /// Uses in-memory cache (5 min TTL) + isolate-based JSON parsing for 16k+ items.
  Future<void> getCategoriesWithItems({
    required BuildContext context,
    bool forceRefresh = false,
  }) async {
    // Return cached data if still valid
    if (!forceRefresh && _isCacheValid) {
      _categories = _cachedCategories!;
      log('Using cached categories: ${_categories.length} categories');
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final catRows = await db.select(db.categories).get();
        final allItems = await db.select(db.items).get();

        _categories = catRows.map((cat) {
          final catItems = allItems
              .where((i) => i.categoryId == cat.id)
              .toList();
          return CategoriesItemsResponseModel(
            id: cat.id,
            categoryName: cat.categoryName,
            categoryCode: cat.categoryCode,
            items: catItems
                .map(
                  (r) => Items(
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
                    gstType: r.gstType,
                  ),
                )
                .toList(),
          );
        }).toList();

        _cachedCategories = _categories;
        _cacheTimestamp = DateTime.now();
        log(
          'Fetched ${_categories.length} categories with items from local DB',
        );
        notifyListeners();
      } else {
        // Use longer timeout for large payloads (16k+ items)
        final response = await ApiProvider().get(
          ApiEndpoint.getCategoriesWithItems,
          requiresAuth: true,
          receiveTimeout: const Duration(seconds: 60),
        );

        if (response != null && response is List) {
          // Parse in background isolate to avoid UI jank
          _categories = await compute(_parseCategories, response);

          // Update cache
          _cachedCategories = _categories;
          _cacheTimestamp = DateTime.now();

          log(
            'Fetched ${_categories.length} categories with items (parsed in isolate)',
          );
          notifyListeners();
        } else {
          log('Failed to fetch categories with items: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to load categories');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching categories with items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get items for a specific category
  List<Items> getItemsByCategory(int categoryId) {
    final category = _categories.firstWhere(
      (cat) => cat.id == categoryId,
      orElse: () => CategoriesItemsResponseModel(),
    );
    return category.items ?? [];
  }

  /// Search items across all categories
  List<Items> searchItems(String query) {
    if (query.isEmpty) return [];

    final List<Items> results = [];
    final lowerQuery = query.toLowerCase();

    for (var category in _categories) {
      if (category.items != null) {
        final matchingItems = category.items!.where((item) {
          return (item.itemName?.toLowerCase().contains(lowerQuery) ?? false) ||
              (item.itemCode?.toLowerCase().contains(lowerQuery) ?? false) ||
              (item.barcode?.toLowerCase().contains(lowerQuery) ?? false);
        }).toList();
        results.addAll(matchingItems);
      }
    }

    return results;
  }

  /// Add item to cart or increment quantity
  /// [branchNegativeStockEntry] - Branch level setting from General Settings
  void addToCart(
    Items item,
    BuildContext context, {
    bool branchNegativeStockEntry = false,
  }) {
    if (item.id == null) return;

    final currentQty = _cart[item.id]?.quantity ?? 0;
    final availableStock = item.stock ?? 0;
    // Allow negative stock if either item-level or branch-level setting is true
    final allowNegativeStock =
        (item.negativeStockEntry ?? false) || branchNegativeStockEntry;

    // Check if stock is available (skip check if negative stock entry is allowed)
    if (!allowNegativeStock && currentQty >= availableStock) {
      NotifySnackBar.show('Insufficient stock! Available: $availableStock');
      return;
    }

    if (_cart.containsKey(item.id)) {
      _cart[item.id]!.quantity++;
    } else {
      _cart[item.id!] = CartItem(
        item: item,
        quantity: 1,
        cartId: item.id,
        selectedSerialNumbers: const [],
      );
    }
    notifyListeners();
  }

  /// Add item with variant to cart
  /// Creates a unique cart entry with variant-specific price and name
  /// [branchNegativeStockEntry] - Branch level setting from General Settings
  void addToCartWithVariant(
    Items item,
    ItemVariant variant,
    BuildContext context, {
    bool branchNegativeStockEntry = false,
  }) {
    if (item.id == null || variant.id == null) return;

    // Create a unique ID for the variant combination
    // Using item.id * 10000 + variant.id to ensure uniqueness
    final variantCartId = (item.id! * 10000) + variant.id!;

    final currentQty = _cart[variantCartId]?.quantity ?? 0;
    final availableStock = variant.stock ?? 0.0;
    // Allow negative stock if either item-level or branch-level setting is true
    final allowNegativeStock =
        (item.negativeStockEntry ?? false) || branchNegativeStockEntry;

    // Check if stock is available (skip check if negative stock entry is allowed)
    if (!allowNegativeStock && currentQty >= availableStock) {
      NotifySnackBar.show(
        'Insufficient stock! Available: ${availableStock.toStringAsFixed(0)}',
      );
      return;
    }

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity++;
    } else {
      _cart[variantCartId] = CartItem(
        item: _buildVariantItem(item, variant),
        quantity: 1,
        variantId: variant.id,
        cartId: variantCartId,
        multiplier: variant.multiplier,
        selectedSerialNumbers: const [],
      );
    }
    notifyListeners();
  }

  /// Set variant item quantity directly (for variant selection sheet)
  /// NOTE: Stock validation is already done in the variant selection sheet
  /// which handles both Qty variants (shared parent stock) and Feature variants properly
  /// [branchNegativeStockEntry] - Branch level setting from General Settings
  void setVariantItemQuantity(
    Items item,
    ItemVariant variant,
    double quantity,
    BuildContext context, {
    bool branchNegativeStockEntry = false,
  }) {
    if (item.id == null || variant.id == null) return;

    // Create a unique ID for the variant combination
    final variantCartId = (item.id! * 10000) + variant.id!;

    if (quantity <= 0) {
      _cart.remove(variantCartId);
      notifyListeners();
      return;
    }

    // NOTE: Stock validation is skipped here because:
    // 1. For Qty variants (variantType=1): shared parent stock validation is complex
    //    and already handled correctly in _VariantSelectionSheet._incrementVariant()
    // 2. For Feature variants (variantType=2): also validated in the sheet
    // The variant sheet ensures proper stock checking before calling this method

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity = quantity;
      _trimSelectedSerialsToQuantity(_cart[variantCartId]!);
    } else {
      _cart[variantCartId] = CartItem(
        item: _buildVariantItem(item, variant),
        quantity: quantity,
        variantId: variant.id,
        cartId: variantCartId,
        multiplier: variant.multiplier,
        selectedSerialNumbers: const [],
      );
    }
    notifyListeners();
  }

  /// Build a variant Items object with correct inclusive gstInSalesRate
  Items _buildVariantItem(Items item, ItemVariant variant) {
    final variantBaseRate = (variant.saleRate ?? variant.price ?? 0.0)
        .toDouble();
    // Determine tax rate: prefer variant tax if > 0, then item tax
    // variant.tax may be 0.0 (not null) when API sends 0 for parent-inherited tax
    double taxPercent = (variant.tax != null && variant.tax! > 0)
        ? variant.tax!
        : (item.tax ?? 0);
    // If still 0, try to back-calculate from gstInSalesRate and saleRate
    if (taxPercent == 0 &&
        variant.gstInSalesRate != null &&
        variantBaseRate > 0 &&
        variant.gstInSalesRate! > variantBaseRate) {
      taxPercent = ((variant.gstInSalesRate! / variantBaseRate) - 1) * 100;
    }
    final variantTaxRate = taxPercent / 100;
    // For exclusive items, always compute inclusive from base rate
    // For inclusive items, trust gstInSalesRate or use base rate as-is
    final double computedGstInSalesRate;
    if (item.salesInclusive == true) {
      computedGstInSalesRate = variant.gstInSalesRate ?? variantBaseRate;
    } else {
      computedGstInSalesRate = variantBaseRate * (1 + variantTaxRate);
    }
    log(
      '_buildVariantItem: ${variant.name} | salesInclusive=${item.salesInclusive} | variant.tax=${variant.tax} | item.tax=${item.tax} | taxPercent=$taxPercent | baseRate=$variantBaseRate | gstInSalesRate=$computedGstInSalesRate',
    );
    return Items(
      id: item.id,
      itemCode: item.itemCode,
      barcode: variant.barcode ?? item.barcode,
      itemName: '${item.itemName} (${variant.name})',
      regionalName: item.regionalName != null
          ? '${item.regionalName} (${variant.name})'
          : null,
      itemClass: item.itemClass,
      stock: variant.stock?.toDouble(),
      salesRate: variant.saleRate ?? variant.price,
      purchaseRate: variant.purchaseRate ?? item.purchaseRate,
      mrp: variant.mrp ?? item.mrp,
      tax: taxPercent,
      imageUrl: item.imageUrl,
      branchId: item.branchId,
      gstType: item.gstType,
      gstInPurchaseRate: variant.gstInPurchaseRate ?? item.gstInPurchaseRate,
      gstInSalesRate: computedGstInSalesRate,
      salesInclusive: item.salesInclusive,
      purchaseInclusive: item.purchaseInclusive,
      costValue: item.costValue,
      saleValue: variant.price,
      switchToRegionalLanguage: item.switchToRegionalLanguage,
      negativeStockEntry: item.negativeStockEntry,
      serialNumberAvailable:
          variant.serialNumberAvailable ?? item.serialNumberAvailable,
      serialNumbers: variant.serialNumbers ?? item.serialNumbers,
      variantType: item.variantType,
      baseUnit: item.baseUnit,
      hasVariants: false,
      variants: null,
    );
  }

  /// Remove item from cart or decrement quantity
  void removeFromCart(int? itemId) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (_cart[itemId]!.quantity > 1) {
      _cart[itemId]!.quantity--;
      _trimSelectedSerialsToQuantity(_cart[itemId]!);
    } else {
      _cart.remove(itemId);
    }
    notifyListeners();
  }

  /// Increment quantity of an item in cart by cartId
  /// Used for both regular and variant items
  /// [branchNegativeStockEntry] - Branch level setting from General Settings
  void incrementCartItem(int? cartId, {bool branchNegativeStockEntry = false}) {
    if (cartId == null || !_cart.containsKey(cartId)) return;

    final cartItem = _cart[cartId]!;
    final item = cartItem.item;
    final currentQty = cartItem.quantity;
    final availableStock = item.stock ?? 0;

    // Allow negative stock if either item-level or branch-level setting is true
    final allowNegativeStock =
        (item.negativeStockEntry ?? false) || branchNegativeStockEntry;

    // Check if stock is available (skip check if negative stock entry is allowed)
    if (!allowNegativeStock && currentQty >= availableStock) {
      NotifySnackBar.show(
        'Insufficient stock! Available: ${availableStock.toStringAsFixed(availableStock % 1 == 0 ? 0 : 2)}',
      );
      return;
    }

    _cart[cartId]!.quantity++;
    notifyListeners();
  }

  /// Get quantity of item in cart
  double getItemQuantity(int? itemId) {
    if (itemId == null) return 0.0;
    return _cart[itemId]?.quantity ?? 0.0;
  }

  /// Set item quantity directly (for bulk quantity input)
  /// [branchNegativeStockEntry] - Branch level setting from General Settings
  void setItemQuantity(
    int? itemId,
    double quantity, {
    bool branchNegativeStockEntry = false,
  }) {
    if (itemId == null) return;

    if (quantity <= 0) {
      _cart.remove(itemId);
      notifyListeners();
      return;
    }

    // Check stock availability
    final item = _cart[itemId]?.item;
    if (item != null) {
      final availableStock = item.stock ?? 0;
      // Allow negative stock if either item-level or branch-level setting is true
      final allowNegativeStock =
          (item.negativeStockEntry ?? false) || branchNegativeStockEntry;

      // Skip stock check if negative stock entry is allowed
      if (!allowNegativeStock && quantity > availableStock) {
        NotifySnackBar.show('Insufficient stock! Available: $availableStock');
        return;
      }
    }

    if (_cart.containsKey(itemId)) {
      _cart[itemId]!.quantity = quantity;
      _trimSelectedSerialsToQuantity(_cart[itemId]!);
    }
    notifyListeners();
  }

  /// Update discount for an item in cart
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

  /// Update sales price for an item in cart
  void updateItemPrice(int? itemId, double newPrice) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (newPrice < 0) {
      NotifySnackBar.show('Price cannot be negative');
      return;
    }

    if (newPrice == 0) {
      NotifySnackBar.show('Price cannot be zero');
      return;
    }

    // Update the custom price in CartItem
    _cart[itemId]!.customPrice = newPrice;
    log('Updated price for item $itemId to $newPrice');
    notifyListeners();
  }

  /// Clear cart
  void clearCart() {
    _cart.clear();
    resetBillingState();
    notifyListeners();
  }

  /// Populate cart from existing invoice items (for editing an invoice)
  /// Converts InvoiceItem objects into CartItem entries in the cart map
  void populateCartForEdit(List<InvoiceItem> invoiceItems) {
    _cart.clear();
    for (final invoiceItem in invoiceItems) {
      if (invoiceItem.itemId == null) continue;

      final isExclusive = invoiceItem.salesInclusive == false;
      final baseRate = invoiceItem.rate ?? 0.0;
      final taxPercent = invoiceItem.taxPercent ?? 0.0;

      // Convert exclusive rate to inclusive so CartItem back-calculation works correctly:
      // CartItem.baseAmount always divides by (1 + taxRate), so we must supply the inclusive price.
      // For exclusive (salesInclusive = false): inclusiveRate = rate * (1 + taxPercent/100)
      // For inclusive (salesInclusive = true):  inclusiveRate = rate (already inclusive)
      final inclusiveRate = isExclusive
          ? baseRate * (1 + taxPercent / 100)
          : baseRate;

      // Create an Items model from the invoice item data
      final item = Items(
        id: invoiceItem.itemId,
        itemName: invoiceItem.itemName,
        regionalName: invoiceItem.regionalName,
        salesRate: invoiceItem.rate,
        gstInSalesRate: inclusiveRate,
        tax: taxPercent,
        mrp: invoiceItem.mrp,
        stock: (invoiceItem.quantity ?? 0) + 100, // Allow editing quantity
        salesInclusive: true,
        negativeStockEntry: true, // Allow flexibility for edit
      );

      final cartId = invoiceItem.variantId != null && invoiceItem.variantId! > 0
          ? (invoiceItem.itemId! * 10000) + invoiceItem.variantId!
          : invoiceItem.itemId!;

      _cart[cartId] = CartItem(
        item: item,
        quantity: invoiceItem.quantity ?? 1,
        discount: invoiceItem.discountPercent ?? 0.0,
        customPrice: inclusiveRate,
        variantId: invoiceItem.variantId,
        variantName: invoiceItem.variantName,
        cartId: cartId,
        multiplier: invoiceItem.multiplier,
        selectedSerialNumbers: invoiceItem.serialNumbers != null
            ? List<String>.from(invoiceItem.serialNumbers!)
            : [],
        invoiceSerialNumbers: invoiceItem.serialNumbers,
        remainingSerialNumbers: invoiceItem.remainingSerialNumbers,
      );
    }
    notifyListeners();
  }

  /// Populate cart from held cart items (for resuming a held sale)
  void populateCartFromHeldCart(List<HeldCartItemModel> heldItems) {
    _cart.clear();
    for (final heldItem in heldItems) {
      if (heldItem.itemId == null) continue;

      final isInclusive = (heldItem.gstType?.toLowerCase() == 'inclusive');

      final item = Items(
        id: heldItem.itemId,
        itemName: heldItem.itemName,
        salesRate: heldItem.rate,
        gstInSalesRate: heldItem.rate,
        tax: heldItem.tax,
        stock: (heldItem.currentStock ?? 0) + (heldItem.quantity ?? 0) + 100,
        salesInclusive: isInclusive,
        negativeStockEntry: true,
      );

      final cartId = heldItem.variantId != null && heldItem.variantId! > 0
          ? (heldItem.itemId! * 10000) + heldItem.variantId!
          : heldItem.itemId!;

      _cart[cartId] = CartItem(
        item: item,
        quantity: heldItem.quantity ?? 1,
        discount: heldItem.discountPercent ?? 0.0,
        customPrice: heldItem.rate,
        variantId: heldItem.variantId,
        cartId: cartId,
        multiplier: heldItem.multiplier,
      );
    }
    notifyListeners();
  }

  /// Clear all data
  void clearData() {
    _categories = [];
    _cart.clear();
    notifyListeners();
  }

  /// Fetch user permissions from API
  Future<void> fetchPermissions({
    required BuildContext context,
    bool showLoader = true,
  }) async {
    try {
      if (OfflineManager.isOffline || !ConnectivityService().isConnected) {
        final cached = await SecureStorage.getPermissionsJson();
        if (cached != null && cached.isNotEmpty) {
          _permissions = [getAllPermissionsFromJson(cached)];
        }
        notifyListeners();
        return;
      }
      if (showLoader) LoaderOverlay.show(context);
      final response = await ApiProvider().get(
        "/api/Permission/my",
        requiresAuth: true,
      );

      if (response != null) {
        final jsonString = jsonEncode(response);
        _permissions = [getAllPermissionsFromJson(jsonString)];
        // Cache for offline use
        await SecureStorage.storePermissionsJson(jsonString);
        log("Fetched permissions: ${_permissions.length}");
      } else {
        // API failed — fall back to cache
        final cached = await SecureStorage.getPermissionsJson();
        if (cached != null && cached.isNotEmpty) {
          _permissions = [getAllPermissionsFromJson(cached)];
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching permissions: $e');
      log('StackTrace: $stackTrace');
      // Fall back to cache on error
      final cached = await SecureStorage.getPermissionsJson();
      if (cached != null && cached.isNotEmpty) {
        _permissions = [getAllPermissionsFromJson(cached)];
      }
    } finally {
      if (showLoader) LoaderOverlay.hide();
      notifyListeners();
    }
  }

  /// Check if user has UPDATE_PRICE_IN_BILL permission
  bool canUpdatePriceInBill() {
    if (_permissions.isEmpty) return false;
    final permissionsList = _permissions.first.permissions;
    if (permissionsList == null) return false;

    final permission = permissionsList.firstWhere(
      (p) => p.permissionCode == 'UPDATE_PRICE_IN_BILL',
      orElse: () => Permission(isGranted: false),
    );
    return permission.isGranted ?? false;
  }

  /// Check if user has MANAGE_DISCOUNT permission
  bool canManageDiscount() {
    if (_permissions.isEmpty) return false;
    final permissionsList = _permissions.first.permissions;
    if (permissionsList == null) return false;

    final permission = permissionsList.firstWhere(
      (p) => p.permissionCode == 'MANAGE_DISCOUNT',
      orElse: () => Permission(isGranted: false),
    );
    return permission.isGranted ?? false;
  }

  /// Check if user has INVOICE_DISCOUNT permission
  bool canApplyInvoiceDiscount() {
    if (_permissions.isEmpty) return false;
    final permissionsList = _permissions.first.permissions;
    if (permissionsList == null) return false;

    final permission = permissionsList.firstWhere(
      (p) => p.permissionCode == 'INVOICE_DISCOUNT',
      orElse: () => Permission(isGranted: false),
    );
    return permission.isGranted ?? false;
  }

  /// Check if user has EDIT_INVOICE permission
  bool canEditInvoice() {
    if (_permissions.isEmpty) return false;
    final permissionsList = _permissions.first.permissions;
    if (permissionsList == null) return false;

    final permission = permissionsList.firstWhere(
      (p) => p.permissionCode == 'UPDATE_INVOICE',
      orElse: () => Permission(isGranted: false),
    );
    return permission.isGranted ?? false;
  }

  /// Populate cart from quotation items (for converting quotation to sale)
  void populateCartFromQuotation(
    List<Map<String, dynamic>> quotationItems, {
    int? quotationId,
  }) {
    _cart.clear();
    _quotationId = quotationId;
    for (final qItem in quotationItems) {
      final int itemId = qItem['itemId'] ?? 0;
      if (itemId == 0) continue;

      final int? variantId = qItem['variantId'];
      final double rate = (qItem['rate'] ?? 0).toDouble();
      final double tax = (qItem['tax'] ?? 0).toDouble();
      final double quantity = (qItem['quantity'] ?? 1).toDouble();
      final double? multiplier = qItem['multiplier'] != null
          ? (qItem['multiplier']).toDouble()
          : null;

      final item = Items(
        id: itemId,
        itemName: qItem['itemName'] ?? 'Unknown Item',
        salesRate: rate,
        gstInSalesRate: rate,
        tax: tax,
        stock: quantity.toInt() + 100,
        salesInclusive: true,
        negativeStockEntry: true,
      );

      final cartId = (variantId != null && variantId > 0)
          ? (itemId * 10000) + variantId
          : itemId;

      _cart[cartId] = CartItem(
        item: item,
        quantity: quantity,
        customPrice: rate,
        variantId: variantId,
        cartId: cartId,
        multiplier: multiplier,
      );
    }
    notifyListeners();
  }
}
