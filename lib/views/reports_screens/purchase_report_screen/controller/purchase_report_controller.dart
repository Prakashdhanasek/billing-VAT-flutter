import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart' hide Item;
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/purchase_return_detail_report_model.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchasedaybook_model.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseItemDetails_model.dart'
    as itemDetails;
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseCategoryDetails_model.dart'
    as categoryDetails;
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/model/GetPurchaseManufactorDetails_model.dart'
    as manufacturerDetails;
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class PurchaseReportController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Expanded index for list items
  int? _expandedIndex;
  int? get expandedIndex => _expandedIndex;

  // Report type selection
  String? _selectedReportType;
  String? get selectedReportType => _selectedReportType;

  // Filter dates
  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  // Vendor filter
  String? _selectedVendorName;
  int? _selectedVendorId;
  String? get selectedVendorName => _selectedVendorName;
  int? get selectedVendorId => _selectedVendorId;

  // Branch filter
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Item filter
  String? _selectedItemName;
  int? _selectedItemId;
  String? get selectedItemName => _selectedItemName;
  int? get selectedItemId => _selectedItemId;

  // Items by branch for dropdown
  List<Items> _itemsByBranch = [];
  List<Items> get itemsByBranch => _itemsByBranch;

  // POS categories for filter dialog
  List<PosCategory> _posCategories = [];
  List<PosCategory> get posCategories => _posCategories;

  // Category filter
  String? _selectedCategoryName;
  int? _selectedCategoryId;
  String? get selectedCategoryName => _selectedCategoryName;
  int? get selectedCategoryId => _selectedCategoryId;

  // Manufacturer filter
  String? _selectedManufacturerName;
  int? _selectedManufacturerId;
  String? get selectedManufacturerName => _selectedManufacturerName;
  int? get selectedManufacturerId => _selectedManufacturerId;

  // Report types list
  final List<String> reportTypes = [
    'Purchase Day Book',
    'Purchase Item Details',
    'Purchase Category Details',
    'Purchase Manufacturer Details',
    'Purchase Return Detail',
  ];

  // Purchase Day Book data
  GetPurchasedaybook? _purchaseDaybookData;
  GetPurchasedaybook? get purchaseDaybookData => _purchaseDaybookData;

  // Purchase Day Book items list
  List<Item> get purchaseDaybookItems => _purchaseDaybookData?.items ?? [];

  // Summary data
  DaybookSummary? get purchaseDaybookSummary =>
      _purchaseDaybookData?.summary;

  // Get total purchases
  num get totalPurchases {
    if (_selectedReportType == 'Purchase Item Details') {
      return _purchaseItemDetailsData?.summary?.totalAmount ?? 0;
    }
    if (_selectedReportType == 'Purchase Category Details') {
      return _purchaseCategoryDetailsData?.summary?.totalAmount ?? 0;
    }
    if (_selectedReportType == 'Purchase Manufacturer Details') {
      return _purchaseManufacturerDetailsData?.summary?.totalAmount ?? 0;
    }
    if (_selectedReportType == 'Purchase Return Detail') {
      return purchaseReturnDetailTotalAmount;
    }
    return purchaseDaybookSummary?.totalBillAmount ?? 0;
  }

  // Get total tax paid
  num get totalTaxPaid => purchaseDaybookSummary?.totalTaxAmount ?? 0;

  // Get total transactions count
  int get totalTransactionsCount {
    if (_selectedReportType == 'Purchase Item Details') {
      return purchaseItemDetailsList.length;
    }
    if (_selectedReportType == 'Purchase Category Details') {
      return purchaseCategoryDetailsList.length;
    }
    if (_selectedReportType == 'Purchase Manufacturer Details') {
      return purchaseManufacturerDetailsList.length;
    }
    if (_selectedReportType == 'Purchase Return Detail') {
      return purchaseReturnDetailCount;
    }
    return purchaseDaybookItems.length;
  }

  // Get total quantity (for item/category/manufacturer details)
  num get totalQuantity {
    if (_selectedReportType == 'Purchase Category Details') {
      return _purchaseCategoryDetailsData?.summary?.totalQuantity ?? 0;
    }
    if (_selectedReportType == 'Purchase Manufacturer Details') {
      return _purchaseManufacturerDetailsData?.summary?.totalQuantity ?? 0;
    }
    return _purchaseItemDetailsData?.summary?.totalQuantity ?? 0;
  }

  // Purchase Item Details data
  itemDetails.GetPurchaseItemDetails? _purchaseItemDetailsData;
  itemDetails.GetPurchaseItemDetails? get purchaseItemDetailsData =>
      _purchaseItemDetailsData;

  // Purchase Item Details list
  List<itemDetails.Item> get purchaseItemDetailsList =>
      _purchaseItemDetailsData?.items ?? [];

  // Purchase Category Details data
  categoryDetails.GetPurchaseCategoryDetails? _purchaseCategoryDetailsData;
  categoryDetails.GetPurchaseCategoryDetails? get purchaseCategoryDetailsData =>
      _purchaseCategoryDetailsData;

  // Purchase Category Details list
  List<categoryDetails.Item> get purchaseCategoryDetailsList =>
      _purchaseCategoryDetailsData?.items ?? [];

  // Purchase Manufacturer Details data
  manufacturerDetails.GetPurchaseManufactorDetails?
  _purchaseManufacturerDetailsData;
  manufacturerDetails.GetPurchaseManufactorDetails?
  get purchaseManufacturerDetailsData => _purchaseManufacturerDetailsData;

  // Purchase Manufacturer Details list
  List<manufacturerDetails.Item> get purchaseManufacturerDetailsList =>
      _purchaseManufacturerDetailsData?.items ?? [];

  // Purchase Return Detail data
  List<PurchaseReturnDetailRow> _purchaseReturnDetailRows = [];
  PurchaseReturnDetailTotal? _purchaseReturnDetailTotal;
  List<PurchaseReturnDetailRow> get purchaseReturnDetailRows => _purchaseReturnDetailRows;
  int get purchaseReturnDetailCount => _purchaseReturnDetailRows.length;
  num get purchaseReturnDetailTotalQty => _purchaseReturnDetailTotal?.totalQuantity ??
      _purchaseReturnDetailRows.fold<num>(0, (s, r) => s + (r.quantity ?? 0));
  num get purchaseReturnDetailTotalAmount => _purchaseReturnDetailTotal?.totalAmount ??
      _purchaseReturnDetailRows.fold<num>(0, (s, r) => s + (r.amount ?? 0));

  // Check if any filter is active
  bool get hasActiveFilters =>
      _fromDate != null ||
      _toDate != null ||
      _selectedVendorId != null ||
      _selectedBranchId != null ||
      _selectedItemId != null ||
      _selectedCategoryId != null ||
      _selectedManufacturerId != null;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _expandedIndex = null;
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedItemName = null;
    _selectedItemId = null;
    _itemsByBranch = [];
    _selectedCategoryName = null;
    _selectedCategoryId = null;
    _selectedManufacturerName = null;
    _selectedManufacturerId = null;
    _purchaseDaybookData = null;
    _purchaseItemDetailsData = null;
    _purchaseCategoryDetailsData = null;
    _purchaseManufacturerDetailsData = null;
    _purchaseReturnDetailRows = [];
    _purchaseReturnDetailTotal = null;
    _getPurchasedaybook = [];
    notifyListeners();
  }

  // Set report type
  void setReportType(String? reportType) {
    _selectedReportType = reportType;
    notifyListeners();
  }

  // Set filter dates
  void setFilterDates({DateTime? fromDate, DateTime? toDate}) {
    _fromDate = fromDate;
    _toDate = toDate;
    notifyListeners();
  }

  // Set selected vendor
  void setSelectedVendor({String? name, int? vendorId}) {
    _selectedVendorName = name;
    _selectedVendorId = vendorId;
    notifyListeners();
  }

  // Set selected branch
  void setSelectedBranch({int? branchId}) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // Set selected item
  void setSelectedItem({String? name, int? itemId}) {
    _selectedItemName = name;
    _selectedItemId = itemId;
    notifyListeners();
  }

  // Set selected category
  void setSelectedCategory({String? name, int? categoryId}) {
    _selectedCategoryName = name;
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  // Set selected manufacturer
  void setSelectedManufacturer({String? name, int? manufacturerId}) {
    _selectedManufacturerName = name;
    _selectedManufacturerId = manufacturerId;
    notifyListeners();
  }

  // Toggle expanded index for list items
  void toggleExpandedIndex(int index) {
    if (_expandedIndex == index) {
      _expandedIndex = null;
    } else {
      _expandedIndex = index;
    }
    notifyListeners();
  }

  // Clear filters
  void clearFilters() {
    _fromDate = null;
    _toDate = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedItemName = null;
    _selectedItemId = null;
    _selectedCategoryName = null;
    _selectedCategoryId = null;
    _selectedManufacturerName = null;
    _selectedManufacturerId = null;
    notifyListeners();
  }

  // Clear data
  void clearData() {
    _purchaseDaybookData = null;
    _purchaseItemDetailsData = null;
    _purchaseCategoryDetailsData = null;
    _purchaseManufacturerDetailsData = null;
    _purchaseReturnDetailRows = [];
    _purchaseReturnDetailTotal = null;
    _expandedIndex = null;
    notifyListeners();
  }

  // Reset all
  void resetAll() {
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedItemName = null;
    _selectedItemId = null;
    _selectedCategoryName = null;
    _selectedCategoryId = null;
    _selectedManufacturerName = null;
    _selectedManufacturerId = null;
    _purchaseDaybookData = null;
    _purchaseItemDetailsData = null;
    _purchaseCategoryDetailsData = null;
    _purchaseManufacturerDetailsData = null;
    _purchaseReturnDetailRows = [];
    _purchaseReturnDetailTotal = null;
    _itemsByBranch = [];
    _errorMessage = null;
    _expandedIndex = null;
    notifyListeners();
  }

  // Product search for filter dialog using POS API
  List<Items> _searchedProducts = [];
  List<Items> get searchedProducts => _searchedProducts;
  bool _isSearchingProducts = false;
  bool get isSearchingProducts => _isSearchingProducts;

  Future<void> searchProducts({
    required String query,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      if (query.trim().isEmpty) {
        _searchedProducts = [];
        _isSearchingProducts = false;
        notifyListeners();
        return;
      }
      _isSearchingProducts = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allItems = await db.select(db.items).get();
        final q = query.toLowerCase();
        final matched = allItems.where((i) =>
            (branchId == null || i.branchId == branchId || i.branchId == null) &&
            (i.itemName.toLowerCase().contains(q) ||
             i.itemCode.toLowerCase().contains(q) ||
             (i.barcode?.toLowerCase().contains(q) ?? false))).toList();
        _searchedProducts = matched.map((i) => Items(
              id: i.id,
              itemCode: i.itemCode,
              itemName: i.itemName,
              salesRate: i.salesRate,
              mrp: i.mrp,
              tax: i.tax,
            )).toList();
      } catch (e) {
        log('Offline searchProducts error: $e');
        _searchedProducts = [];
      } finally {
        _isSearchingProducts = false;
        notifyListeners();
      }
      return;
    }
    if (query.trim().isEmpty) {
      _searchedProducts = [];
      _isSearchingProducts = false;
      notifyListeners();
      return;
    }

    _isSearchingProducts = true;
    notifyListeners();

    try {
      String url = '${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=1&pageSize=20';
      if (branchId != null) {
        url += '&branchId=$branchId';
      }

      final response = await ApiProvider().get(url, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        _searchedProducts = parsed.data ?? [];
      } else {
        _searchedProducts = [];
      }
    } catch (e) {
      log('Error searching products: $e');
      _searchedProducts = [];
    } finally {
      _isSearchingProducts = false;
      notifyListeners();
    }
  }

  // Fetch POS categories for filter dialog
  Future<void> fetchPosCategories() async {
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final allCategories = await db.select(db.categories).get();
        final allItems = await db.select(db.items).get();
        final countMap = <int, int>{};
        for (final i in allItems) {
          countMap[i.categoryId] = (countMap[i.categoryId] ?? 0) + 1;
        }
        _posCategories = allCategories.map((c) => PosCategory(
              id: c.id,
              categoryName: c.categoryName,
              itemCount: countMap[c.id] ?? 0,
            )).toList();
        notifyListeners();
      } catch (e) {
        log('Offline fetchPosCategories error: $e');
      }
      return;
    }
    try {
      final response = await ApiProvider().get(
        ApiEndpoint.posCategories,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _posCategories = PosCategory.fromJsonList(
          response.cast<Map<String, dynamic>>(),
        );
      } else {
        _posCategories = [];
      }
      notifyListeners();
    } catch (e) {
      log('Error fetching POS categories: $e');
      _posCategories = [];
      notifyListeners();
    }
  }

  // Fetch report data based on selected report type
  Future<void> fetchReportData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? vendorId,
    int? branchId,
    int? itemId,
    int? categoryId,
    int? manufacturerId,
  }) async {
    if (_selectedReportType == 'Purchase Day Book') {
      await fetchAllPurchasedaybook(
        context: context,
        vendorId: vendorId,
        branchId: branchId,
        fromDate: fromDate != null
            ? DateFormat('yyyy-MM-dd').format(fromDate)
            : null,
        toDate: toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : null,
      );
    } else if (_selectedReportType == 'Purchase Item Details') {
      await fetchPurchaseItemDetails(
        context: context,
        branchId: branchId,
        itemId: itemId,
        vendorId: vendorId,
        fromDate: fromDate != null
            ? DateFormat('yyyy-MM-dd').format(fromDate)
            : null,
        toDate: toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : null,
      );
    } else if (_selectedReportType == 'Purchase Category Details') {
      await fetchPurchaseCategoryDetails(
        context: context,
        branchId: branchId,
        categoryId: categoryId,
        fromDate: fromDate != null
            ? DateFormat('yyyy-MM-dd').format(fromDate)
            : null,
        toDate: toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : null,
      );
    } else if (_selectedReportType == 'Purchase Manufacturer Details') {
      await fetchPurchaseManufacturerDetails(
        context: context,
        branchId: branchId,
        manufacturerId: manufacturerId,
        fromDate: fromDate != null
            ? DateFormat('yyyy-MM-dd').format(fromDate)
            : null,
        toDate: toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : null,
      );
    } else if (_selectedReportType == 'Purchase Return Detail') {
      await fetchPurchaseReturnDetailData(
        context: context,
        fromDate: fromDate,
        toDate: toDate,
        branchId: branchId,
      );
    }
  }

  //------FETCH GetPurchasedaybook--------

  List<GetPurchasedaybook> _getPurchasedaybook = [];
  List<GetPurchasedaybook> get getPurchasedaybook => _getPurchasedaybook;

  Future<void> fetchAllPurchasedaybook({
    required BuildContext context,
    int? vendorId,
    int? branchId,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _purchaseDaybookData = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allHeaders = await db.select(db.purchaseHeaders).get();
        final allVendors = await db.select(db.vendors).get();
        final vendorMap = {for (final v in allVendors) v.id: v};

        // Apply filters
        final from = fromDate != null ? DateTime.tryParse(fromDate) : null;
        final to = toDate != null ? DateTime.tryParse(toDate) : null;
        final filtered = allHeaders.where((h) {
          if (vendorId != null && h.vendorId != vendorId) return false;
          if (branchId != null && h.branchId != branchId) return false;
          if (from != null && h.invoiceDate.isBefore(from)) return false;
          if (to != null && h.invoiceDate.isAfter(to.add(const Duration(days: 1)))) return false;
          return true;
        }).toList();

        double totalGross = 0, totalDiscount = 0, totalTax = 0, totalBill = 0;
        final items = filtered.map((h) {
          final vendor = vendorMap[h.vendorId];
          final gross = (h.subTotal + h.discountAmount);
          totalGross += gross;
          totalDiscount += h.discountAmount;
          totalTax += h.taxAmount;
          totalBill += h.grandTotal;
          return Item(
            invoiceDate: h.invoiceDate,
            invoiceType: 'Purchase',
            invoiceNo: h.invoiceNumber,
            mop: h.paymentType,
            vendorCode: vendor?.vendorCode,
            vendorName: vendor?.vendorName,
            gstin: vendor?.gstNumber,
            taxType: h.taxType,
            contactNo: vendor?.mobileNumber,
            remarks: h.remarks,
            grossAmount: gross,
            discount: h.discountAmount,
            taxableAmount: h.subTotal,
            taxAmount: h.taxAmount,
            billAmount: h.grandTotal,
            cashAmount: h.paymentType == 'Cash' ? h.grandTotal : 0,
            cardAmount: h.paymentType == 'Card' ? h.grandTotal : 0,
            creditAmount: h.paymentType == 'Credit' ? h.grandTotal : 0,
          );
        }).toList();

        _purchaseDaybookData = GetPurchasedaybook(
          items: items,
          summary: DaybookSummary(
            totalGrossAmount: totalGross,
            totalDiscount: totalDiscount,
            totalTaxAmount: totalTax,
            totalBillAmount: totalBill,
            totalTaxableAmount: totalBill - totalTax,
            totalRecords: items.length,
          ),
        );
        _getPurchasedaybook = [_purchaseDaybookData!];
        log('Offline fetchAllPurchasedaybook count ---> ${items.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchAllPurchasedaybook error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _purchaseDaybookData = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build query parameters
      List<String> queryParams = [];
      if (vendorId != null) queryParams.add('vendorId=$vendorId');
      if (branchId != null) queryParams.add('branchId=$branchId');
      if (fromDate != null) queryParams.add('fromDate=$fromDate');
      if (toDate != null) queryParams.add('toDate=$toDate');

      String queryString = queryParams.isNotEmpty
          ? '?${queryParams.join('&')}'
          : '';

      final response = await apiProvider.get(
        "/api/Purchase/day-book$queryString",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _purchaseDaybookData = getPurchasedaybookFromJson(jsonString);
      _getPurchasedaybook = [_purchaseDaybookData!];

      log("_getPurchasedaybook count ---> ${purchaseDaybookItems.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getPurchasedaybook error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //------FETCH GetPurchaseItemDetails---------

  Future<void> fetchPurchaseItemDetails({
    required BuildContext context,
    int? branchId,
    int? itemId,
    int? vendorId,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _purchaseItemDetailsData = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allHeaders = await db.select(db.purchaseHeaders).get();
        final allPurchaseItems = await db.select(db.purchaseItems).get();
        final allItems = await db.select(db.items).get();
        final allVendors = await db.select(db.vendors).get();
        final itemMap = {for (final i in allItems) i.id: i};
        final vendorMap = {for (final v in allVendors) v.id: v};

        final from = fromDate != null ? DateTime.tryParse(fromDate) : null;
        final to = toDate != null ? DateTime.tryParse(toDate) : null;

        // Filter headers
        final headerMap = <int, dynamic>{};
        for (final h in allHeaders) {
          if (vendorId != null && h.vendorId != vendorId) continue;
          if (branchId != null && h.branchId != branchId) continue;
          if (from != null && h.invoiceDate.isBefore(from)) continue;
          if (to != null && h.invoiceDate.isAfter(to.add(const Duration(days: 1)))) continue;
          headerMap[h.purchaseId] = h;
        }

        double totalQty = 0, totalAmount = 0;
        final rows = <itemDetails.Item>[];
        for (final pi in allPurchaseItems) {
          if (!headerMap.containsKey(pi.purchaseId)) continue;
          if (itemId != null && pi.itemId != itemId) continue;
          final h = headerMap[pi.purchaseId];
          final dbItem = itemMap[pi.itemId];
          final vendor = vendorMap[h.vendorId];
          totalQty += pi.quantity;
          totalAmount += pi.lineTotal;
          rows.add(itemDetails.Item(
            invDate: h.invoiceDate,
            invNo: h.invoiceNumber,
            vendorCode: vendor?.vendorCode,
            vendorName: vendor?.vendorName,
            itemCode: dbItem?.itemCode,
            itemName: dbItem?.itemName,
            price: pi.rate,
            quantity: pi.quantity,
            totalAmount: pi.lineTotal,
          ));
        }

        _purchaseItemDetailsData = itemDetails.GetPurchaseItemDetails(
          items: rows,
          summary: itemDetails.Summary(
            totalQuantity: totalQty,
            totalAmount: totalAmount,
          ),
        );
        log('Offline fetchPurchaseItemDetails count ---> ${rows.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchPurchaseItemDetails error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _purchaseItemDetailsData = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build query parameters
      List<String> queryParams = [];
      if (branchId != null) queryParams.add('branchId=$branchId');
      if (itemId != null) queryParams.add('itemId=$itemId');
      if (vendorId != null) queryParams.add('vendorId=$vendorId');
      if (fromDate != null) queryParams.add('fromDate=$fromDate');
      if (toDate != null) queryParams.add('toDate=$toDate');

      String queryString = queryParams.isNotEmpty
          ? '?${queryParams.join('&')}'
          : '';

      final response = await apiProvider.get(
        "/api/Purchase/item-details$queryString",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _purchaseItemDetailsData = itemDetails.getPurchaseItemDetailsFromJson(
        jsonString,
      );

      log(
        "_purchaseItemDetailsList count ---> ${_purchaseItemDetailsData?.items?.length ?? 0}",
      );
    } catch (e) {
      _errorMessage = e.toString();
      log("_purchaseItemDetails error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //------FETCH GetPurchaseCategoryDetails---------

  Future<void> fetchPurchaseCategoryDetails({
    required BuildContext context,
    int? branchId,
    int? categoryId,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _purchaseCategoryDetailsData = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allHeaders = await db.select(db.purchaseHeaders).get();
        final allPurchaseItems = await db.select(db.purchaseItems).get();
        final allItems = await db.select(db.items).get();
        final allCategories = await db.select(db.categories).get();
        final allManufacturers = await db.select(db.manufacturers).get();
        final itemMap = {for (final i in allItems) i.id: i};
        final categoryNameMap = {for (final c in allCategories) c.id: c.categoryName};
        final manufacturerNameMap = {for (final m in allManufacturers) m.id: m.name};

        final from = fromDate != null ? DateTime.tryParse(fromDate) : null;
        final to = toDate != null ? DateTime.tryParse(toDate) : null;

        final headerMap = <int, dynamic>{};
        for (final h in allHeaders) {
          if (branchId != null && h.branchId != branchId) continue;
          if (from != null && h.invoiceDate.isBefore(from)) continue;
          if (to != null && h.invoiceDate.isAfter(to.add(const Duration(days: 1)))) continue;
          headerMap[h.purchaseId] = h;
        }

        double totalQty = 0, totalAmount = 0;
        final rows = <categoryDetails.Item>[];
        for (final pi in allPurchaseItems) {
          if (!headerMap.containsKey(pi.purchaseId)) continue;
          final dbItem = itemMap[pi.itemId];
          if (categoryId != null && dbItem?.categoryId != categoryId) continue;
          final catName = dbItem != null ? categoryNameMap[dbItem.categoryId] : null;
          final mfgName = dbItem?.manufacturerId != null ? manufacturerNameMap[dbItem!.manufacturerId] : null;
          totalQty += pi.quantity;
          totalAmount += pi.lineTotal;
          rows.add(categoryDetails.Item(
            itemCode: dbItem?.itemCode,
            itemName: dbItem?.itemName,
            category: catName,
            manufacturer: mfgName,
            price: pi.rate,
            quantity: pi.quantity,
            totalAmount: pi.lineTotal,
          ));
        }

        _purchaseCategoryDetailsData = categoryDetails.GetPurchaseCategoryDetails(
          items: rows,
          summary: categoryDetails.Summary(
            totalQuantity: totalQty,
            totalAmount: totalAmount,
            totalRecords: rows.length,
          ),
        );
        log('Offline fetchPurchaseCategoryDetails count ---> ${rows.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchPurchaseCategoryDetails error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _purchaseCategoryDetailsData = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build query parameters
      List<String> queryParams = [];
      if (branchId != null) queryParams.add('branchId=$branchId');
      if (categoryId != null) queryParams.add('categoryId=$categoryId');
      if (fromDate != null) queryParams.add('fromDate=$fromDate');
      if (toDate != null) queryParams.add('toDate=$toDate');

      String queryString = queryParams.isNotEmpty
          ? '?${queryParams.join('&')}'
          : '';

      final response = await apiProvider.get(
        "/api/Purchase/category-details$queryString",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _purchaseCategoryDetailsData = categoryDetails
          .getPurchaseCategoryDetailsFromJson(jsonString);

      log(
        "_purchaseCategoryDetailsList count ---> ${_purchaseCategoryDetailsData?.items?.length ?? 0}",
      );
    } catch (e) {
      _errorMessage = e.toString();
      log("_purchaseCategoryDetails error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //------FETCH GetPurchaseManufacturerDetails---------

  Future<void> fetchPurchaseManufacturerDetails({
    required BuildContext context,
    int? branchId,
    int? manufacturerId,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _purchaseManufacturerDetailsData = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allHeaders = await db.select(db.purchaseHeaders).get();
        final allPurchaseItems = await db.select(db.purchaseItems).get();
        final allItems = await db.select(db.items).get();
        final allCategories = await db.select(db.categories).get();
        final allManufacturers = await db.select(db.manufacturers).get();
        final itemMap = {for (final i in allItems) i.id: i};
        final categoryNameMap = {for (final c in allCategories) c.id: c.categoryName};
        final manufacturerNameMap = {for (final m in allManufacturers) m.id: m.name};

        final from = fromDate != null ? DateTime.tryParse(fromDate) : null;
        final to = toDate != null ? DateTime.tryParse(toDate) : null;

        final headerMap = <int, dynamic>{};
        for (final h in allHeaders) {
          if (branchId != null && h.branchId != branchId) continue;
          if (from != null && h.invoiceDate.isBefore(from)) continue;
          if (to != null && h.invoiceDate.isAfter(to.add(const Duration(days: 1)))) continue;
          headerMap[h.purchaseId] = h;
        }

        double totalQty = 0, totalAmount = 0;
        final rows = <manufacturerDetails.Item>[];
        for (final pi in allPurchaseItems) {
          if (!headerMap.containsKey(pi.purchaseId)) continue;
          final dbItem = itemMap[pi.itemId];
          if (manufacturerId != null && dbItem?.manufacturerId != manufacturerId) continue;
          final catName = dbItem != null ? categoryNameMap[dbItem.categoryId] : null;
          final mfgName = dbItem?.manufacturerId != null ? manufacturerNameMap[dbItem!.manufacturerId] : null;
          totalQty += pi.quantity;
          totalAmount += pi.lineTotal;
          rows.add(manufacturerDetails.Item(
            itemCode: dbItem?.itemCode,
            itemName: dbItem?.itemName,
            category: catName,
            manufacturer: mfgName,
            price: pi.rate,
            quantity: pi.quantity,
            totalAmount: pi.lineTotal,
          ));
        }

        _purchaseManufacturerDetailsData = manufacturerDetails.GetPurchaseManufactorDetails(
          items: rows,
          summary: manufacturerDetails.Summary(
            totalQuantity: totalQty,
            totalAmount: totalAmount,
            totalRecords: rows.length,
          ),
        );
        log('Offline fetchPurchaseManufacturerDetails count ---> ${rows.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchPurchaseManufacturerDetails error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _purchaseManufacturerDetailsData = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build query parameters
      List<String> queryParams = [];
      if (branchId != null) queryParams.add('branchId=$branchId');
      if (manufacturerId != null)
        queryParams.add('manufacturerId=$manufacturerId');
      if (fromDate != null) queryParams.add('fromDate=$fromDate');
      if (toDate != null) queryParams.add('toDate=$toDate');

      String queryString = queryParams.isNotEmpty
          ? '?${queryParams.join('&')}'
          : '';

      final response = await apiProvider.get(
        "/api/Purchase/manufacturer-details$queryString",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _purchaseManufacturerDetailsData = manufacturerDetails
          .getPurchaseManufactorDetailsFromJson(jsonString);

      log(
        "_purchaseManufacturerDetailsList count ---> ${_purchaseManufacturerDetailsData?.items?.length ?? 0}",
      );
    } catch (e) {
      _errorMessage = e.toString();
      log("_purchaseManufacturerDetails error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //------FETCH PurchaseReturnDetail---------

  Future<void> fetchPurchaseReturnDetailData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
  }) async {
    _isLoading = true;
    notifyListeners();

    if (OfflineManager.isOffline) {
      try {
        _purchaseReturnDetailTotal = null;
        final db = AppDatabase.instance;

        // Query purchase return headers with filters
        final headerQuery = db.select(db.purchaseReturns)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.returnDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.returnDate.isSmallerOrEqualValue(endOfDay);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            return condition;
          });
        final headers = await headerQuery.get();
        final headerById = {for (final h in headers) h.purchaseReturnId: h};
        final headerIds = headerById.keys.toSet();

        // Load linked purchase headers for purchaseInvoiceNo
        final allPurchaseHeaders = await db.select(db.purchaseHeaders).get();
        final purchaseHeaderMap = {for (final ph in allPurchaseHeaders) ph.purchaseId: ph};

        // Load vendors and items
        final vendors = await db.select(db.vendors).get();
        final vendorMap = {for (final v in vendors) v.id: v};
        final dbItems = await db.select(db.items).get();
        final itemMap = {for (final i in dbItems) i.id: i};

        // Load return items
        final allReturnItems = await db.select(db.purchaseReturnItems).get();
        final filteredItems = allReturnItems
            .where((i) => headerIds.contains(i.purchaseReturnId))
            .toList();

        final rows = <PurchaseReturnDetailRow>[];
        for (final ri in filteredItems) {
          final header = headerById[ri.purchaseReturnId];
          if (header == null) continue;
          final item = itemMap[ri.itemId];
          final vendor = vendorMap[header.vendorId];
          final linkedPurchase = purchaseHeaderMap[header.purchaseId];
          final mop = header.paymentType;
          final halfTax = ri.taxAmount / 2;

          rows.add(PurchaseReturnDetailRow(
            invoiceDate: header.returnDate.toIso8601String(),
            invoiceType: 'Purchase Return',
            invoiceNo: header.returnNumber,
            purchaseInvoiceNo: linkedPurchase?.invoiceNumber ?? '',
            mop: mop,
            vendor: vendor?.vendorName ?? '',
            taxType: header.taxType,
            contactNo: vendor?.mobileNumber ?? '',
            address: vendor?.address ?? '',
            grossAmount: header.subTotal,
            discount: 0,
            taxableAmount: header.subTotal,
            cgstAmount: halfTax,
            sgstAmount: halfTax,
            igstAmount: 0,
            roundOff: 0,
            billAmount: header.grandTotal,
            productCode: item?.itemCode ?? '',
            productName: item?.itemName ?? 'Unknown',
            variantName: null,
            barcode: item?.barcode ?? '',
            quantity: ri.quantity,
            unit: item?.unit ?? '',
            price: ri.rate,
            gstPercent: ri.taxPercent,
            amount: ri.lineTotal,
            itemDiscount: ri.discountAmount,
            taxable: ri.lineTotal - ri.taxAmount,
            tax: ri.taxAmount,
            netAmount: ri.lineTotal,
          ));
        }

        // Compute totals from headers
        num grossAmount = 0, taxableAmount = 0, cgstAmount = 0, sgstAmount = 0, billAmount = 0;
        for (final h in headers) {
          grossAmount += h.subTotal;
          taxableAmount += h.subTotal;
          cgstAmount += h.taxAmount / 2;
          sgstAmount += h.taxAmount / 2;
          billAmount += h.grandTotal;
        }
        num totalQty = 0, totalAmount = 0, totalTaxable = 0, totalTax = 0;
        for (final r in rows) {
          totalQty += r.quantity ?? 0;
          totalAmount += r.amount ?? 0;
          totalTaxable += r.taxable ?? 0;
          totalTax += r.tax ?? 0;
        }

        _purchaseReturnDetailRows = rows;
        _purchaseReturnDetailTotal = PurchaseReturnDetailTotal(
          grossAmount: grossAmount,
          discount: 0,
          taxableAmount: taxableAmount,
          cgstAmount: cgstAmount,
          sgstAmount: sgstAmount,
          igstAmount: 0,
          roundOff: 0,
          billAmount: billAmount,
          totalQuantity: totalQty,
          totalAmount: totalAmount,
          totalTaxable: totalTaxable,
          totalTax: totalTax,
        );
        log('Offline Purchase Return Detail: ${rows.length} rows');
      } catch (e) {
        log('Error fetching offline Purchase Return Detail: $e');
        _purchaseReturnDetailRows = [];
        _purchaseReturnDetailTotal = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final queryParams = <String>[];
      if (fromDate != null) {
        queryParams.add('fromDate=${DateFormat('yyyy-MM-dd').format(fromDate)}');
      }
      if (toDate != null) {
        queryParams.add('toDate=${DateFormat('yyyy-MM-dd').format(toDate)}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      final endpoint = queryParams.isEmpty
          ? ApiEndpoint.purchaseReturnDetail
          : '${ApiEndpoint.purchaseReturnDetail}?${queryParams.join('&')}';

      log('Purchase Return Detail endpoint: $endpoint');
      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response is Map<String, dynamic>) {
        final parsed = PurchaseReturnDetailResponse.fromJson(response);
        _purchaseReturnDetailRows = parsed.rows;
        _purchaseReturnDetailTotal = parsed.total;
      } else {
        _purchaseReturnDetailRows = [];
        _purchaseReturnDetailTotal = null;
      }
      log('Purchase Return Detail: ${_purchaseReturnDetailRows.length} rows');
    } catch (e) {
      log('Error fetching Purchase Return Detail: $e');
      _purchaseReturnDetailRows = [];
      _purchaseReturnDetailTotal = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  //------EXPORT TO EXCEL---------

  Future<void> exportToExcel({required BuildContext context}) async {
    if (_selectedReportType == null) {
      NotifySnackBar.show(
        'Please select a report type first',
        SnackBarType.Fail,
      );
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheetName = _selectedReportType!.replaceAll(' ', '_');
      final sheet = excel[sheetName];

      // Remove default sheet
      excel.delete('Sheet1');

      switch (_selectedReportType) {
        case 'Purchase Day Book':
          _exportPurchaseDayBookToExcel(sheet);
          break;
        case 'Purchase Item Details':
          _exportPurchaseItemDetailsToExcel(sheet);
          break;
        case 'Purchase Category Details':
          _exportPurchaseCategoryDetailsToExcel(sheet);
          break;
        case 'Purchase Manufacturer Details':
          _exportPurchaseManufacturerDetailsToExcel(sheet);
          break;
        case 'Purchase Return Detail':
          _exportPurchaseReturnDetailToExcel(sheet);
          break;
      }

      // Save file
      final fileBytes = excel.save();
      if (fileBytes == null) {
        NotifySnackBar.show('Failed to generate Excel file', SnackBarType.Fail);
        return;
      }

      // Get directory and save file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = '${sheetName}_$timestamp.xlsx';
      final filePath = '${directory.path}/$fileName';

      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      // Share the file
      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles([
        XFile(filePath),
      ], subject: '$_selectedReportType Report',
        sharePositionOrigin: box != null
            ? box.localToGlobal(Offset.zero) & box.size
            : Rect.zero,
      );

      log('Excel file exported: $filePath');
    } catch (e) {
      log('Error exporting to Excel: $e');
      NotifySnackBar.show('Failed to export: $e', SnackBarType.Fail);
    }
  }

  // Export Purchase Day Book to Excel
  void _exportPurchaseDayBookToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [12.0, 15.0, 12.0, 25.0, 18.0, 14.0, 15.0, 12.0, 12.0, 14.0, 14.0, 14.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    // Header row
    final headers = [
      'Date',
      'Invoice No',
      'Invoice Type',
      'Party',
      'GSTIN',
      'Contact No',
      'Taxable Amount',
      'Discount',
      'Tax Amount',
      'Cash Amount',
      'Card Amount',
      'Credit Amount',
      'Bill Amount',
    ];

    // Add headers with styling
    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    // Add data rows
    for (int rowIndex = 0; rowIndex < purchaseDaybookItems.length; rowIndex++) {
      final item = purchaseDaybookItems[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (item.invoiceDate != null) {
        formattedDate = DateFormat('dd/MM/yyyy').format(item.invoiceDate!);
      }

      final rowData = [
        formattedDate,
        item.invoiceNo ?? '-',
        item.invoiceType ?? '-',
        item.vendorName ?? '-',
        item.gstin ?? '-',
        item.contactNo ?? '-',
        item.taxableAmount?.toString() ?? '0',
        item.discount?.toString() ?? '0',
        item.taxAmount?.toString() ?? '0',
        item.cashAmount?.toString() ?? '0',
        item.cardAmount?.toString() ?? '0',
        item.creditAmount?.toString() ?? '0',
        item.billAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Add summary row
    if (purchaseDaybookSummary != null) {
      final summaryRow = purchaseDaybookItems.length + 2;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .value = TextCellValue('Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: summaryRow))
          .value = TextCellValue(purchaseDaybookSummary!.totalBillAmount?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);
    }
  }

  // Export Purchase Item Details to Excel
  void _exportPurchaseItemDetailsToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [12.0, 15.0, 15.0, 25.0, 25.0, 12.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Date',
      'Invoice No',
      'Item Code',
      'Item Name',
      'Vendor',
      'Quantity',
      'Price',
      'Total Amount',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < purchaseItemDetailsList.length; rowIndex++) {
      final item = purchaseItemDetailsList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (item.invDate != null) {
        formattedDate = DateFormat('dd/MM/yyyy').format(item.invDate!);
      }

      final itemDisplayName = item.variantName != null
          ? '${item.itemName ?? '-'} (${item.variantName})'
          : item.itemName ?? '-';

      final rowData = [
        formattedDate,
        item.invNo ?? '-',
        item.itemCode ?? '-',
        itemDisplayName,
        item.vendorName ?? '-',
        item.quantity?.toString() ?? '0',
        item.price?.toString() ?? '0',
        item.totalAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Add summary row
    if (_purchaseItemDetailsData?.summary != null) {
      final summary = _purchaseItemDetailsData!.summary!;
      final summaryRow = purchaseItemDetailsList.length + 2;
      
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .value = TextCellValue('Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalQuantity?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalAmount?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);
    }
  }

  // Export Purchase Category Details to Excel
  void _exportPurchaseCategoryDetailsToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [15.0, 25.0, 20.0, 20.0, 12.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Item Code',
      'Item Name',
      'Category',
      'Manufacturer',
      'Quantity',
      'Price',
      'Total Amount',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < purchaseCategoryDetailsList.length; rowIndex++) {
      final item = purchaseCategoryDetailsList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName = item.variantName != null
          ? '${item.itemName ?? '-'}(${item.variantName})'
          : item.itemName ?? '-';

      final rowData = [
        item.itemCode ?? '-',
        itemDisplayName,
        item.category ?? '-',
        item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
        item.quantity?.toString() ?? '0',
        item.price?.toString() ?? '0',
        item.totalAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Add summary row
    if (_purchaseCategoryDetailsData?.summary != null) {
      final summary = _purchaseCategoryDetailsData!.summary!;
      final summaryRow = purchaseCategoryDetailsList.length + 2;
      
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .value = TextCellValue('Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalQuantity?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalAmount?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);
    }
  }

  // Export Purchase Manufacturer Details to Excel
  void _exportPurchaseManufacturerDetailsToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [15.0, 25.0, 20.0, 20.0, 12.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Item Code',
      'Item Name',
      'Category',
      'Manufacturer',
      'Quantity',
      'Price',
      'Total Amount',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < purchaseManufacturerDetailsList.length; rowIndex++) {
      final item = purchaseManufacturerDetailsList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName = item.variantName != null
          ? '${item.itemName ?? '-'}(${item.variantName})'
          : item.itemName ?? '-';

      final rowData = [
        item.itemCode ?? '-',
        itemDisplayName,
        item.category ?? '-',
        item.manufacturer?.isNotEmpty == true ? item.manufacturer! : 'NA',
        item.quantity?.toString() ?? '0',
        item.price?.toString() ?? '0',
        item.totalAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Add summary row
    if (_purchaseManufacturerDetailsData?.summary != null) {
      final summary = _purchaseManufacturerDetailsData!.summary!;
      final summaryRow = purchaseManufacturerDetailsList.length + 2;
      
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .value = TextCellValue('Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalQuantity?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: summaryRow))
          .value = TextCellValue(summary.totalAmount?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: summaryRow))
          .cellStyle = CellStyle(bold: true);
    }
  }

  // Export Purchase Return Detail to Excel
  void _exportPurchaseReturnDetailToExcel(Sheet sheet) {
    final columnWidths = [14.0, 14.0, 15.0, 15.0, 18.0, 20.0, 12.0, 14.0, 12.0, 12.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice No',
      'Purchase Invoice No',
      'MOP',
      'Vendor',
      'Product Name',
      'Quantity',
      'Price',
      'GST %',
      'Tax Amount',
      'Amount',
      'Net Amount',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < _purchaseReturnDetailRows.length; rowIndex++) {
      final r = _purchaseReturnDetailRows[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (r.invoiceDate != null) {
        try {
          final date = DateTime.parse(r.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = r.invoiceDate!;
        }
      }

      final rowData = [
        formattedDate,
        r.invoiceNo ?? '-',
        r.purchaseInvoiceNo ?? '-',
        r.mop ?? '-',
        r.vendor ?? '-',
        r.productName ?? '-',
        r.quantity?.toString() ?? '0',
        r.price?.toString() ?? '0',
        r.gstPercent?.toString() ?? '0',
        r.tax?.toString() ?? '0',
        r.amount?.toString() ?? '0',
        r.netAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Total row
    if (_purchaseReturnDetailTotal != null) {
      final totalRow = _purchaseReturnDetailRows.length + 2;
      final totalCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow));
      totalCell.value = TextCellValue('Total');
      totalCell.cellStyle = CellStyle(bold: true);

      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow))
          .value = TextCellValue(_purchaseReturnDetailTotal!.totalQuantity?.toString() ?? '0');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow))
          .value = TextCellValue(_purchaseReturnDetailTotal!.totalTax?.toString() ?? '0');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: totalRow))
          .value = TextCellValue(_purchaseReturnDetailTotal!.totalAmount?.toString() ?? '0');
    }
  }
}
