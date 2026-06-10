import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/model/request_model/master_request_model/add_pos_sales_request_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/kot_screens/model/generate_kot_request_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/order_type_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/save_kot_printer_request_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/table_kots_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/table_status_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/takeaway_order_response_model.dart';
import 'package:accounting_flutter/views/generate_bill_screen/model/generated_bills_response_model.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/model/GetAllPermission_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class KotCartItem {
  final Items item;
  final ItemVariant? variant;
  double quantity;
  double discount; // Discount percent for this line item (0-100)
  String note; // Item-level note
  int? categoryId; // Category this item belongs to (for printer routing)

  KotCartItem({required this.item, this.variant, this.quantity = 1.0, this.discount = 0.0, this.note = '', this.categoryId});

  // Check if product is tax inclusive
  bool get isInclusive => item.salesInclusive == true;

  double get unitPrice {
    if (variant != null) {
      return (variant!.gstInSalesRate ?? variant!.saleRate ?? item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
    }
    return (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
  }

  String get displayName {
    final baseName = item.itemName ?? 'Item';
    if (variant != null && variant!.name != null) {
      return '$baseName (${variant!.name})';
    }
    return baseName;
  }

  // Gross amount = unit price × quantity
  double get grossAmount => unitPrice * quantity;

  // Base amount (taxable value) — back-calculate if tax-inclusive
  double get baseAmount {
    final taxRate = (item.tax ?? 0) / 100;
    if (taxRate > 0) {
      return grossAmount / (1 + taxRate);
    }
    return grossAmount;
  }

  // Discount amount calculated on base amount
  double get discountAmount => baseAmount * (discount / 100);

  // Taxable amount = base amount after discount
  double get taxableAmount => baseAmount - discountAmount;

  // Tax amount on taxable amount (after discount)
  double get taxAmount {
    final taxRate = (item.tax ?? 0) / 100;
    return taxableAmount * taxRate;
  }

  // Total = taxable amount + tax
  double get totalPrice => taxableAmount + taxAmount;
}

class KotController extends ChangeNotifier {
  /// Clean API error messages by removing technical prefixes
  String _cleanErrorMessage(String msg) {
    // Remove "Category assignment conflict: " prefix
    if (msg.contains('Category assignment conflict:')) {
      return msg.replaceFirst('Category assignment conflict: ', '').trim();
    }
    return msg;
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ==================== ORDER TYPE STATE ====================
  List<OrderTypeResponseModel> _orderTypes = [];
  List<OrderTypeResponseModel> get orderTypes => _orderTypes;

  OrderTypeResponseModel? _selectedOrderType;
  OrderTypeResponseModel? get selectedOrderType => _selectedOrderType;

  bool _isOrderTypeDropdownOpen = false;
  bool get isOrderTypeDropdownOpen => _isOrderTypeDropdownOpen;

  /// Returns true if the selected order type requires table selection
  /// (i.e. not Takeaway, Delivery, or Quick Bill)
  bool get isTableRequired {
    final name = (_selectedOrderType?.name ?? '').toLowerCase();
    return !name.contains('takeaway') &&
        !name.contains('delivery') &&
        !name.contains('quick bill');
  }

  void setSelectedOrderType(OrderTypeResponseModel orderType) {
    _selectedOrderType = orderType;
    _isOrderTypeDropdownOpen = false;

    // Clear selected table when order type changes
    final name = (orderType.name ?? '').toLowerCase();
    if (name.contains('takeaway') ||
        name.contains('delivery') ||
        name.contains('quick bill')) {
      _selectedTable = null;
      _selectedTableName = null;
      _mergedTables = [];
    } else {
      // Clear table when switching between dine-in types
      // so a table from a different type doesn't persist
      _selectedTable = null;
      _selectedTableName = null;
      _mergedTables = [];
    }

    notifyListeners();
  }

  void toggleOrderTypeDropdown() {
    _isOrderTypeDropdownOpen = !_isOrderTypeDropdownOpen;
    _isTableDropdownOpen = false;
    notifyListeners();
  }

  // ==================== TABLE STATE ====================
  List<String> _tableList = [];
  List<String> get tableList => _tableList;

  String? _selectedTable;
  String? get selectedTable => _selectedTable;

  String? _selectedTableName;
  String? get selectedTableName => _selectedTableName;

  List<String> _mergedTables = [];
  List<String> get mergedTables => _mergedTables;

  void setMergedTables(List<String> tables) {
    _mergedTables = tables;
    notifyListeners();
  }

  void clearMergedTables() {
    _mergedTables = [];
    notifyListeners();
  }

  bool get isMergedOrder => _mergedTables.length > 1;

  bool _isTableDropdownOpen = false;
  bool get isTableDropdownOpen => _isTableDropdownOpen;

  void setTableList(List<String> tables) {
    _tableList = tables;
    notifyListeners();
  }

  void setSelectedTable(String table, {String? tableName}) {
    _selectedTable = table;
    _selectedTableName = tableName;
    _mergedTables = [];
    _isTableDropdownOpen = false;
    notifyListeners();
  }

  void toggleTableDropdown() {
    _isTableDropdownOpen = !_isTableDropdownOpen;
    _isOrderTypeDropdownOpen = false;
    notifyListeners();
  }

  // ==================== TABLE STATUS STATE ====================
  List<TableStatusResponseModel> _tableStatuses = [];
  List<TableStatusResponseModel> get tableStatuses => _tableStatuses;

  bool _isFetchingTableStatuses = false;
  bool get isFetchingTableStatuses => _isFetchingTableStatuses;

  // ==================== MERGE TABLE STATE ====================
  bool _isMergeMode = false;
  bool get isMergeMode => _isMergeMode;

  final Set<String> _selectedMergeTables = {};
  Set<String> get selectedMergeTables => _selectedMergeTables;

  String? _primaryMergeTable;
  String? get primaryMergeTable => _primaryMergeTable;

  void toggleMergeMode() {
    _isMergeMode = !_isMergeMode;
    if (!_isMergeMode) {
      _selectedMergeTables.clear();
      _primaryMergeTable = null;
    }
    notifyListeners();
  }

  void exitMergeMode() {
    _isMergeMode = false;
    _selectedMergeTables.clear();
    _primaryMergeTable = null;
    notifyListeners();
  }

  void toggleMergeTableSelection(String tableNo) {
    if (_selectedMergeTables.contains(tableNo)) {
      _selectedMergeTables.remove(tableNo);
      if (_primaryMergeTable == tableNo) {
        _primaryMergeTable = _selectedMergeTables.isNotEmpty
            ? _selectedMergeTables.first
            : null;
      }
    } else {
      _selectedMergeTables.add(tableNo);
      _primaryMergeTable ??= tableNo;
    }
    notifyListeners();
  }

  void setPrimaryMergeTable(String tableNo) {
    if (_selectedMergeTables.contains(tableNo)) {
      _primaryMergeTable = tableNo;
      notifyListeners();
    }
  }

  bool canMergeTables() => _selectedMergeTables.length >= 2;

  /// Perform merge tables (UI-only for now, no backend API)
  /// Returns the primary table number on success
  Future<String?> mergeTables() async {
    if (!canMergeTables()) return null;

    final primary = _primaryMergeTable ?? _selectedMergeTables.first;
    final mergedTables = _selectedMergeTables.toList()..sort();

    log('MERGE: Merging tables $mergedTables with primary table $primary');
    log('MERGE: TODO - Call backend API when available');

    // Reset merge mode
    final result = primary;
    exitMergeMode();
    return result;
  }

  // ==================== WAITER STATE ====================
  bool _isWaiterDropdownOpen = false;
  bool get isWaiterDropdownOpen => _isWaiterDropdownOpen;

  void toggleWaiterDropdown() {
    _isWaiterDropdownOpen = !_isWaiterDropdownOpen;
    notifyListeners();
  }

  // ==================== CATEGORY & ITEMS STATE ====================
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

  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // ==================== CART STATE ====================
  final Map<int, KotCartItem> _cart = {};
  Map<int, KotCartItem> get cart => _cart;

  int get totalItems => _cart.length;
  double get totalQuantity =>
      _cart.values.fold(0.0, (sum, item) => sum + item.quantity);

  // ==================== BILLING STATE ====================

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

  // KOT Note state
  String _kotNote = '';
  String get kotNote => _kotNote;

  void setKotNote(String note) {
    _kotNote = note;
    notifyListeners();
  }

  // Customer state
  int? _selectedCustomerId;
  int? get selectedCustomerId => _selectedCustomerId;
  bool _isWalkIn = true;
  bool get isWalkIn => _isWalkIn;

  void setSelectedCustomer(int? customerId) {
    _selectedCustomerId = customerId;
    _isWalkIn = customerId == null;
    // Reset Credit payment when customer is removed
    if (customerId == null && _selectedPaymentMethod == 'Credit') {
      _selectedPaymentMethod = 'Cash';
    }
    notifyListeners();
  }

  void setWalkIn() {
    _isWalkIn = true;
    _selectedCustomerId = null;
    // Reset Credit payment when switching to walk-in
    if (_selectedPaymentMethod == 'Credit') {
      _selectedPaymentMethod = 'Cash';
    }
    notifyListeners();
  }

  // Permission state
  List<GetAllPermissions> _permissions = [];
  List<GetAllPermissions> get permissions => _permissions;

  // Branch ID for billing
  int? _billingBranchId;
  int? get billingBranchId => _billingBranchId;

  // Selected KOT for editing/adding items
  int? _selectedKotId;
  int? get selectedKotId => _selectedKotId;

  String? _selectedKotNo;
  String? get selectedKotNo => _selectedKotNo;

  void setSelectedKot(int? kotId, String? kotNo) {
    _selectedKotId = kotId;
    _selectedKotNo = kotNo;
    notifyListeners();
  }

  // ==================== BILLING COMPUTED PROPERTIES ====================

  // Total item-level discount amount
  double get totalItemDiscount =>
      _cart.values.fold(0.0, (sum, item) => sum + item.discountAmount);

  // Total base amount (taxable value after item discount)
  double get subtotalAmount =>
      _cart.values.fold(0.0, (sum, item) => sum + item.taxableAmount);

  // Total tax amount
  double get totalTax =>
      _cart.values.fold(0.0, (sum, item) => sum + item.taxAmount);

  // Subtotal before invoice discount (items total with tax)
  double get subtotalBeforeInvoiceDiscount =>
      _cart.values.fold(0.0, (sum, item) => sum + item.totalPrice);

  // Invoice discount amount
  double get invoiceDiscountAmount =>
      (subtotalBeforeInvoiceDiscount * _invoiceDiscountPercent) / 100;

  // Total discount (item discount + invoice discount)
  double get totalDiscount => totalItemDiscount + invoiceDiscountAmount;

  // Grand total = items total - invoice discount
  double get totalAmount =>
      subtotalBeforeInvoiceDiscount - invoiceDiscountAmount;

  // Cash balance
  double get cashBalance => _cashReceived - totalAmount;
  bool get hasCashInput => _cashReceived > 0;
  bool get isCashSufficient => _cashReceived >= totalAmount;

  // ==================== BILLING SETTERS ====================

  void setTaxType(String type) {
    _taxType = type;
    notifyListeners();
  }

  void setSelectedPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    if (method != 'Cash') {
      _cashReceived = 0.0;
    }
    if (method != 'Split Payment') {
      _splitPayments = [];
    }
    notifyListeners();
  }

  void setCashReceived(double amount) {
    _cashReceived = amount;
    notifyListeners();
  }

  void setInvoiceDiscountPercent(double percent) {
    _invoiceDiscountPercent = percent.clamp(0.0, 100.0);
    notifyListeners();
  }

  void clearInvoiceDiscount() {
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }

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

  void setBillingBranchId(int? branchId) {
    _billingBranchId = branchId;
    notifyListeners();
  }

  // Initialize billing state
  void initBillingState({int? branchId}) {
    _billingBranchId = branchId;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    _kotNote = '';
    _selectedCustomerId = null;
    _isWalkIn = true;
    _removedBillItems = [];
  }

  // Reset billing state
  void resetBillingState() {
    _billingBranchId = null;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    _kotNote = '';
    _selectedCustomerId = null;
    _isWalkIn = true;
    _removedBillItems = [];
    _permissions = [];
    _mergedTables = [];
    _selectedTable = null;
    _selectedTableName = null;
    notifyListeners();
  }

  // ==================== QUICK AMOUNT SUGGESTIONS ====================

  List<Map<String, dynamic>> getQuickAmountSuggestions({double? overrideTotal}) {
    final total = overrideTotal ?? totalAmount;
    List<Map<String, dynamic>> suggestions = [];
    Set<double> addedAmounts = {};

    void addSuggestion(double amount, String label) {
      amount = (amount * 100).round() / 100;
      if (!addedAmounts.contains(amount) && amount >= total) {
        addedAmounts.add(amount);
        suggestions.add({'amount': amount, 'label': label});
      }
    }

    addSuggestion(total, 'Exact');

    double next10 = ((total / 10).ceil() * 10.0);
    if (next10 == total) next10 += 10;
    if (next10 <= 500) addSuggestion(next10, '₹${next10.toStringAsFixed(0)}');

    double next50 = ((total / 50).ceil() * 50.0);
    if (next50 == total) next50 += 50;
    addSuggestion(next50, '₹${next50.toStringAsFixed(0)}');

    double next100 = ((total / 100).ceil() * 100.0);
    if (next100 == total) next100 += 100;
    addSuggestion(next100, '₹${next100.toStringAsFixed(0)}');

    double next500 = ((total / 500).ceil() * 500.0);
    if (next500 == total) next500 += 500;
    addSuggestion(next500, '₹${next500.toStringAsFixed(0)}');

    double next1000 = ((total / 1000).ceil() * 1000.0);
    if (next1000 == total) next1000 += 1000;
    addSuggestion(next1000, '₹${next1000.toStringAsFixed(0)}');

    if (total < 2000) addSuggestion(2000, '₹2000');
    if (total < 5000 && total > 2000) addSuggestion(5000, '₹5000');

    return suggestions.take(6).toList();
  }

  // ==================== PERMISSIONS ====================

  Future<void> fetchPermissions({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    try {
      LoaderOverlay.show(context);
      final response = await ApiProvider().get(
        "/api/Permission/my",
        requiresAuth: true,
      );

      if (response != null) {
        final jsonString = jsonEncode(response);
        _permissions = [getAllPermissionsFromJson(jsonString)];
        log("KOT: Fetched permissions: ${_permissions.length}");
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching permissions: $e');
      log('StackTrace: $stackTrace');
    } finally {
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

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

  void updateDiscount(int itemId, double discount) {
    if (!_cart.containsKey(itemId)) return;
    if (discount < 0) discount = 0;
    if (discount > 100) discount = 100;
    _cart[itemId]!.discount = discount;
    notifyListeners();
  }

  void updateItemNote(int itemId, String note) {
    if (!_cart.containsKey(itemId)) return;
    _cart[itemId]!.note = note;
    notifyListeners();
  }

  /// Get display name for an item
  String getItemDisplayName(Items item) {
    if (item.switchToRegionalLanguage == true &&
        item.regionalName != null &&
        item.regionalName!.isNotEmpty) {
      return item.regionalName!;
    }
    return item.itemName ?? 'Item';
  }

  // ==================== KOT PRINTER STATE ====================
  List<Map<String, dynamic>> _kotPrinters = [];
  List<Map<String, dynamic>> get kotPrinters => _kotPrinters;

  bool _isKotPrinterLoading = false;
  bool get isKotPrinterLoading => _isKotPrinterLoading;

  List<KotPrinterListResponseModel> _kotPrinterList = [];
  List<KotPrinterListResponseModel> get kotPrinterList => _kotPrinterList;

  bool _isFetchingKotPrinterList = false;
  bool get isFetchingKotPrinterList => _isFetchingKotPrinterList;

  // Categories for printer assignment (fetched from KOT categories API)
  List<PosCategory> _printerCategories = [];
  List<PosCategory> get printerCategories => _printerCategories;

  bool _isFetchingPrinterCategories = false;
  bool get isFetchingPrinterCategories => _isFetchingPrinterCategories;

  void setKotPrinters(List<Map<String, dynamic>> printers) {
    _kotPrinters = printers;
    notifyListeners();
  }

  /// Fetch categories for printer assignment dialog
  Future<void> fetchPrinterCategories({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isFetchingPrinterCategories = true;
    notifyListeners();

    try {
      String categoriesUrl = ApiEndpoint.kotCategories;
      if (_selectedBranchId != null) {
        categoriesUrl += "?branchId=$_selectedBranchId";
      }
      final response = await ApiProvider().get(
        categoriesUrl,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _printerCategories = PosCategory.fromJsonList(response);
        log('KOT: Fetched ${_printerCategories.length} categories for printer assignment');
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching printer categories: $e');
      log('StackTrace: $stackTrace');
    } finally {
      _isFetchingPrinterCategories = false;
      notifyListeners();
    }
  }

  /// Fetch KOT printers list for a branch
  Future<void> fetchKotPrinters({
    required BuildContext context,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) return;
    _isFetchingKotPrinterList = true;
    notifyListeners();

    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().get(
        '${ApiEndpoint.listKotPrinters}?branchId=$branchId',
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response is List) {
        _kotPrinterList = KotPrinterListResponseModel.fromJsonList(response);
        log('KOT: Fetched ${_kotPrinterList.length} printers for branch $branchId');
      } else {
        _kotPrinterList = [];
      }
    } catch (e, stackTrace) {
      LoaderOverlay.hide();
      log('KOT: Error fetching printer list: $e');
      log('StackTrace: $stackTrace');
      NotifySnackBar.show('Error loading printers', SnackBarType.Fail);
    } finally {
      _isFetchingKotPrinterList = false;
      notifyListeners();
    }
  }

  /// Save KOT printer with category assignments to backend API
  /// Returns null on success, or an error message string on failure.
  Future<String?> saveKotPrinter({
    required BuildContext context,
    required String name,
    required String address,
    required String connectionType,
    required String paperSize,
    required bool autoCut,
    required int printDensity,
    required int branchId,
    required List<int> categoryIds,
    bool isDefault = false,
    bool isKot = false,
    bool isPrintAll = false,
    bool isCash = false,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return 'Not available in offline mode';
    }
    _isKotPrinterLoading = true;
    notifyListeners();

    try {
      LoaderOverlay.show(context);

      final requestModel = SaveKotPrinterRequestModel(
        name: name,
        address: address,
        connectionType: connectionType,
        paperSize: paperSize,
        autoCut: autoCut,
        printDensity: printDensity,
        branchId: branchId,
        categoryIds: categoryIds,
        isDefault: isDefault,
        isKot: isKot,
        isPrintAll: isPrintAll,
        isCash: isCash,
      );

      final response = await ApiProvider().post(
        ApiEndpoint.saveKotPrinter,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isKotPrinterLoading = false;
      LoaderOverlay.hide();

      if (response != null && response is Map<String, dynamic>) {
        if (response.containsKey('error')) {
          log('KOT: Printer save error: ${response['error']}');
          notifyListeners();
          return _cleanErrorMessage(response['error']);
        }
        // If response only has 'message' and no 'id', treat as API error (e.g. 400/409)
        if (response.containsKey('message') && !response.containsKey('id')) {
          final msg = response['message'] as String? ?? '';
          if (msg.toLowerCase().contains('success')) {
            log('KOT: Printer saved successfully: $response');
            NotifySnackBar.show('Printer saved successfully', SnackBarType.Success);
            notifyListeners();
            return null;
          }
          log('KOT: Printer save error: $msg');
          notifyListeners();
          return _cleanErrorMessage(msg);
        }
      }
      if (response != null) {
        log('KOT: Printer saved successfully: $response');
        NotifySnackBar.show('Printer saved successfully', SnackBarType.Success);
        notifyListeners();
        return null;
      } else {
        notifyListeners();
        return 'Failed to save printer';
      }
    } on DioException catch (e) {
      log('KOT: Error saving printer: $e');
      _isKotPrinterLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        final msg = data['message'] ?? data['error'] ?? 'Error saving printer';
        return _cleanErrorMessage(msg);
      }
      return 'Error saving printer: ${e.toString()}';
    } catch (e) {
      log('KOT: Error saving printer: $e');
      _isKotPrinterLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return 'Error saving printer: ${e.toString()}';
    }
  }

  /// Returns null on success, or an error message string on failure.
  Future<String?> updateKotPrinter({
    required BuildContext context,
    required int printerId,
    required String name,
    required String address,
    required String connectionType,
    required String paperSize,
    required bool autoCut,
    required int printDensity,
    required int branchId,
    required List<int> categoryIds,
    bool isDefault = false,
    bool isKot = false,
    bool isPrintAll = false,
    bool isCash = false,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return 'Not available in offline mode';
    }
    _isKotPrinterLoading = true;
    notifyListeners();

    try {
      LoaderOverlay.show(context);

      final requestModel = SaveKotPrinterRequestModel(
        name: name,
        address: address,
        connectionType: connectionType,
        paperSize: paperSize,
        autoCut: autoCut,
        printDensity: printDensity,
        branchId: branchId,
        categoryIds: categoryIds,
        isDefault: isDefault,
        isKot: isKot,
        isPrintAll: isPrintAll,
        isCash: isCash,
      );

      final response = await ApiProvider().put(
        '${ApiEndpoint.updateKotPrinter}$printerId',
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isKotPrinterLoading = false;
      LoaderOverlay.hide();

      if (response != null && response is Map<String, dynamic>) {
        if (response.containsKey('error')) {
          log('KOT: Printer update error: ${response['error']}');
          notifyListeners();
          return _cleanErrorMessage(response['error']);
        }
        if (response.containsKey('message') && !response.containsKey('id')) {
          final msg = response['message'] as String? ?? '';
          if (msg.toLowerCase().contains('success')) {
            log('KOT: Printer updated successfully: $response');
            NotifySnackBar.show('Printer updated successfully', SnackBarType.Success);
            notifyListeners();
            return null;
          }
          log('KOT: Printer update error: $msg');
          notifyListeners();
          return _cleanErrorMessage(msg);
        }
      }
      if (response != null) {
        log('KOT: Printer updated successfully: $response');
        NotifySnackBar.show('Printer updated successfully', SnackBarType.Success);
        notifyListeners();
        return null;
      } else {
        notifyListeners();
        return 'Failed to update printer';
      }
    } on DioException catch (e) {
      log('KOT: Error updating printer: $e');
      _isKotPrinterLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        final msg = data['message'] ?? data['error'] ?? 'Error updating printer';
        return _cleanErrorMessage(msg);
      }
      return 'Error updating printer: ${e.toString()}';
    } catch (e) {
      log('KOT: Error updating printer: $e');
      _isKotPrinterLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return 'Error updating printer: ${e.toString()}';
    }
  }

  /// Delete KOT printer by id
  Future<bool> deleteKotPrinter({
    required BuildContext context,
    required int printerId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    _isKotPrinterLoading = true;
    notifyListeners();

    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().delete(
        '${ApiEndpoint.deleteKotPrinter}$printerId',
        requiresAuth: true,
      );

      _isKotPrinterLoading = false;
      LoaderOverlay.hide();

      log('KOT: Printer deleted successfully');
      NotifySnackBar.show('Printer deleted successfully', SnackBarType.Success);
      notifyListeners();
      return true;
    } catch (e) {
      log('KOT: Error deleting printer: $e');
      NotifySnackBar.show('Error deleting printer: ${e.toString()}', SnackBarType.Fail);
      _isKotPrinterLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return false;
    }
  }

  // ==================== RESET ====================
  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _orderTypes = [];
    _selectedOrderType = null;
    _tableList = [];
    _selectedTable = null;
    _selectedTableName = null;
    _isTableDropdownOpen = false;
    _isOrderTypeDropdownOpen = false;
    _isWaiterDropdownOpen = false;
    _posCategories = [];
    _posCategoryItems = [];
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _selectedCategoryId = 0;
    _isLoadingItems = false;
    _isSearchingApi = false;
    _apiSearchQuery = '';
    _selectedBranchId = null;
    _tableStatuses = [];
    _isFetchingTableStatuses = false;
    _cart.clear();
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    _kotNote = '';
    _selectedCustomerId = null;
    _isWalkIn = true;
    _permissions = [];
    _billingBranchId = null;
    notifyListeners();
  }

  void resetItemsAndCart() {
    _posCategories = [];
    _posCategoryItems = [];
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _selectedCategoryId = 0;
    _isLoadingItems = false;
    _isSearchingApi = false;
    _apiSearchQuery = '';
    _cart.clear();
    _selectedKotId = null;
    _selectedKotNo = null;
    notifyListeners();
  }

  // ==================== FETCH ORDER TYPES ====================
  Future<void> fetchOrderTypes() async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getOrderTypes,
        requiresAuth: true,
      );

      log("Order Types response ---> $response");

      if (response != null && response is List) {
        _orderTypes = response
            .map((e) => OrderTypeResponseModel.fromJson(e))
            .where((e) => e.isActive == true)
            .toList();

        // Sort by sortOrder
        _orderTypes
            .sort((a, b) => (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0));

        // Always auto-select the first order type
        if (_orderTypes.isNotEmpty) {
          _selectedOrderType = _orderTypes.first;
        }
      } else if (response != null &&
          response is Map &&
          response['error'] != null) {
        _errorMessage = response['error'].toString();
      }
    } on DioException catch (e) {
      log("DioException fetching order types: $e");
      _errorMessage = e.message ?? "Something went wrong";
    } catch (e) {
      log("Error fetching order types: $e");
      _errorMessage = "Something went wrong";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== FETCH TABLE STATUSES ====================
  Future<void> fetchTableStatuses({
    required int tableCount,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) return;
    _isFetchingTableStatuses = true;
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.kotTableStatuses}?tableCount=$tableCount&branchId=$branchId',
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _tableStatuses = TableStatusResponseModel.fromJsonList(response);
        log('KOT: Fetched ${_tableStatuses.length} table statuses for branch $branchId');
      } else {
        _tableStatuses = [];
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching table statuses: $e');
      log('StackTrace: $stackTrace');
      _tableStatuses = [];
    } finally {
      _isFetchingTableStatuses = false;
      notifyListeners();
    }
  }

  // ==================== FETCH CATEGORIES ====================
  Future<void> fetchPosCategories({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    notifyListeners();

    try {
      String categoriesUrl = ApiEndpoint.posCategories;
      if (_selectedBranchId != null) {
        categoriesUrl += "?branchId=$_selectedBranchId";
      }
      final response = await ApiProvider().get(
        categoriesUrl,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _posCategories = PosCategory.fromJsonList(response);
        log('KOT: Fetched ${_posCategories.length} POS categories');
      } else {
        log('KOT: Failed to fetch POS categories: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load categories');
        }
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching POS categories: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== FETCH KOT CATEGORIES ====================
  Future<void> fetchKotCategories({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    notifyListeners();

    try {
      String categoriesUrl = ApiEndpoint.kotCategories;
      if (_selectedBranchId != null) {
        categoriesUrl += "?branchId=$_selectedBranchId";
      }
      final response = await ApiProvider().get(
        categoriesUrl,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _posCategories = PosCategory.fromJsonList(response);
        log('KOT: Fetched ${_posCategories.length} KOT categories');
      } else {
        log('KOT: Failed to fetch KOT categories: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load categories');
        }
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching KOT categories: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== FETCH CATEGORY ITEMS ====================
  Future<void> fetchPosCategoryItems({
    required BuildContext context,
    required int categoryId,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (OfflineManager.isOffline) return;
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
      String url =
          "${ApiEndpoint.kotCategoryItems}$categoryId/items?page=$page&pageSize=$pageSize";
      if (_selectedBranchId != null) {
        url += "&branchId=$_selectedBranchId";
      }
      if (_selectedOrderType?.id != null) {
        url += "&orderTypeId=${_selectedOrderType!.id}";
      }
      final response = await ApiProvider().get(
        url,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        final activeItems = (parsed.data ?? []).where((item) => item.isActive == true).toList();
        if (loadMore) {
          _posCategoryItems.addAll(activeItems);
        } else {
          _posCategoryItems = activeItems;
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('KOT: Fetched ${parsed.data?.length ?? 0} items (${activeItems.length} active) for category $categoryId (page $page/$_totalPages)');
      } else {
        log('KOT: Failed to fetch category items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load items');
        }
      }
    } catch (e, stackTrace) {
      log('KOT: Error fetching category items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  // ==================== LOAD MORE ====================
  Future<void> loadMoreCategoryItems({required BuildContext context}) async {
    if (!_hasNextPage || _isLoadingItems) return;

    await kotSearchItems(
      context: context,
      query: _isSearchingApi ? _apiSearchQuery : '',
      categoryId: _selectedCategoryId,
      page: _currentPage + 1,
      loadMore: true,
    );
  }

  // ==================== KOT ITEMS SEARCH ====================
  /// Unified method: uses /api/Kot/items/search when a search query is
  /// provided, otherwise falls back to fetchPosCategoryItems for browsing.
  Future<void> kotSearchItems({
    required BuildContext context,
    String query = '',
    int? categoryId,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (OfflineManager.isOffline) return;
    // The KOT search API requires a non-empty search value.
    // When there is no query, fall back to the category items API.
    if (query.trim().isEmpty) {
      _isSearchingApi = false;
      _apiSearchQuery = '';
      await fetchPosCategoryItems(
        context: context,
        categoryId: categoryId ?? _selectedCategoryId,
        page: page,
        pageSize: pageSize,
        loadMore: loadMore,
      );
      return;
    }

    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _isSearchingApi = true;
      _apiSearchQuery = query;
      _selectedCategoryId = categoryId ?? _selectedCategoryId;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      // Build query parameters
      final Map<String, String> params = {
        'search': query.trim(),
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      };
      if (categoryId != null && categoryId > 0) {
        params['categoryId'] = categoryId.toString();
      }
      if (_selectedBranchId != null) {
        params['branchId'] = _selectedBranchId.toString();
      }
      if (_selectedOrderType?.id != null) {
        params['orderTypeId'] = _selectedOrderType!.id.toString();
      }

      final queryString = params.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final url = '${ApiEndpoint.kotItemsSearch}?$queryString';

      final response = await ApiProvider().get(
        url,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        final activeItems = (parsed.data ?? []).where((item) => item.isActive == true).toList();
        if (loadMore) {
          _posCategoryItems.addAll(activeItems);
        } else {
          _posCategoryItems = activeItems;
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('KOT: kotSearchItems query="$query" categoryId=$categoryId returned ${parsed.data?.length ?? 0} items (${activeItems.length} active) (page $page/$_totalPages)');
      } else {
        log('KOT: Failed to search items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to search items');
        }
      }
    } catch (e, stackTrace) {
      log('KOT: Error searching items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error searching items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  // ==================== LEGACY SEARCH (kept for backward compatibility) ====================
  Future<void> searchItemsApi({
    required BuildContext context,
    required String query,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    await kotSearchItems(
      context: context,
      query: query,
      categoryId: _selectedCategoryId,
      page: page,
      pageSize: pageSize,
      loadMore: loadMore,
    );
  }

  // ==================== CART OPERATIONS ====================
  void addToCart(Items item) {
    if (item.id == null) return;

    if (_cart.containsKey(item.id)) {
      _cart[item.id]!.quantity++;
    } else {
      _cart[item.id!] = KotCartItem(item: item, quantity: 1, categoryId: _selectedCategoryId);
    }
    notifyListeners();
  }

  void addVariantToCart(Items item, ItemVariant variant) {
    if (item.id == null || variant.id == null) return;
    final cartItemId = item.id! * 10000 + variant.id!;
    if (_cart.containsKey(cartItemId)) {
      _cart[cartItemId]!.quantity++;
    } else {
      _cart[cartItemId] = KotCartItem(item: item, variant: variant, quantity: 1, categoryId: _selectedCategoryId);
    }
    notifyListeners();
  }

  void setVariantItemQuantity(Items item, ItemVariant variant, double quantity) {
    if (item.id == null || variant.id == null) return;
    final cartItemId = item.id! * 10000 + variant.id!;
    if (quantity <= 0) {
      _cart.remove(cartItemId);
    } else {
      if (_cart.containsKey(cartItemId)) {
        _cart[cartItemId]!.quantity = quantity;
      } else {
        _cart[cartItemId] = KotCartItem(item: item, variant: variant, quantity: quantity, categoryId: _selectedCategoryId);
      }
    }
    notifyListeners();
  }

  void removeFromCart(int itemId) {
    if (_cart.containsKey(itemId)) {
      if (_cart[itemId]!.quantity > 1) {
        _cart[itemId]!.quantity--;
      } else {
        _cart.remove(itemId);
      }
      notifyListeners();
    }
  }

  double getItemQuantity(int? itemId) {
    if (itemId == null) return 0;
    return _cart[itemId]?.quantity ?? 0;
  }

  void setItemQuantity(int itemId, double quantity) {
    if (quantity <= 0) {
      _cart.remove(itemId);
    } else if (_cart.containsKey(itemId)) {
      _cart[itemId]!.quantity = quantity;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // ==================== GENERATE KOT ====================

  Future<Map<String, dynamic>?> generateKot({
    required BuildContext context,
    String? customerName,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      final items = _cart.values.map((cartItem) {
        return KotItemDetail(
          itemId: cartItem.item.id,
          quantity: cartItem.quantity.toInt(),
          rate: cartItem.unitPrice,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: cartItem.isInclusive ? 'Inclusive' : 'Exclusive',
          variantId: cartItem.variant?.id,
          multiplier: null,
          note: cartItem.note.isNotEmpty ? cartItem.note : null,
        );
      }).toList();

      final requestModel = GenerateKotRequestModel(
        customerId: _isWalkIn ? null : _selectedCustomerId,
        customerName: customerName ?? 'Walk-in',
        branchId: _billingBranchId ?? _selectedBranchId,
        orderTypeId: _selectedOrderType?.id,
        tableNo: _mergedTables.isNotEmpty
            ? _mergedTables
            : (_selectedTable != null ? [_selectedTable!] : []),
        items: items,
        subtotal: subtotalAmount,
        tax: totalTax,
        total: totalAmount,
        billDate: DateTime.now().toIso8601String(),
        kotNote: _kotNote.isNotEmpty ? _kotNote : null,
      );

      final response = await ApiProvider().post(
        ApiEndpoint.generateKot,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to generate KOT',
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else {
          NotifySnackBar.show(
            message ?? 'KOT generated successfully',
            SnackBarType.Success,
          );
          log('Generate KOT Response: $responseMap');
          notifyListeners();
          return responseMap;
        }
      } else {
        NotifySnackBar.show('Failed to generate KOT', SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } on DioException catch (e) {
      log('DioException generating KOT: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network and try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your network.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    } catch (e) {
      log('Error generating KOT: $e');
      NotifySnackBar.show(
        'Error generating KOT: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // ==================== QUICK BILL ====================

  Future<Map<String, dynamic>?> quickBill({
    required BuildContext context,
    String? customerName,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      final items = _cart.values.map((cartItem) {
        return KotItemDetail(
          itemId: cartItem.item.id,
          quantity: cartItem.quantity.toInt(),
          rate: cartItem.unitPrice,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: cartItem.isInclusive ? 'Inclusive' : 'Exclusive',
          variantId: cartItem.variant?.id,
          multiplier: null,
          note: cartItem.note.isNotEmpty ? cartItem.note : null,
        );
      }).toList();

      // Prepare payment details (for split payment)
      List<QuickBillPaymentDetail>? paymentDetails;
      if (_selectedPaymentMethod == 'Split Payment' && _splitPayments.isNotEmpty) {
        paymentDetails = _splitPayments.map((payment) {
          return QuickBillPaymentDetail(
            paymentMethod: payment['paymentMethod'] as String,
            amount: (payment['amount'] as num).toDouble(),
          );
        }).toList();
      }

      final requestModel = QuickBillRequestModel(
        customerId: _isWalkIn ? null : _selectedCustomerId,
        customerName: customerName ?? 'Walk-in',
        branchId: _billingBranchId ?? _selectedBranchId,
        orderTypeId: _selectedOrderType?.id,
        tableNo: _mergedTables.isNotEmpty
            ? _mergedTables
            : (_selectedTable != null ? [_selectedTable!] : []),
        items: items,
        subtotal: subtotalAmount,
        tax: totalTax,
        total: totalAmount,
        billDate: DateTime.now().toIso8601String(),
        taxType: _taxType,
        invoiceDiscountPercent: _invoiceDiscountPercent,
        kotNote: _kotNote.isNotEmpty ? _kotNote : null,
        paymentMethod: _selectedPaymentMethod == 'Cash on Delivery' ? null : _selectedPaymentMethod,
        paymentDetails: paymentDetails,
        cashGiven: _selectedPaymentMethod == 'Cash' && _cashReceived > 0
            ? _cashReceived
            : null,
      );

      final isDeliveryOrder = (_selectedOrderType?.name ?? '').toLowerCase().contains('delivery');

      final response = await ApiProvider().post(
        isDeliveryOrder ? ApiEndpoint.quickBillDelivery : ApiEndpoint.quickBill,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to create Quick Bill',
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else {
          NotifySnackBar.show(
            message ?? 'Quick Bill created successfully',
            SnackBarType.Success,
          );
          log('Quick Bill Response: $responseMap');
          notifyListeners();
          return responseMap;
        }
      } else {
        NotifySnackBar.show('Failed to create Quick Bill', SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } on DioException catch (e) {
      log('DioException creating Quick Bill: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network and try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your network.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    } catch (e) {
      log('Error creating Quick Bill: $e');
      NotifySnackBar.show(
        'Error creating Quick Bill: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // ==================== ADD ITEMS TO EXISTING KOT ====================

  Future<bool> addItemsToKot({
    required BuildContext context,
    required int kotId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      final items = _cart.values.map((cartItem) {
        return KotItemDetail(
          itemId: cartItem.item.id,
          quantity: cartItem.quantity.toInt(),
          rate: cartItem.unitPrice,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: cartItem.isInclusive ? 'Inclusive' : 'Exclusive',
          variantId: cartItem.variant?.id,
          multiplier: null,
          note: cartItem.note.isNotEmpty ? cartItem.note : null,
        );
      }).toList();

      final body = {
        'items': items.map((item) => item.toJson()).toList(),
        'kotNote': _kotNote.isNotEmpty ? _kotNote : null,
      };

      final response = await ApiProvider().post(
        '${ApiEndpoint.addItemsToKot}$kotId/add-items',
        body: body,
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return false;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to add items to KOT',
            SnackBarType.Fail,
          );
          notifyListeners();
          return false;
        } else {
          NotifySnackBar.show(
            message ?? 'Items added to KOT successfully',
            SnackBarType.Success,
          );
          log('Add Items to KOT Response: $responseMap');
          // Clear cart and reset selected KOT after successful add
          _cart.clear();
          setSelectedKot(null, null);
          notifyListeners();
          return true;
        }
      } else {
        NotifySnackBar.show('Failed to add items to KOT', SnackBarType.Fail);
        notifyListeners();
        return false;
      }
    } on DioException catch (e) {
      log('DioException adding items to KOT: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network and try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your network.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return false;
    } catch (e) {
      log('Error adding items to KOT: $e');
      NotifySnackBar.show(
        'Error adding items to KOT: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return false;
    }
  }

  // ==================== UPDATE KOT ITEM STATUS ====================

  Future<bool> updateKotItemStatus({
    required BuildContext context,
    required int kotItemId,
    required String status,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      final response = await ApiProvider().patch(
        '${ApiEndpoint.kotItemStatus}$kotItemId/status',
        body: {'status': status},
        requiresAuth: true,
      );

      if (response != null) {
        log('KOT item status updated: $response');
        return true;
      } else {
        log('Failed to update KOT item status');
        return false;
      }
    } catch (e) {
      log('Error updating KOT item status: $e');
      return false;
    }
  }

  // ==================== CANCEL KOT ITEM ====================

  Future<bool> cancelKotItem({
    required BuildContext context,
    required int kotItemId,
    required int cancelQuantity,
    required String reason,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      final response = await ApiProvider().patch(
        '${ApiEndpoint.cancelKotItem}$kotItemId/cancel',
        body: {
          'cancelQuantity': cancelQuantity,
          'reason': reason,
        },
        requiresAuth: true,
      );

      if (response != null) {
        log('KOT item cancelled: $response');
        return true;
      } else {
        log('Failed to cancel KOT item');
        return false;
      }
    } catch (e) {
      log('Error cancelling KOT item: $e');
      return false;
    }
  }

  // ==================== FETCH TABLE KOTS ====================

  Future<TableKotsResponseModel?> fetchTableKots({
    required BuildContext context,
    required String tableNo,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) return null;
    try {
      _isLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());

      final response = await ApiProvider().get(
        '${ApiEndpoint.kotTableKots}?tableNo=$tableNo&branchId=$branchId',
        requiresAuth: true,
      );

      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());

      if (response != null && response is Map<String, dynamic>) {
        log('Fetch Table KOTs Response: $response');
        return TableKotsResponseModel.fromJson(response);
      } else {
        log('No response for fetchTableKots');
        return null;
      }
    } catch (e) {
      log('Error fetching table KOTs: $e');
      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
      return null;
    }
  }

  // ==================== FETCH KOT BY KOT NO ====================

  Future<Map<String, dynamic>?> fetchKotByKotNo({
    required BuildContext context,
    required String kotNo,
  }) async {
    if (OfflineManager.isOffline) return null;
    try {
      _isLoading = true;
      notifyListeners();

      final response = await ApiProvider().get(
        '${ApiEndpoint.getKotByKotNo}$kotNo',
        requiresAuth: true,
      );

      _isLoading = false;
      notifyListeners();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          log('Invalid response format for fetchKotByKotNo');
          return null;
        }
        log('Fetch KOT by KotNo Response: $responseMap');
        return responseMap;
      } else {
        log('No response for fetchKotByKotNo');
        return null;
      }
    } catch (e) {
      log('Error fetching KOT by KotNo: $e');
      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());
      return null;
    }
  }

  // ==================== GENERATE BILL ====================

  Future<Map<String, dynamic>?> generateBill({
    required BuildContext context,
    required int kotId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().post(
        ApiEndpoint.generateBill,
        body: {
          'kotId': kotId,
          'generateBillStatus': true,
        },
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        log('Bill generated: $response');
        NotifySnackBar.show('Bill generated successfully', SnackBarType.Success);
        notifyListeners();
        if (response is Map<String, dynamic>) {
          return response;
        }
        return {'success': true};
      } else {
        log('Failed to generate bill');
        NotifySnackBar.show('Failed to generate bill', SnackBarType.Fail);
        return null;
      }
    } catch (e) {
      log('Error generating bill: $e');
      LoaderOverlay.hide();
      NotifySnackBar.show('Error generating bill', SnackBarType.Fail);
      return null;
    }
  }

  // ==================== MERGE KOTS ====================

  Future<bool> mergeKots({
    required BuildContext context,
    required List<int> kotIds,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().post(
        ApiEndpoint.mergeKots,
        body: {'kotIds': kotIds},
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        log('KOTs merged: $kotIds');
        NotifySnackBar.show('KOTs merged successfully', SnackBarType.Success);
        return true;
      } else {
        log('Failed to merge KOTs');
        NotifySnackBar.show('Failed to merge KOTs', SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log('Error merging KOTs: $e');
      LoaderOverlay.hide();
      NotifySnackBar.show('Error merging KOTs', SnackBarType.Fail);
      return false;
    }
  }

  // ==================== DELETE KOT ====================

  Future<bool> deleteKot({
    required BuildContext context,
    required int kotId,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      LoaderOverlay.show(context);

      final response = await ApiProvider().delete(
        '${ApiEndpoint.deleteKot}$kotId',
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      log('KOT deleted: $kotId');
      NotifySnackBar.show('KOT deleted successfully', SnackBarType.Success);
      return true;
    } catch (e) {
      log('Error deleting KOT: $e');
      LoaderOverlay.hide();
      NotifySnackBar.show('Error deleting KOT', SnackBarType.Fail);
      return false;
    }
  }

  // ==================== UPDATE KOT STATUS ==

  Future<bool> updateKotStatus({
    required BuildContext context,
    required int kotId,
    required String status,
    List<String>? kotBatch,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      final body = <String, dynamic>{'status': status};
      if (kotBatch != null) body['kotBatch'] = kotBatch;
      final response = await ApiProvider().patch(
        '${ApiEndpoint.updateKotStatus}$kotId/status',
        body: body,
        requiresAuth: true,
      );

      if (response != null) {
        log('KOT status updated: $response');
        return true;
      } else {
        log('Failed to update KOT status');
        return false;
      }
    } catch (e) {
      log('Error updating KOT status: $e');
      return false;
    }
  }

  // ==================== CHANGE KOT TABLE ====================
  Future<bool> changeKotTable({
    required int kotId,
    required List<String> newTableNo,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      final response = await ApiProvider().patch(
        '${ApiEndpoint.changeKotTable}$kotId/change-table',
        body: {'newTableNo': newTableNo},
        requiresAuth: true,
      );

      if (response != null) {
        log('KOT table changed: $response');
        return true;
      } else {
        log('Failed to change KOT table');
        return false;
      }
    } catch (e) {
      log('Error changing KOT table: $e');
      return false;
    }
  }

  // ==================== GENERATED BILLS ====================
  bool _isFetchingGeneratedBills = false;
  bool get isFetchingGeneratedBills => _isFetchingGeneratedBills;

  String? _generatedBillsError;
  String? get generatedBillsError => _generatedBillsError;

  GeneratedBillsResponseModel? _generatedBillsData;
  GeneratedBillsResponseModel? get generatedBillsData => _generatedBillsData;

  List<GeneratedBill> get generatedBills => _generatedBillsData?.bills ?? [];

  Future<void> fetchGeneratedBills({required int branchId}) async {
    if (OfflineManager.isOffline) return;
    _isFetchingGeneratedBills = true;
    _generatedBillsError = null;
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.generatedBills}?branchId=$branchId',
        requiresAuth: true,
      );

      log("Generated Bills response ---> $response");

      if (response != null && response is Map<String, dynamic>) {
        _generatedBillsData = GeneratedBillsResponseModel.fromJson(response);
        log("Generated Bills count ---> ${_generatedBillsData?.totalBills}");
      } else {
        _generatedBillsData = null;
      }
    } on DioException catch (e) {
      log("DioException fetching generated bills: $e");
      _generatedBillsError = e.message ?? "Something went wrong";
    } catch (e) {
      log("Error fetching generated bills: $e");
      _generatedBillsError = "Something went wrong";
    } finally {
      _isFetchingGeneratedBills = false;
      notifyListeners();
    }
  }

  void clearGeneratedBills() {
    _generatedBillsData = null;
    _generatedBillsError = null;
    _isFetchingGeneratedBills = false;
    _selectedGeneratedKotId = null;
    _generatedBillsSearchQuery = '';
    notifyListeners();
  }

  // ==================== GENERATED BILL SELECTION ====================
  int? _selectedGeneratedKotId;
  int? get selectedGeneratedKotId => _selectedGeneratedKotId;

  GeneratedBill? get selectedGeneratedBill {
    if (_selectedGeneratedKotId == null) return null;
    try {
      return generatedBills.firstWhere(
        (b) => b.kotId == _selectedGeneratedKotId,
      );
    } catch (_) {
      return null;
    }
  }

  void selectGeneratedBill(int? kotId) {
    _selectedGeneratedKotId =
        _selectedGeneratedKotId == kotId ? null : kotId;

    // Store original quantities when selecting a bill
    if (_selectedGeneratedKotId != null) {
      final bill = selectedGeneratedBill;
      if (bill != null && bill.items != null) {
        _originalItemQuantities = {};
        for (final item in bill.items!) {
          if (item.kotItemId != null) {
            _originalItemQuantities[item.kotItemId!] = item.quantity ?? 0.0;
          }
        }
      }
    } else {
      _originalItemQuantities = {};
    }

    notifyListeners();
  }

  // Original item quantities map
  Map<int, double> _originalItemQuantities = {};

  double getOriginalQuantity(int kotItemId) {
    return _originalItemQuantities[kotItemId] ?? 0.0;
  }

  void clearSelectedGeneratedBill() {
    _selectedGeneratedKotId = null;
    _removedBillItems = [];
    _originalItemQuantities = {};
    notifyListeners();
  }

  /// Inject a delivery/takeaway order as a generated bill so BillGenerateScreen can settle it.
  void selectDeliveryOrderAsBill(TakeawayOrderResponseModel order) {
    final bill = GeneratedBill(
      kotId: order.id,
      kotNo: order.kotNo,
      tableNo: null,
      status: order.takeawayStatus,
      kotNote: order.kotNote,
      customerId: order.customerId,
      customerName: order.customerName,
      orderTypeId: order.orderTypeId,
      orderTypeName: order.orderTypeName,
      createdAt: order.createdAt,
      subtotal: order.subtotal,
      tax: order.tax,
      total: order.total,
      paymentStatus: order.paymentStatus,
      paymentMethod: order.paymentMethod,
      invoiceNumber: order.invoiceNumber,
      isQuickBill: false,
      isDelivery: true,
      salesHeaderId: order.salesHeaderId,
      branchId: order.branchId,
      items: order.items?.map((item) => GeneratedBillItem(
        kotItemId: item.id,
        itemId: item.itemId,
        kotbatch: item.kotBatch,
        itemName: item.itemName,
        quantity: (item.quantity ?? 0).toDouble(),
        rate: item.rate,
        discountPercent: item.discountPercent,
        taxPercent: item.taxPercent,
        tax: item.tax,
        amount: item.amount,
        variantName: item.variantName,
        note: item.note,
        status: item.status,
      )).toList(),
    );

    // Inject bill into the generated bills list
    _generatedBillsData ??= GeneratedBillsResponseModel(bills: []);
    _generatedBillsData!.branchId ??= order.branchId;
    _generatedBillsData!.bills ??= [];
    final existingIndex = generatedBills.indexWhere((b) => b.kotId == order.id);
    if (existingIndex >= 0) {
      _generatedBillsData!.bills![existingIndex] = bill;
    } else {
      _generatedBillsData!.bills!.add(bill);
    }

    // Select it (force-set, not toggle, to avoid deselecting on repeated taps)
    _selectedGeneratedKotId = order.id;
    if (bill.items != null) {
      _originalItemQuantities = {};
      for (final item in bill.items!) {
        if (item.kotItemId != null) {
          _originalItemQuantities[item.kotItemId!] = item.quantity ?? 0.0;
        }
      }
    }
    _removedBillItems = [];
    notifyListeners();
  }

  // ==================== REMOVED BILL ITEMS TRACKING ====================

  List<Map<String, dynamic>> _removedBillItems = [];
  List<Map<String, dynamic>> get removedBillItems => _removedBillItems;

  void addRemovedBillItem({
    required int kotItemId,
    required double quantity,
    required String reason,
    String itemName = '',
    int? itemId,
    String? kotbatch,
    double? rate,
    double? discountPercent,
    double? taxPercent,
    String? variantName,
    String? note,
    String? status,
  }) {
    // Check if this kotItemId already exists in removed items
    final existingIndex = _removedBillItems.indexWhere(
      (item) => item['kotItemId'] == kotItemId,
    );
    if (existingIndex != -1) {
      // Update existing entry quantity and reason
      _removedBillItems[existingIndex]['quantity'] =
          (_removedBillItems[existingIndex]['quantity'] as num).toDouble() + quantity;
      _removedBillItems[existingIndex]['reason'] = reason;
    } else {
      _removedBillItems.add({
        'kotItemId': kotItemId,
        'quantity': quantity,
        'reason': reason,
        'itemName': itemName,
        'itemId': itemId,
        'kotbatch': kotbatch,
        'rate': rate,
        'discountPercent': discountPercent,
        'taxPercent': taxPercent,
        'variantName': variantName,
        'note': note,
        'status': status,
      });
    }
    notifyListeners();
  }

  void clearRemovedBillItems() {
    _removedBillItems = [];
    notifyListeners();
  }

  void revertRemovedItem(int kotItemId) {
    final bill = selectedGeneratedBill;
    if (bill == null || bill.items == null) return;

    final removedIndex = _removedBillItems.indexWhere(
      (item) => item['kotItemId'] == kotItemId,
    );
    if (removedIndex == -1) return;

    final removedItem = _removedBillItems[removedIndex];
    final revertQty = (removedItem['quantity'] as num?)?.toDouble() ?? 0.0;

    // Check if the item still exists in the bill (partial removal case)
    final existingIndex = bill.items!.indexWhere(
      (item) => item.kotItemId == kotItemId,
    );

    if (existingIndex != -1) {
      // Item still exists — add the removed quantity back
      final item = bill.items![existingIndex];
      final newQty = (item.quantity ?? 0.0) + revertQty;
      item.quantity = newQty;

      // Recalculate item totals
      final rate = item.rate ?? 0.0;
      final discountPercent = item.discountPercent ?? 0.0;
      final taxPercent = item.taxPercent ?? 0.0;
      final baseAmount = rate * newQty;
      final discountAmount = baseAmount * (discountPercent / 100);
      final afterDiscount = baseAmount - discountAmount;
      final taxAmount = afterDiscount * (taxPercent / 100);
      item.tax = taxAmount;
      item.amount = afterDiscount + taxAmount;
    } else {
      // Item was fully removed — reconstruct and add back
      final rate = (removedItem['rate'] as num?)?.toDouble() ?? 0.0;
      final discountPercent = (removedItem['discountPercent'] as num?)?.toDouble() ?? 0.0;
      final taxPercent = (removedItem['taxPercent'] as num?)?.toDouble() ?? 0.0;

      final baseAmount = rate * revertQty;
      final discountAmount = baseAmount * (discountPercent / 100);
      final afterDiscount = baseAmount - discountAmount;
      final taxAmount = afterDiscount * (taxPercent / 100);

      final restoredItem = GeneratedBillItem(
        kotItemId: kotItemId,
        itemId: removedItem['itemId'] as int?,
        kotbatch: removedItem['kotbatch'] as String?,
        itemName: removedItem['itemName'] as String? ?? 'Unknown Item',
        quantity: revertQty,
        rate: rate,
        discountPercent: discountPercent,
        taxPercent: taxPercent,
        tax: taxAmount,
        amount: afterDiscount + taxAmount,
        variantName: removedItem['variantName'] as String?,
        note: removedItem['note'] as String?,
        status: removedItem['status'] as String?,
      );

      bill.items!.add(restoredItem);
    }

    // Remove from removed items list
    _removedBillItems.removeAt(removedIndex);

    _recalculateBillTotals(bill);
    notifyListeners();
  }

  // ==================== GENERATED BILL ITEM ACTIONS ====================

  void updateGeneratedBillItemQuantity(int kotItemId, double newQuantity, {String reason = ''}) {
    final bill = selectedGeneratedBill;
    if (bill == null || bill.items == null) return;

    final itemIndex =
        bill.items!.indexWhere((item) => item.kotItemId == kotItemId);
    if (itemIndex == -1) return;

    if (newQuantity <= 0) {
      removeGeneratedBillItem(kotItemId, reason: reason);
      return;
    }

    // Track the quantity reduction
    final oldQuantity = bill.items![itemIndex].quantity ?? 0.0;
    if (newQuantity < oldQuantity && reason.isNotEmpty) {
      final removedQty = oldQuantity - newQuantity;
      final trackedItem = bill.items![itemIndex];
      addRemovedBillItem(
        kotItemId: kotItemId,
        quantity: removedQty,
        reason: reason,
        itemName: trackedItem.itemName ?? 'Unknown Item',
        itemId: trackedItem.itemId,
        kotbatch: trackedItem.kotbatch,
        rate: trackedItem.rate,
        discountPercent: trackedItem.discountPercent,
        taxPercent: trackedItem.taxPercent,
        variantName: trackedItem.variantName,
        note: trackedItem.note,
        status: trackedItem.status,
      );
    } else if (newQuantity > oldQuantity) {
      // Quantity increased — reduce or remove from removed items list
      final addedBackQty = newQuantity - oldQuantity;
      final removedIndex = _removedBillItems.indexWhere(
        (item) => item['kotItemId'] == kotItemId,
      );
      if (removedIndex != -1) {
        final currentRemovedQty =
            (_removedBillItems[removedIndex]['quantity'] as num).toDouble();
        if (addedBackQty >= currentRemovedQty) {
          // Fully restored — remove from removed items list
          _removedBillItems.removeAt(removedIndex);
        } else {
          // Partially restored — reduce the removed quantity
          _removedBillItems[removedIndex]['quantity'] =
              currentRemovedQty - addedBackQty;
        }
      }
    }

    final item = bill.items![itemIndex];
    item.quantity = newQuantity;
    // Recalculate item amount: rate * quantity
    final rate = item.rate ?? 0.0;
    final discountPercent = item.discountPercent ?? 0.0;
    final taxPercent = item.taxPercent ?? 0.0;

    final baseAmount = rate * newQuantity;
    final discountAmount = baseAmount * (discountPercent / 100);
    final afterDiscount = baseAmount - discountAmount;
    final taxAmount = afterDiscount * (taxPercent / 100);

    item.tax = taxAmount;
    item.amount = afterDiscount + taxAmount;

    _recalculateBillTotals(bill);
    notifyListeners();
  }

  void removeGeneratedBillItem(int kotItemId, {String reason = ''}) {
    final bill = selectedGeneratedBill;
    if (bill == null || bill.items == null) return;

    final item = bill.items!.firstWhere(
      (item) => item.kotItemId == kotItemId,
      orElse: () => GeneratedBillItem(),
    );

    if (item.kotItemId != null) {
      // Track the removed item for the API
      addRemovedBillItem(
        kotItemId: kotItemId,
        quantity: item.quantity ?? 0,
        reason: reason,
        itemName: item.itemName ?? 'Unknown Item',
        itemId: item.itemId,
        kotbatch: item.kotbatch,
        rate: item.rate,
        discountPercent: item.discountPercent,
        taxPercent: item.taxPercent,
        variantName: item.variantName,
        note: item.note,
        status: item.status,
      );
    }

    bill.items!.removeWhere((item) => item.kotItemId == kotItemId);

    _recalculateBillTotals(bill);
    notifyListeners();
  }

  void _recalculateBillTotals(GeneratedBill bill) {
    final items = bill.items ?? [];
    double subtotal = 0;
    double tax = 0;

    for (final item in items) {
      final rate = item.rate ?? 0.0;
      final qty = item.quantity ?? 0.0;
      final discountPercent = item.discountPercent ?? 0.0;
      final baseAmount = rate * qty;
      final discountAmount = baseAmount * (discountPercent / 100);
      final afterDiscount = baseAmount - discountAmount;
      subtotal += afterDiscount;
      tax += item.tax ?? 0.0;
    }

    bill.subtotal = subtotal;
    bill.tax = tax;
    bill.total = subtotal + tax;
  }

  // ==================== GENERATE BILL FROM KOT ====================

  Future<Map<String, dynamic>?> generateBillFromKot({
    required BuildContext context,
    required GeneratedBill bill,
    required String taxType,
    required String? paymentMethod,
    required List<Map<String, dynamic>> splitPayments,
    double invoiceDiscountPercent = 0.0,
    double? cashGiven,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      final items = (bill.items ?? []).map((item) {
        return KotItemDetail(
          itemId: item.itemId,
          quantity: (item.quantity ?? 0).toInt(),
          rate: item.rate,
          discountPercent: item.discountPercent,
          tax: item.tax,
          amount: item.amount,
          gstType: taxType == 'IGST' ? 'Exclusive' : 'Inclusive',
          note: item.note,
        );
      }).toList();

      // Prepare payment details for split payment
      List<QuickBillPaymentDetail>? paymentDetails;
      if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
        paymentDetails = splitPayments.map((payment) {
          return QuickBillPaymentDetail(
            paymentMethod: payment['paymentMethod'] as String,
            amount: (payment['amount'] as num).toDouble(),
          );
        }).toList();
      }

      final subtotal = bill.subtotal ?? 0.0;
      final tax = bill.tax ?? 0.0;
      final totalBeforeDiscount = subtotal + tax;
      final discountAmount = (totalBeforeDiscount * invoiceDiscountPercent) / 100;
      final total = totalBeforeDiscount - discountAmount;

      final requestModel = QuickBillRequestModel(
        customerId: bill.customerId,
        customerName: bill.customerName ?? 'Walk-in',
        branchId: _billingBranchId ?? _selectedBranchId,
        orderTypeId: bill.orderTypeId,
        tableNo: bill.tableNo != null && bill.tableNo!.isNotEmpty
            ? [bill.tableNo!]
            : [],
        items: items,
        subtotal: subtotal,
        tax: tax,
        total: total,
        billDate: DateTime.now().toIso8601String(),
        taxType: taxType,
        invoiceDiscountPercent: invoiceDiscountPercent,
        kotNote: bill.kotNote,
        paymentMethod: paymentMethod,
        paymentDetails: paymentDetails,
        cashGiven: paymentMethod == 'Cash' && (cashGiven ?? 0) > 0
            ? cashGiven
            : null,
      );

      final body = requestModel.toJson();
      // Include kotId so the server links this bill to the existing KOT
      body['kotId'] = bill.kotId;

      final response = await ApiProvider().post(
        ApiEndpoint.generateBillFromKot,
        body: body,
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to generate bill',
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else {
          NotifySnackBar.show(
            message ?? 'Bill generated successfully',
            SnackBarType.Success,
          );
          log('Generate Bill Response: $responseMap');
          notifyListeners();
          return responseMap;
        }
      } else {
        NotifySnackBar.show('Failed to generate bill', SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } on DioException catch (e) {
      log('DioException generating bill: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network and try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your network.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    } catch (e) {
      log('Error generating bill: $e');
      NotifySnackBar.show(
        'Error generating bill: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // ==================== SETTLE DELIVERY ORDER ====================

  Future<Map<String, dynamic>?> settleDeliveryOrder({
    required BuildContext context,
    required GeneratedBill bill,
    required String taxType,
    required String? paymentMethod,
    required List<Map<String, dynamic>> splitPayments,
    double invoiceDiscountPercent = 0.0,
    double? cashGiven,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    if (bill.salesHeaderId == null) {
      NotifySnackBar.show('Sale ID not found for this delivery order', SnackBarType.Fail);
      return null;
    }

    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      final items = (bill.items ?? []).map((item) {
        return ItemDetail(
          itemId: item.itemId,
          quantity: item.quantity,
          rate: item.rate,
          discountPercent: item.discountPercent,
          tax: item.tax,
          amount: item.amount,
          gstType: taxType == 'IGST' ? 'Exclusive' : 'Inclusive',
        );
      }).toList();

      List<PaymentDetail>? paymentDetails;
      if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
        paymentDetails = splitPayments.map((payment) {
          return PaymentDetail(
            paymentMethod: payment['paymentMethod'] as String,
            amount: (payment['amount'] as num).toDouble(),
          );
        }).toList();
      }

      final subtotal = bill.subtotal ?? 0.0;
      final tax = bill.tax ?? 0.0;
      final totalBeforeDiscount = subtotal + tax;
      final discountAmount = (totalBeforeDiscount * invoiceDiscountPercent) / 100;
      final total = totalBeforeDiscount - discountAmount;

      final requestModel = AddPosSalesRequestModel(
        customerId: bill.customerId ?? 0,
        branchId: bill.branchId ?? _billingBranchId ?? _selectedBranchId,
        taxType: taxType,
        items: items,
        paymentMethod: paymentMethod,
        paymentDetails: paymentDetails,
        subtotal: subtotal,
        tax: tax,
        total: total,
        cashGiven: paymentMethod == 'Cash' && (cashGiven ?? 0) > 0
            ? cashGiven
            : null,
        billDate: DateTime.now().toIso8601String(),
        invoiceDiscountPercent: invoiceDiscountPercent,
      );

      final response = await ApiProvider().put(
        '${ApiEndpoint.getPosSaleById}${bill.salesHeaderId}',
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to settle delivery order',
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else {
          NotifySnackBar.show(
            message ?? 'Delivery order settled successfully',
            SnackBarType.Success,
          );
          log('Settle Delivery Order Response: $responseMap');
          notifyListeners();
          return responseMap;
        }
      } else {
        NotifySnackBar.show('Failed to settle delivery order', SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } on DioException catch (e) {
      log('DioException settling delivery order: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    } catch (e) {
      log('Error settling delivery order: $e');
      NotifySnackBar.show(
        'Error: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // ==================== SETTLE BILL ====================

  Future<Map<String, dynamic>?> settleBill({
    required BuildContext context,
    required GeneratedBill bill,
    required String taxType,
    required String? paymentMethod,
    required List<Map<String, dynamic>> splitPayments,
    double invoiceDiscountPercent = 0.0,
    double? cashGiven,
    List<Map<String, dynamic>>? removeItems,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return null;
    }
    try {
      _isLoading = true;
      notifyListeners();
      LoaderOverlay.show(context);

      // Build payment details for split payment
      List<Map<String, dynamic>>? paymentDetails;
      if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
        paymentDetails = splitPayments.map((payment) {
          return {
            'paymentMethod': payment['paymentMethod'] as String,
            'amount': (payment['amount'] as num).toDouble(),
          };
        }).toList();
      }

      final body = <String, dynamic>{
        'kotIds': [bill.kotId],
        'customerId': _selectedCustomerId ?? bill.customerId ?? 0,
        'branchId': _billingBranchId ?? _selectedBranchId ?? _generatedBillsData?.branchId ?? 0,
        'paymentMethod': paymentMethod,
        'paymentDetails': paymentDetails ?? [],
        'cashGiven': paymentMethod == 'Cash' && (cashGiven ?? 0) > 0
            ? cashGiven
            : 0,
        'billDate': DateTime.now().toUtc().toIso8601String(),
        'taxType': taxType,
        'invoiceDiscountPercent': invoiceDiscountPercent,
        'removeItems': removeItems ?? [],
      };

      log('Settle Bill Request Body: $body');

      final response = await ApiProvider().post(
        ApiEndpoint.settleBill,
        body: body,
        requiresAuth: true,
      );

      _isLoading = false;
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show('Invalid response format', SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? 'Failed to settle bill',
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else {
          NotifySnackBar.show(
            message ?? 'Bill settled successfully',
            SnackBarType.Success,
          );
          log('Settle Bill Response: $responseMap');
          notifyListeners();
          return responseMap;
        }
      } else {
        NotifySnackBar.show('Failed to settle bill', SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } on DioException catch (e) {
      log('DioException settling bill: $e');
      String errorMessage;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Connection timed out. Please check your network and try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Unable to connect to server. Please check your network.';
      } else {
        errorMessage = 'Network error: ${e.message}';
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    } catch (e) {
      log('Error settling bill: $e');
      NotifySnackBar.show(
        'Error settling bill: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // ==================== GENERATED BILLS SEARCH ====================
  String _generatedBillsSearchQuery = '';
  String get generatedBillsSearchQuery => _generatedBillsSearchQuery;

  void setGeneratedBillsSearchQuery(String query) {
    _generatedBillsSearchQuery = query;
    notifyListeners();
  }

  List<GeneratedBill> get filteredGeneratedBills {
    final bills = generatedBills;
    if (_generatedBillsSearchQuery.isEmpty) return bills;
    final query = _generatedBillsSearchQuery.toLowerCase();
    return bills.where((bill) {
      final kotNo = (bill.kotNo ?? '').toLowerCase();
      final tableNo = (bill.tableNo ?? '').toLowerCase();
      final customer = (bill.customerName ?? '').toLowerCase();
      final orderType = (bill.orderTypeName ?? '').toLowerCase();
      return kotNo.contains(query) ||
          tableNo.contains(query) ||
          customer.contains(query) ||
          orderType.contains(query);
    }).toList();
  }

  // ==================== UNBILLED KOTS (ALL TABLES) ====================
  bool _isFetchingUnbilledKots = false;
  bool get isFetchingUnbilledKots => _isFetchingUnbilledKots;

  String? _unbilledKotsError;
  String? get unbilledKotsError => _unbilledKotsError;

  List<UnbilledKot> _unbilledKots = [];
  List<UnbilledKot> get unbilledKots => _unbilledKots;

  String _unbilledKotsSearchQuery = '';
  String get unbilledKotsSearchQuery => _unbilledKotsSearchQuery;

  void setUnbilledKotsSearchQuery(String query) {
    _unbilledKotsSearchQuery = query;
    notifyListeners();
  }

  List<UnbilledKot> get filteredUnbilledKots {
    if (_unbilledKotsSearchQuery.isEmpty) return _unbilledKots;
    final query = _unbilledKotsSearchQuery.toLowerCase();
    return _unbilledKots.where((kot) {
      final kotNo = (kot.kotNo ?? '').toLowerCase();
      final tableNo = (kot.tableNo ?? '').toLowerCase();
      final customer = (kot.customerName ?? '').toLowerCase();
      final orderType = (kot.orderTypeName ?? '').toLowerCase();
      final invoiceNo = (kot.invoiceNumber ?? '').toLowerCase();
      return kotNo.contains(query) ||
          tableNo.contains(query) ||
          customer.contains(query) ||
          orderType.contains(query) ||
          invoiceNo.contains(query);
    }).toList();
  }

  Future<void> fetchUnbilledKots({
    required int branchId,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) return;
    _isFetchingUnbilledKots = true;
    _unbilledKotsError = null;
    notifyListeners();

    try {
      String url = '${ApiEndpoint.unbilledKots}$branchId';
      final queryParams = <String>[];
      if (fromDate != null) queryParams.add('fromDate=$fromDate');
      if (toDate != null) queryParams.add('toDate=$toDate');
      if (queryParams.isNotEmpty) url += '?${queryParams.join('&')}';

      final response = await ApiProvider().get(
        url,
        requiresAuth: true,
      );

      log("Unbilled KOTs response ---> $response");

      if (response != null && response is Map<String, dynamic>) {
        final kotsList = response['kots'];
        if (kotsList is List) {
          _unbilledKots = kotsList
              .map((e) => UnbilledKot.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        } else {
          _unbilledKots = [];
        }
      } else {
        _unbilledKots = [];
      }
    } on DioException catch (e) {
      log("DioException fetching unbilled KOTs: $e");
      _unbilledKotsError = e.message ?? "Something went wrong";
    } catch (e) {
      log("Error fetching unbilled KOTs: $e");
      _unbilledKotsError = "Something went wrong";
    } finally {
      _isFetchingUnbilledKots = false;
      notifyListeners();
    }
  }

  void clearUnbilledKots() {
    _unbilledKots = [];
    _unbilledKotsError = null;
    _isFetchingUnbilledKots = false;
    _unbilledKotsSearchQuery = '';
    notifyListeners();
  }

  // ==================== TAKEAWAY ORDERS ====================
  bool _isFetchingTakeawayOrders = false;
  bool get isFetchingTakeawayOrders => _isFetchingTakeawayOrders;

  String? _takeawayOrdersError;
  String? get takeawayOrdersError => _takeawayOrdersError;

  List<TakeawayOrderResponseModel> _takeawayOrders = [];
  List<TakeawayOrderResponseModel> get takeawayOrders => _takeawayOrders;

  String _takeawaySearchQuery = '';
  String get takeawaySearchQuery => _takeawaySearchQuery;

  void setTakeawaySearchQuery(String query) {
    _takeawaySearchQuery = query;
    notifyListeners();
  }

  List<TakeawayOrderResponseModel> get filteredTakeawayOrders {
    if (_takeawaySearchQuery.isEmpty) return _takeawayOrders;
    final query = _takeawaySearchQuery.toLowerCase();
    return _takeawayOrders.where((order) {
      final kotNo = (order.kotNo ?? '').toLowerCase();
      final customer = (order.customerName ?? '').toLowerCase();
      final invoiceNo = (order.invoiceNumber ?? '').toLowerCase();
      final status = (order.takeawayStatus ?? '').toLowerCase();
      return kotNo.contains(query) ||
          customer.contains(query) ||
          invoiceNo.contains(query) ||
          status.contains(query);
    }).toList();
  }

  Future<void> fetchTakeawayOrders({required int branchId}) async {
    if (OfflineManager.isOffline) return;
    _isFetchingTakeawayOrders = true;
    _takeawayOrdersError = null;
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.quickBillsTakeaway}?branchId=$branchId',
        requiresAuth: true,
      );

      log("Takeaway orders response ---> $response");

      if (response != null && response is List) {
        _takeawayOrders = response
            .map((e) => TakeawayOrderResponseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _takeawayOrders = [];
      }
    } on DioException catch (e) {
      log("DioException fetching takeaway orders: $e");
      _takeawayOrdersError = e.message ?? "Something went wrong";
    } catch (e) {
      log("Error fetching takeaway orders: $e");
      _takeawayOrdersError = "Something went wrong";
    } finally {
      _isFetchingTakeawayOrders = false;
      notifyListeners();
    }
  }

  void clearTakeawayOrders() {
    _takeawayOrders = [];
    _takeawayOrdersError = null;
    _isFetchingTakeawayOrders = false;
    _takeawaySearchQuery = '';
    notifyListeners();
  }

  Future<TakeawayOrderResponseModel?> fetchTakeawayOrderById({required int id}) async {
    if (OfflineManager.isOffline) return null;
    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.getTakeawayOrderById}$id',
        requiresAuth: true,
      );

      log('Takeaway order by ID response ---> $response');

      if (response != null && response is Map<String, dynamic>) {
        return TakeawayOrderResponseModel.fromJson(response);
      }
      return null;
    } catch (e) {
      log('Error fetching takeaway order by ID: $e');
      return null;
    }
  }

  Future<bool> updateTakeawayStatus({
    required BuildContext context,
    required int kotId,
    required String takeawayStatus,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      LoaderOverlay.show(context);
      final response = await ApiProvider().patch(
        '${ApiEndpoint.updateTakeawayStatus}$kotId/takeaway-status',
        body: {'takeawayStatus': takeawayStatus},
        requiresAuth: true,
      );
      LoaderOverlay.hide();
      log('Update takeaway status response ---> $response');
      return true;
    } on DioException catch (e) {
      LoaderOverlay.hide();
      log('DioException updating takeaway status: $e');
      if (context.mounted) {
        final msg = e.response?.data?['message'] ?? 'Failed to update status';
        NotifySnackBar.show( msg.toString(), SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      LoaderOverlay.hide();
      log('Error updating takeaway status: $e');
      if (context.mounted) {
        NotifySnackBar.show( 'Something went wrong', SnackBarType.Fail);
      }
      return false;
    }
  }

  // ==================== DELIVERY ORDERS ====================
  bool _isFetchingDeliveryOrders = false;
  bool get isFetchingDeliveryOrders => _isFetchingDeliveryOrders;

  String? _deliveryOrdersError;
  String? get deliveryOrdersError => _deliveryOrdersError;

  List<TakeawayOrderResponseModel> _deliveryOrders = [];
  List<TakeawayOrderResponseModel> get deliveryOrders => _deliveryOrders;

  String _deliverySearchQuery = '';
  String get deliverySearchQuery => _deliverySearchQuery;

  void setDeliverySearchQuery(String query) {
    _deliverySearchQuery = query;
    notifyListeners();
  }

  List<TakeawayOrderResponseModel> get filteredDeliveryOrders {
    if (_deliverySearchQuery.isEmpty) return _deliveryOrders;
    final query = _deliverySearchQuery.toLowerCase();
    return _deliveryOrders.where((order) {
      final kotNo = (order.kotNo ?? '').toLowerCase();
      final customer = (order.customerName ?? '').toLowerCase();
      final invoiceNo = (order.invoiceNumber ?? '').toLowerCase();
      final status = (order.takeawayStatus ?? '').toLowerCase();
      return kotNo.contains(query) ||
          customer.contains(query) ||
          invoiceNo.contains(query) ||
          status.contains(query);
    }).toList();
  }

  Future<void> fetchDeliveryOrders({required int branchId}) async {
    if (OfflineManager.isOffline) return;
    _isFetchingDeliveryOrders = true;
    _deliveryOrdersError = null;
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.quickBillsDelivery}?branchId=$branchId',
        requiresAuth: true,
      );

      log("Delivery orders response ---> $response");

      if (response != null && response is List) {
        _deliveryOrders = response
            .map((e) => TakeawayOrderResponseModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _deliveryOrders = [];
      }
    } on DioException catch (e) {
      log("DioException fetching delivery orders: $e");
      _deliveryOrdersError = e.message ?? "Something went wrong";
    } catch (e) {
      log("Error fetching delivery orders: $e");
      _deliveryOrdersError = "Something went wrong";
    } finally {
      _isFetchingDeliveryOrders = false;
      notifyListeners();
    }
  }

  void clearDeliveryOrders() {
    _deliveryOrders = [];
    _deliveryOrdersError = null;
    _isFetchingDeliveryOrders = false;
    _deliverySearchQuery = '';
    notifyListeners();
  }

  Future<TakeawayOrderResponseModel?> fetchDeliveryOrderById({required int id}) async {
    if (OfflineManager.isOffline) return null;
    try {
      final response = await ApiProvider().get(
        '${ApiEndpoint.getDeliveryOrderById}$id',
        requiresAuth: true,
      );

      log('Delivery order by ID response ---> $response');

      if (response != null && response is Map<String, dynamic>) {
        return TakeawayOrderResponseModel.fromJson(response);
      }
      return null;
    } catch (e) {
      log('Error fetching delivery order by ID: $e');
      return null;
    }
  }

  Future<bool> updateDeliveryStatus({
    required BuildContext context,
    required int kotId,
    required String deliveryStatus,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }
    try {
      LoaderOverlay.show(context);
      final response = await ApiProvider().patch(
        '${ApiEndpoint.updateDeliveryStatus}$kotId/delivery-status',
        body: {'deliveryStatus': deliveryStatus},
        requiresAuth: true,
      );
      LoaderOverlay.hide();
      log('Update delivery status response ---> $response');
      return true;
    } on DioException catch (e) {
      LoaderOverlay.hide();
      log('DioException updating delivery status: $e');
      if (context.mounted) {
        final msg = e.response?.data?['message'] ?? 'Failed to update status';
        NotifySnackBar.show(msg.toString(), SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      LoaderOverlay.hide();
      log('Error updating delivery status: $e');
      if (context.mounted) {
        NotifySnackBar.show('Something went wrong', SnackBarType.Fail);
      }
      return false;
    }
  }
}

class UnbilledKot {
  int? kotId;
  String? kotNo;
  String? tableNo;
  String? tableName;
  String? status;
  String? kotNote;
  String? customerName;
  int? orderTypeId;
  String? orderTypeName;
  String? waiterName;
  String? createdAt;
  int? minutesElapsed;
  double? subtotal;
  double? tax;
  double? total;
  String? kotType;
  String? paymentStatus;
  String? paymentMethod;
  bool? generateBillStatus;
  String? invoiceNumber;
  String? invoiceStatus;
  String? mergedKot;
  List<TableKotItem>? items;

  UnbilledKot({
    this.kotId,
    this.kotNo,
    this.tableNo,
    this.tableName,
    this.status,
    this.kotNote,
    this.customerName,
    this.orderTypeId,
    this.orderTypeName,
    this.waiterName,
    this.createdAt,
    this.minutesElapsed,
    this.subtotal,
    this.tax,
    this.total,
    this.kotType,
    this.paymentStatus,
    this.paymentMethod,
    this.generateBillStatus,
    this.invoiceNumber,
    this.invoiceStatus,
    this.mergedKot,
    this.items,
  });

  UnbilledKot.fromJson(Map<String, dynamic> json) {
    if (json["kotId"] is num) kotId = (json["kotId"] as num).toInt();
    if (json["kotNo"] is String) kotNo = json["kotNo"];
    if (json["tableNo"] is String) tableNo = json["tableNo"];
    if (json["tableName"] is String) tableName = json["tableName"];
    if (json["status"] is String) status = json["status"];
    if (json["kotNote"] is String) kotNote = json["kotNote"];
    if (json["customerName"] is String) customerName = json["customerName"];
    if (json["orderTypeId"] is num) orderTypeId = (json["orderTypeId"] as num).toInt();
    if (json["orderTypeName"] is String) orderTypeName = json["orderTypeName"];
    if (json["waiterName"] is String) waiterName = json["waiterName"];
    if (json["createdAt"] is String) createdAt = json["createdAt"];
    if (json["minutesElapsed"] is num) minutesElapsed = (json["minutesElapsed"] as num).toInt();
    if (json["subtotal"] is num) subtotal = (json["subtotal"] as num).toDouble();
    if (json["tax"] is num) tax = (json["tax"] as num).toDouble();
    if (json["total"] is num) total = (json["total"] as num).toDouble();
    if (json["kotType"] is String) kotType = json["kotType"];
    if (json["paymentStatus"] is String) paymentStatus = json["paymentStatus"];
    if (json["paymentMethod"] is String) paymentMethod = json["paymentMethod"];
    if (json["generateBillStatus"] is bool) generateBillStatus = json["generateBillStatus"];
    if (json["invoiceNumber"] is String) invoiceNumber = json["invoiceNumber"];
    if (json["invoiceStatus"] is String) invoiceStatus = json["invoiceStatus"];
    if (json["mergedKot"] is String) mergedKot = json["mergedKot"];
    if (json["items"] is List) {
      items = (json["items"] as List)
          .map((e) => TableKotItem.fromJson(e))
          .toList();
    }
  }
}
