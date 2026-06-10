import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/closing_stock_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/negative_stock_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_manufaturer_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_history_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_category_report_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class StockReportController extends ChangeNotifier {
  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Report type selection
  String? _selectedReportType;
  String? get selectedReportType => _selectedReportType;

  // Filter dates
  DateTime? _fromDate;
  DateTime? get fromDate => _fromDate;

  DateTime? _toDate;
  DateTime? get toDate => _toDate;

  // Branch filter
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Category filter
  int? _selectedCategoryId;
  String? _selectedCategoryName;
  int? get selectedCategoryId => _selectedCategoryId;
  String? get selectedCategoryName => _selectedCategoryName;

  // Manufacturer filter
  int? _selectedManufacturerId;
  String? _selectedManufacturerName;
  int? get selectedManufacturerId => _selectedManufacturerId;
  String? get selectedManufacturerName => _selectedManufacturerName;

  // Product filter
  int? _selectedProductId;
  String? _selectedProductName;
  int? get selectedProductId => _selectedProductId;
  String? get selectedProductName => _selectedProductName;

  // Include zero stock filter
  bool _includeZeroStock = false;
  bool get includeZeroStock => _includeZeroStock;

  // Quick filter option (Today, This Week, This Month)
  String _selectedQuickOption = '';
  String get selectedQuickOption => _selectedQuickOption;

  // Expanded row index
  int? _expandedIndex;
  int? get expandedIndex => _expandedIndex;

  // Report types list
  final List<String> reportTypes = [
    'Closing Stock',
    'Stock Manufacture',
    'Stock History',
    'Stock Category',
    'Negative Stock',
  ];

  // Closing Stock data using model
  ClosingStockReportModel? _closingStockReport;
  ClosingStockReportModel? get closingStockReport => _closingStockReport;

  List<ClosingStockDetail> _closingStockList = [];
  List<ClosingStockDetail> get closingStockList => _closingStockList;

  // Stock Manufacture data using model
  StockManufacturerReportModel? _stockManufacturerReport;
  StockManufacturerReportModel? get stockManufacturerReport =>
      _stockManufacturerReport;

  List<StockManufacturerDetail> _stockManufactureList = [];
  List<StockManufacturerDetail> get stockManufactureList =>
      _stockManufactureList;

  // Stock History data using model
  StockHistoryReportModel? _stockHistoryReport;
  StockHistoryReportModel? get stockHistoryReport => _stockHistoryReport;

  List<StockHistoryDetail> _stockHistoryList = [];
  List<StockHistoryDetail> get stockHistoryList => _stockHistoryList;

  // Stock Category data using model
  StockCategoryReportModel? _stockCategoryReport;
  StockCategoryReportModel? get stockCategoryReport => _stockCategoryReport;

  List<StockCategoryDetail> _stockCategoryList = [];
  List<StockCategoryDetail> get stockCategoryList => _stockCategoryList;

  // Negative Stock data using model
  NegativeStockReportModel? _negativeStockReport;
  NegativeStockReportModel? get negativeStockReport => _negativeStockReport;

  List<NegativeStockDetail> _negativeStockList = [];
  List<NegativeStockDetail> get negativeStockList => _negativeStockList;

  // Totals
  num _totalStockValue = 0;
  num get totalStockValue => _totalStockValue;

  int _totalItems = 0;
  int get totalItems => _totalItems;

  num _totalQuantity = 0;
  num get totalQuantity => _totalQuantity;

  num _totalPRate = 0;
  num get totalPRate => _totalPRate;

  num _totalQuantityIn = 0;
  num get totalQuantityIn => _totalQuantityIn;

  num _totalQuantityOut = 0;
  num get totalQuantityOut => _totalQuantityOut;

  bool get hasActiveFilters =>
      _fromDate != null ||
      _toDate != null ||
      _selectedCategoryId != null ||
      _selectedBranchId != null ||
      _selectedManufacturerId != null ||
      _selectedProductId != null;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedCategoryName = null;
    _selectedManufacturerId = null;
    _selectedManufacturerName = null;
    _selectedProductId = null;
    _selectedProductName = null;
    _includeZeroStock = false;
    _selectedQuickOption = '';
    _expandedIndex = null;
    _closingStockReport = null;
    _closingStockList = [];
    _stockManufacturerReport = null;
    _stockManufactureList = [];
    _stockHistoryReport = null;
    _stockHistoryList = [];
    _stockCategoryReport = null;
    _stockCategoryList = [];
    _negativeStockReport = null;
    _negativeStockList = [];
    _totalItems = 0;
    notifyListeners();
  }

  // Set report type
  void setReportType(String? reportType) {
    _selectedReportType = reportType;
    _expandedIndex = null;
    notifyListeners();
  }

  // Set expanded index
  void toggleExpandedIndex(int index) {
    if (_expandedIndex == index) {
      _expandedIndex = null;
    } else {
      _expandedIndex = index;
    }
    notifyListeners();
  }

  // Set filter dates
  void setFilterDates({DateTime? fromDate, DateTime? toDate}) {
    _fromDate = fromDate;
    _toDate = toDate;
    notifyListeners();
  }

  // Set selected branch
  void setSelectedBranch({int? branchId}) {
    _selectedBranchId = branchId;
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

  // Set selected product
  void setSelectedProduct({String? name, int? productId}) {
    _selectedProductName = name;
    _selectedProductId = productId;
    notifyListeners();
  }

  // Set include zero stock
  void setIncludeZeroStock(bool value) {
    _includeZeroStock = value;
    notifyListeners();
  }

  // Clear filters
  void clearFilters() {
    _fromDate = null;
    _toDate = null;
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedCategoryName = null;
    _selectedManufacturerId = null;
    _selectedManufacturerName = null;
    _selectedProductId = null;
    _selectedProductName = null;
    _includeZeroStock = false;
    _selectedQuickOption = '';
    notifyListeners();
  }

  // Set all filters at once
  void setFilters({
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    String? categoryName,
    int? manufacturerId,
    String? manufacturerName,
    int? productId,
    String? productName,
    bool? includeZeroStock,
    String? quickOption,
  }) {
    _fromDate = fromDate;
    _toDate = toDate;
    _selectedBranchId = branchId;
    _selectedCategoryId = categoryId;
    _selectedCategoryName = categoryName;
    _selectedManufacturerId = manufacturerId;
    _selectedManufacturerName = manufacturerName;
    _selectedProductId = productId;
    _selectedProductName = productName;
    _includeZeroStock = includeZeroStock ?? false;
    _selectedQuickOption = quickOption ?? '';
    notifyListeners();
  }

  // Fetch Closing Stock data
  Future<void> getClosingStockData({
    required BuildContext context,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    int? manufacturerId,
    int? productId,
    bool? includeZeroStock,
  }) async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        var query = db.select(db.items).join([
          leftOuterJoin(db.categories, db.categories.id.equalsExp(db.items.categoryId)),
        ]);

        // Apply filters
        final conditions = <Expression<bool>>[];
        if (branchId != null) {
          conditions.add(
            db.items.branchId.equals(branchId) | db.items.branchId.isNull(),
          );
        }
        if (categoryId != null) {
          conditions.add(db.items.categoryId.equals(categoryId));
        }
        if (manufacturerId != null) {
          conditions.add(db.items.manufacturerId.equals(manufacturerId));
        }
        if (productId != null) {
          conditions.add(db.items.id.equals(productId));
        }
        conditions.add(db.items.isActive.equals(true));
        if (conditions.isNotEmpty) {
          query.where(conditions.reduce((a, b) => a & b));
        }

        final rows = await query.get();
        List<ClosingStockDetail> details = [];
        int slNo = 1;

        for (final row in rows) {
          final item = row.readTable(db.items);
          // Use gstInPurchaseRate as fallback when purchaseRate is 0
          final effectivePRate = item.purchaseRate > 0
              ? item.purchaseRate
              : (item.gstInPurchaseRate ?? 0);
          final stockValue = item.stock * effectivePRate;

          // Check if item has variants
          if (item.hasVariants) {
            var variantQuery = db.select(db.itemVariants)
              ..where((v) => v.itemId.equals(item.id));
            final variants = await variantQuery.get();
            for (final variant in variants) {
              final vPRate = (variant.purchaseRate ?? 0) > 0
                  ? variant.purchaseRate!
                  : (variant.gstInPurchaseRate ?? effectivePRate);
              final vStockValue = variant.stock * vPRate;
              details.add(ClosingStockDetail(
                slNo: slNo++,
                itemCode: item.itemCode,
                itemName: item.itemName,
                variantName: variant.name,
                unit: item.unit,
                mrp: variant.mrp ?? item.mrp,
                quantity: variant.stock,
                pRate: vPRate,
                stockValue: vStockValue,
              ));
            }
          } else {
            details.add(ClosingStockDetail(
              slNo: slNo++,
              itemCode: item.itemCode,
              itemName: item.itemName,
              unit: item.unit,
              mrp: item.mrp,
              quantity: item.stock,
              pRate: effectivePRate,
              stockValue: stockValue,
            ));
          }
        }

        _closingStockReport = ClosingStockReportModel(
          branchId: branchId,
          categoryId: categoryId,
          manufacturerId: manufacturerId,
          productId: productId,
          details: details,
        );
        _closingStockList = details;
        _calculateClosingStockTotals();
        log('Offline closing stock: ${details.length} records');
      } catch (e) {
        log('Error fetching offline closing stock: $e');
        _closingStockReport = null;
        _closingStockList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.closingStockReport;
      List<String> queryParams = [];

      if (toDate != null) {
        queryParams.add('toDate=${toDate.toIso8601String()}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }
      if (manufacturerId != null) {
        queryParams.add('manufacturerId=$manufacturerId');
      }
      if (productId != null) {
        queryParams.add('productId=$productId');
      }
      if (includeZeroStock != null) {
        queryParams.add('includeZeroStock=$includeZeroStock');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Closing Stock API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _closingStockReport = ClosingStockReportModel.fromJson(response);
        _closingStockList = _closingStockReport?.details ?? [];

        // Use totals from API response
        if (_closingStockReport?.total != null) {
          _totalQuantity = _closingStockReport!.total!.totalQuantity ?? 0;
          _totalPRate = _closingStockReport!.total!.totalPRate ?? 0;
          _totalStockValue = _closingStockReport!.total!.totalStockValue ?? 0;
          _totalItems = _closingStockList.length;
        } else {
          _calculateClosingStockTotals();
        }

        log('Closing Stock data loaded: ${_closingStockList.length} records');
      } else {
        _closingStockReport = null;
        _closingStockList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
        log('No closing stock data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching closing stock data: $e');
      _closingStockReport = null;
      _closingStockList = [];
      _totalStockValue = 0;
      _totalItems = 0;
      _totalQuantity = 0;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Stock Manufacture data
  Future<void> getStockManufactureData({
    required BuildContext context,
    DateTime? toDate,
    int? branchId,
    int? manufacturerId,
    bool? includeZeroStock,
  }) async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        var query = db.select(db.items).join([
          leftOuterJoin(db.manufacturers, db.manufacturers.id.equalsExp(db.items.manufacturerId)),
        ]);

        final conditions = <Expression<bool>>[];
        if (branchId != null) {
          conditions.add(
            db.items.branchId.equals(branchId) | db.items.branchId.isNull(),
          );
        }
        if (manufacturerId != null) {
          conditions.add(db.items.manufacturerId.equals(manufacturerId));
        }
        conditions.add(db.items.isActive.equals(true));
        if (conditions.isNotEmpty) {
          query.where(conditions.reduce((a, b) => a & b));
        }

        final rows = await query.get();
        List<StockManufacturerDetail> details = [];
        int slNo = 1;

        for (final row in rows) {
          final item = row.readTable(db.items);
          final effectivePRate = item.purchaseRate > 0
              ? item.purchaseRate
              : (item.gstInPurchaseRate ?? 0);
          final stockValue = item.stock * effectivePRate;

          if (item.hasVariants) {
            var variantQuery = db.select(db.itemVariants)
              ..where((v) => v.itemId.equals(item.id));
            final variants = await variantQuery.get();
            for (final variant in variants) {
              final vPRate = (variant.purchaseRate ?? 0) > 0
                  ? variant.purchaseRate!
                  : (variant.gstInPurchaseRate ?? effectivePRate);
              final vStockValue = variant.stock * vPRate;
              details.add(StockManufacturerDetail(
                slNo: slNo++,
                itemCode: item.itemCode,
                itemName: item.itemName,
                variantName: variant.name,
                unit: item.unit,
                quantity: variant.stock,
                pRate: vPRate,
                stockValue: vStockValue,
              ));
            }
          } else {
            details.add(StockManufacturerDetail(
              slNo: slNo++,
              itemCode: item.itemCode,
              itemName: item.itemName,
              unit: item.unit,
              quantity: item.stock,
              pRate: effectivePRate,
              stockValue: stockValue,
            ));
          }
        }

        _stockManufacturerReport = StockManufacturerReportModel(
          branchId: branchId,
          manufacturerId: manufacturerId,
          details: details,
        );
        _stockManufactureList = details;
        _calculateStockManufactureTotals();
        log('Offline stock manufacturer: ${details.length} records');
      } catch (e) {
        log('Error fetching offline stock manufacturer: $e');
        _stockManufacturerReport = null;
        _stockManufactureList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
        _totalPRate = 0;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.stockManufaturer;
      List<String> queryParams = [];

      if (toDate != null) {
        queryParams.add('toDate=${toDate.toIso8601String()}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (manufacturerId != null) {
        queryParams.add('manufacturerId=$manufacturerId');
      }
      if (includeZeroStock != null) {
        queryParams.add('includeZeroStock=$includeZeroStock');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Stock Manufacturer API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _stockManufacturerReport = StockManufacturerReportModel.fromJson(
          response,
        );
        _stockManufactureList = _stockManufacturerReport?.details ?? [];

        // Use totals from API response
        if (_stockManufacturerReport?.total != null) {
          _totalQuantity = _stockManufacturerReport!.total!.totalQuantity ?? 0;
          _totalPRate = _stockManufacturerReport!.total!.totalPRate ?? 0;
          _totalStockValue =
              _stockManufacturerReport!.total!.totalStockValue ?? 0;
          _totalItems = _stockManufactureList.length;
        } else {
          _calculateStockManufactureTotals();
        }

        log(
          'Stock Manufacturer data loaded: ${_stockManufactureList.length} records',
        );
      } else {
        _stockManufacturerReport = null;
        _stockManufactureList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
        _totalPRate = 0;
        log('No stock manufacturer data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching stock manufacturer data: $e');
      _stockManufacturerReport = null;
      _stockManufactureList = [];
      _totalStockValue = 0;
      _totalItems = 0;
      _totalQuantity = 0;
      _totalPRate = 0;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Stock History data
  Future<void> getStockHistoryData({
    required BuildContext context,
    required int productId,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
  }) async {
    // ── OFFLINE: Build stock history from local sales, purchases, and adjustments ──
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        List<StockHistoryDetail> details = [];

        // Get product info
        final product = await (db.select(db.items)
              ..where((t) => t.id.equals(productId)))
            .getSingleOrNull();

        // Sales (quantity out)
        var salesQuery = db.select(db.salesItems).join([
          innerJoin(db.salesHeaders, db.salesHeaders.id.equalsExp(db.salesItems.salesHeaderId)),
          leftOuterJoin(db.customers, db.customers.id.equalsExp(db.salesHeaders.customerId)),
        ]);
        final salesConditions = <Expression<bool>>[db.salesItems.itemId.equals(productId)];
        if (branchId != null) {
          salesConditions.add(
            db.salesHeaders.branchId.equals(branchId) | db.salesHeaders.branchId.isNull(),
          );
        }
        if (fromDate != null) {
          salesConditions.add(db.salesHeaders.invoiceDate.isBiggerOrEqualValue(fromDate));
        }
        if (toDate != null) {
          salesConditions.add(db.salesHeaders.invoiceDate.isSmallerOrEqualValue(toDate));
        }
        salesQuery.where(salesConditions.reduce((a, b) => a & b));
        final salesRows = await salesQuery.get();

        for (final row in salesRows) {
          final header = row.readTable(db.salesHeaders);
          final saleItem = row.readTable(db.salesItems);
          final customer = row.readTableOrNull(db.customers);
          details.add(StockHistoryDetail(
            invoiceDate: header.invoiceDate?.toIso8601String(),
            invoiceType: 'Sale',
            invoiceNo: header.invoiceNumber ?? header.billNo ?? '',
            party: customer?.name ?? 'Walk In',
            quantityIn: 0,
            quantityOut: saleItem.quantity,
          ));
        }

        // Purchases (quantity in)
        var purchaseQuery = db.select(db.purchaseItems).join([
          innerJoin(db.purchaseHeaders, db.purchaseHeaders.purchaseId.equalsExp(db.purchaseItems.purchaseId)),
          leftOuterJoin(db.vendors, db.vendors.id.equalsExp(db.purchaseHeaders.vendorId)),
        ]);
        final purchaseConditions = <Expression<bool>>[db.purchaseItems.itemId.equals(productId)];
        if (branchId != null) {
          purchaseConditions.add(
            db.purchaseHeaders.branchId.equals(branchId) | db.purchaseHeaders.branchId.isNull(),
          );
        }
        if (fromDate != null) {
          purchaseConditions.add(db.purchaseHeaders.invoiceDate.isBiggerOrEqualValue(fromDate));
        }
        if (toDate != null) {
          purchaseConditions.add(db.purchaseHeaders.invoiceDate.isSmallerOrEqualValue(toDate));
        }
        purchaseQuery.where(purchaseConditions.reduce((a, b) => a & b));
        final purchaseRows = await purchaseQuery.get();

        for (final row in purchaseRows) {
          final header = row.readTable(db.purchaseHeaders);
          final purchaseItem = row.readTable(db.purchaseItems);
          final vendor = row.readTableOrNull(db.vendors);
          details.add(StockHistoryDetail(
            invoiceDate: header.invoiceDate.toIso8601String(),
            invoiceType: 'Purchase',
            invoiceNo: header.invoiceNumber,
            party: vendor?.vendorName ?? '',
            quantityIn: purchaseItem.quantity,
            quantityOut: 0,
          ));
        }

        // Stock Adjustments
        var adjQuery = db.select(db.stockAdjustments)
          ..where((t) => t.itemId.equals(productId));
        if (branchId != null) {
          adjQuery = adjQuery..where((t) => t.branchId.equals(branchId) | t.branchId.isNull());
        }
        if (fromDate != null) {
          adjQuery = adjQuery..where((t) => t.adjustmentDate.isBiggerOrEqualValue(fromDate));
        }
        if (toDate != null) {
          adjQuery = adjQuery..where((t) => t.adjustmentDate.isSmallerOrEqualValue(toDate));
        }
        final adjustments = await adjQuery.get();

        for (final adj in adjustments) {
          details.add(StockHistoryDetail(
            invoiceDate: adj.adjustmentDate.toIso8601String(),
            invoiceType: 'Adjustment',
            invoiceNo: '',
            party: adj.reason,
            quantityIn: adj.difference > 0 ? adj.difference : 0,
            quantityOut: adj.difference < 0 ? adj.difference.abs() : 0,
          ));
        }

        // Sort by date
        details.sort((a, b) => (a.invoiceDate ?? '').compareTo(b.invoiceDate ?? ''));

        _stockHistoryReport = StockHistoryReportModel(
          productId: productId,
          productCode: product?.itemCode,
          productName: product?.itemName,
          branchId: branchId,
          details: details,
        );
        _stockHistoryList = details;
        _calculateStockHistoryTotals();
        log('Offline stock history: ${details.length} records');
      } catch (e) {
        log('Error fetching offline stock history: $e');
        _stockHistoryReport = null;
        _stockHistoryList = [];
        _totalQuantityIn = 0;
        _totalQuantityOut = 0;
        _totalItems = 0;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.stockHistory;
      List<String> queryParams = [];

      // productId is required
      queryParams.add('productId=$productId');

      if (fromDate != null) {
        queryParams.add('fromDate=${fromDate.toIso8601String()}');
      }
      if (toDate != null) {
        queryParams.add('toDate=${toDate.toIso8601String()}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      endpoint = '$endpoint?${queryParams.join('&')}';

      log('Stock History API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _stockHistoryReport = StockHistoryReportModel.fromJson(response);
        _stockHistoryList = _stockHistoryReport?.details ?? [];

        // Use totals from API response
        if (_stockHistoryReport?.total != null) {
          _totalQuantityIn = _stockHistoryReport!.total!.totalQuantityIn ?? 0;
          _totalQuantityOut = _stockHistoryReport!.total!.totalQuantityOut ?? 0;
          _totalItems = _stockHistoryList.length;
        } else {
          _calculateStockHistoryTotals();
        }

        log('Stock History data loaded: ${_stockHistoryList.length} records');
      } else {
        _stockHistoryReport = null;
        _stockHistoryList = [];
        _totalQuantityIn = 0;
        _totalQuantityOut = 0;
        _totalItems = 0;
        log('No stock history data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching stock history data: $e');
      _stockHistoryReport = null;
      _stockHistoryList = [];
      _totalQuantityIn = 0;
      _totalQuantityOut = 0;
      _totalItems = 0;
      _isLoading = false;
      notifyListeners();
    }
  }

  void _calculateClosingStockTotals() {
    _totalStockValue = 0;
    _totalItems = _closingStockList.length;
    _totalQuantity = 0;
    _totalPRate = 0;

    for (var item in _closingStockList) {
      _totalStockValue += item.stockValue ?? 0;
      _totalQuantity += item.quantity ?? 0;
      _totalPRate += item.pRate ?? 0;
    }
  }

  void _calculateStockManufactureTotals() {
    _totalStockValue = 0;
    _totalItems = _stockManufactureList.length;
    _totalQuantity = 0;
    _totalPRate = 0;

    for (var item in _stockManufactureList) {
      _totalStockValue += item.stockValue ?? 0;
      _totalQuantity += item.quantity ?? 0;
      _totalPRate += item.pRate ?? 0;
    }
  }

  void _calculateStockHistoryTotals() {
    _totalItems = _stockHistoryList.length;
    _totalQuantityIn = 0;
    _totalQuantityOut = 0;

    for (var item in _stockHistoryList) {
      _totalQuantityIn += item.quantityIn ?? 0;
      _totalQuantityOut += item.quantityOut ?? 0;
    }
  }

  void _calculateStockCategoryTotals() {
    _totalStockValue = 0;
    _totalItems = _stockCategoryList.length;
    _totalQuantity = 0;
    _totalPRate = 0;

    for (var item in _stockCategoryList) {
      _totalStockValue += item.stockValue ?? 0;
      _totalQuantity += item.quantity ?? 0;
      _totalPRate += item.pRate ?? 0;
    }
  }

  void _calculateNegativeStockTotals() {
    _totalItems = _negativeStockReport?.totalItems ?? _negativeStockList.length;
    _totalQuantity = 0;
    _totalStockValue = 0;

    for (var item in _negativeStockList) {
      _totalQuantity += item.stock ?? 0;
      _totalStockValue +=
          (item.stock ?? 0).abs() * (item.purchaseRate ?? 0);
    }
  }

  // Fetch Negative Stock data
  Future<void> getNegativeStockData({
    required BuildContext context,
    DateTime? toDate,
    int? branchId,
  }) async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;

        // Join items with categories to get category name
        var query = db.select(db.items).join([
          leftOuterJoin(
            db.categories,
            db.categories.id.equalsExp(db.items.categoryId),
          ),
        ]);

        final conditions = <Expression<bool>>[];
        // Only items with negative stock
        conditions.add(db.items.stock.isSmallerThanValue(0));
        conditions.add(db.items.isActive.equals(true));
        if (branchId != null) {
          conditions.add(
            db.items.branchId.equals(branchId) | db.items.branchId.isNull(),
          );
        }
        query.where(conditions.reduce((a, b) => a & b));

        final rows = await query.get();
        List<NegativeStockDetail> details = [];
        int slNo = 1;

        for (final row in rows) {
          final item = row.readTable(db.items);
          final category = row.readTableOrNull(db.categories);

          // Check item-level negative stock
          if (!item.hasVariants) {
            details.add(NegativeStockDetail(
              slNo: slNo++,
              itemId: item.id,
              variantId: null,
              itemCode: item.itemCode,
              itemName: item.itemName,
              variantName: null,
              unit: item.unit,
              category: category?.categoryName,
              stock: item.stock,
              saleRate: item.salesRate,
              purchaseRate: item.purchaseRate,
            ));
          } else {
            // Check variants for negative stock
            final variants = await (db.select(db.itemVariants)
                  ..where((v) =>
                      v.itemId.equals(item.id) &
                      v.stock.isSmallerThanValue(0)))
                .get();
            for (final variant in variants) {
              details.add(NegativeStockDetail(
                slNo: slNo++,
                itemId: item.id,
                variantId: variant.id,
                itemCode: item.itemCode,
                itemName: item.itemName,
                variantName: variant.name,
                unit: item.unit,
                category: category?.categoryName,
                stock: variant.stock,
                saleRate: variant.saleRate ?? item.salesRate,
                purchaseRate: variant.purchaseRate ?? item.purchaseRate,
              ));
            }
          }
        }

        _negativeStockReport = NegativeStockReportModel(
          branchId: branchId,
          totalItems: details.length,
          rows: details,
        );
        _negativeStockList = details;
        _calculateNegativeStockTotals();
        log('Offline negative stock: ${details.length} records');
      } catch (e) {
        log('Error fetching offline negative stock: $e');
        _negativeStockReport = null;
        _negativeStockList = [];
        _totalItems = 0;
        _totalQuantity = 0;
        _totalStockValue = 0;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.negativeStock;
      List<String> queryParams = [];

      if (toDate != null) {
        queryParams.add('toDate=${DateFormat('yyyy-MM-dd').format(toDate)}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Negative Stock API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _negativeStockReport = NegativeStockReportModel.fromJson(response);
        _negativeStockList = _negativeStockReport?.rows ?? [];
        _calculateNegativeStockTotals();
        log('Negative Stock data loaded: ${_negativeStockList.length} records');
      } else {
        _negativeStockReport = null;
        _negativeStockList = [];
        _totalItems = 0;
        _totalQuantity = 0;
        _totalStockValue = 0;
        log('No negative stock data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching negative stock data: $e');
      _negativeStockReport = null;
      _negativeStockList = [];
      _totalItems = 0;
      _totalQuantity = 0;
      _totalStockValue = 0;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Stock Category data
  Future<void> getStockCategoryData({
    required BuildContext context,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    bool? includeZeroStock,
  }) async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        var query = db.select(db.items).join([
          leftOuterJoin(db.categories, db.categories.id.equalsExp(db.items.categoryId)),
        ]);

        final conditions = <Expression<bool>>[];
        if (branchId != null) {
          conditions.add(
            db.items.branchId.equals(branchId) | db.items.branchId.isNull(),
          );
        }
        if (categoryId != null) {
          conditions.add(db.items.categoryId.equals(categoryId));
        }
        conditions.add(db.items.isActive.equals(true));
        if (conditions.isNotEmpty) {
          query.where(conditions.reduce((a, b) => a & b));
        }

        final rows = await query.get();
        List<StockCategoryDetail> details = [];
        int slNo = 1;

        for (final row in rows) {
          final item = row.readTable(db.items);
          final effectivePRate = item.purchaseRate > 0
              ? item.purchaseRate
              : (item.gstInPurchaseRate ?? 0);
          final stockValue = item.stock * effectivePRate;

          if (item.hasVariants) {
            var variantQuery = db.select(db.itemVariants)
              ..where((v) => v.itemId.equals(item.id));
            final variants = await variantQuery.get();
            for (final variant in variants) {
              final vPRate = (variant.purchaseRate ?? 0) > 0
                  ? variant.purchaseRate!
                  : (variant.gstInPurchaseRate ?? effectivePRate);
              final vStockValue = variant.stock * vPRate;
              details.add(StockCategoryDetail(
                slNo: slNo++,
                itemCode: item.itemCode,
                itemName: item.itemName,
                variantName: variant.name,
                unit: item.unit,
                quantity: variant.stock,
                pRate: vPRate,
                stockValue: vStockValue,
              ));
            }
          } else {
            details.add(StockCategoryDetail(
              slNo: slNo++,
              itemCode: item.itemCode,
              itemName: item.itemName,
              unit: item.unit,
              quantity: item.stock,
              pRate: effectivePRate,
              stockValue: stockValue,
            ));
          }
        }

        _stockCategoryReport = StockCategoryReportModel(
          branchId: branchId,
          categoryId: categoryId,
          details: details,
        );
        _stockCategoryList = details;
        _calculateStockCategoryTotals();
        log('Offline stock category: ${details.length} records');
      } catch (e) {
        log('Error fetching offline stock category: $e');
        _stockCategoryReport = null;
        _stockCategoryList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
        _totalPRate = 0;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.stockCategory;
      List<String> queryParams = [];

      if (toDate != null) {
        queryParams.add('toDate=${toDate.toIso8601String()}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }
      if (includeZeroStock != null) {
        queryParams.add('includeZeroStock=$includeZeroStock');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Stock Category API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _stockCategoryReport = StockCategoryReportModel.fromJson(response);
        _stockCategoryList = _stockCategoryReport?.details ?? [];

        // Use totals from API response
        if (_stockCategoryReport?.total != null) {
          _totalQuantity = _stockCategoryReport!.total!.totalQuantity ?? 0;
          _totalPRate = _stockCategoryReport!.total!.totalPRate ?? 0;
          _totalStockValue = _stockCategoryReport!.total!.totalStockValue ?? 0;
          _totalItems = _stockCategoryList.length;
        } else {
          _calculateStockCategoryTotals();
        }

        log('Stock Category data loaded: ${_stockCategoryList.length} records');
      } else {
        _stockCategoryReport = null;
        _stockCategoryList = [];
        _totalStockValue = 0;
        _totalItems = 0;
        _totalQuantity = 0;
        _totalPRate = 0;
        log('No stock category data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching stock category data: $e');
      _stockCategoryReport = null;
      _stockCategoryList = [];
      _totalStockValue = 0;
      _totalItems = 0;
      _totalQuantity = 0;
      _totalPRate = 0;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch data based on report type
  Future<void> fetchReportData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    int? manufacturerId,
    int? productId,
    bool? includeZeroStock,
  }) async {
    switch (_selectedReportType) {
      case 'Closing Stock':
        await getClosingStockData(
          context: context,
          toDate: toDate,
          branchId: branchId,
          categoryId: categoryId,
          manufacturerId: manufacturerId,
          productId: productId,
          includeZeroStock: includeZeroStock,
        );
        break;
      case 'Stock Manufacture':
        await getStockManufactureData(
          context: context,
          toDate: toDate,
          branchId: branchId,
          manufacturerId: manufacturerId,
          includeZeroStock: includeZeroStock,
        );
        break;
      case 'Stock History':
        if (productId != null) {
          await getStockHistoryData(
            context: context,
            productId: productId,
            fromDate: fromDate,
            toDate: toDate,
            branchId: branchId,
          );
        } else {
          NotifySnackBar.show(
            'Please select a product for Stock History',
            SnackBarType.Fail,
          );
        }
        break;
      case 'Stock Category':
        await getStockCategoryData(
          context: context,
          toDate: toDate,
          branchId: branchId,
          categoryId: categoryId,
          includeZeroStock: includeZeroStock,
        );
        break;
      case 'Negative Stock':
        await getNegativeStockData(
          context: context,
          toDate: toDate,
          branchId: branchId,
        );
        break;
      default:
        _closingStockList = [];
        _stockManufactureList = [];
        _stockHistoryList = [];
        _stockCategoryList = [];
        _negativeStockList = [];
        notifyListeners();
    }
  }

  // Clear data
  // POS categories for filter dialog
  List<PosCategory> _posCategories = [];
  List<PosCategory> get posCategories => _posCategories;

  Future<void> fetchPosCategories() async {
    // ── OFFLINE: Load from local DB ──
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final localCategories = await db.select(db.categories).get();
        _posCategories = localCategories.map((c) => PosCategory(
          id: c.id,
          categoryCode: c.categoryCode,
          categoryName: c.categoryName,
        )).toList();
      } catch (e) {
        log('Error fetching offline categories: $e');
        _posCategories = [];
      }
      notifyListeners();
      return;
    }

    // ── ONLINE: Fetch from API ──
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

  // Product search for filter dialog using POS API
  List<Items> _searchedProducts = [];
  List<Items> get searchedProducts => _searchedProducts;
  bool _isSearchingProducts = false;
  bool get isSearchingProducts => _isSearchingProducts;

  Future<void> searchProducts({
    required String query,
    int? branchId,
  }) async {
    // ── OFFLINE: Search from local DB ──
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
        final lowerQuery = '%${query.toLowerCase()}%';
        var itemQuery = db.select(db.items)
          ..where((t) => t.itemName.lower().like(lowerQuery) |
              t.itemCode.lower().like(lowerQuery));
        if (branchId != null) {
          itemQuery = itemQuery..where((t) => t.branchId.equals(branchId));
        }
        itemQuery = itemQuery..limit(20);
        final localItems = await itemQuery.get();

        _searchedProducts = localItems.map((item) => Items(
          id: item.id,
          itemCode: item.itemCode,
          itemName: item.itemName,
          stock: item.stock,
          purchaseRate: item.purchaseRate,
          salesRate: item.salesRate,
          mrp: item.mrp,
          branchId: item.branchId,
          categoryId: item.categoryId,
        )).toList();
      } catch (e) {
        log('Error searching offline products: $e');
        _searchedProducts = [];
      }
      _isSearchingProducts = false;
      notifyListeners();
      return;
    }

    // ── ONLINE: Search via API ──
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

  void clearData() {
    _closingStockReport = null;
    _closingStockList = [];
    _stockManufacturerReport = null;
    _stockManufactureList = [];
    _stockHistoryReport = null;
    _stockHistoryList = [];
    _stockCategoryReport = null;
    _stockCategoryList = [];
    _negativeStockReport = null;
    _negativeStockList = [];
    _expandedIndex = null;
    _totalStockValue = 0;
    _totalItems = 0;
    _totalQuantity = 0;
    _totalPRate = 0;
    _totalQuantityIn = 0;
    _totalQuantityOut = 0;
    notifyListeners();
  }

  // Reset all including report type
  void resetAll() {
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedCategoryName = null;
    _selectedManufacturerId = null;
    _selectedManufacturerName = null;
    _selectedProductId = null;
    _selectedProductName = null;
    _includeZeroStock = false;
    clearData();
  }

  // Export current report to Excel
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
      excel.rename('Sheet1', sheetName);
      final sheet = excel[sheetName];

      switch (_selectedReportType) {
        case 'Closing Stock':
          _exportClosingStockToExcel(sheet);
          break;
        case 'Stock Manufacture':
          _exportStockManufactureToExcel(sheet);
          break;
        case 'Stock History':
          _exportStockHistoryToExcel(sheet);
          break;
        case 'Stock Category':
          _exportStockCategoryToExcel(sheet);
          break;
        case 'Negative Stock':
          _exportNegativeStockToExcel(sheet);
          break;
      }

      // Save the file
      final bytes = excel.encode();
      if (bytes != null) {
        final directory = await getTemporaryDirectory();
        final fileName =
            '${_selectedReportType!.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
        final filePath = '${directory.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(bytes);

        // Share the file
        final box = context.findRenderObject() as RenderBox?;
        await Share.shareXFiles([XFile(filePath)], text: 'Stock Report',
          sharePositionOrigin: box != null
              ? box.localToGlobal(Offset.zero) & box.size
              : Rect.zero,
        );

        NotifySnackBar.show(
          'Report exported successfully',
          SnackBarType.Success,
        );
      }

      log('Excel file exported');
    } catch (e) {
      log('Error exporting to Excel: $e');
      NotifySnackBar.show('Failed to export report', SnackBarType.Fail);
    }
  }

  // Export Closing Stock to Excel
  void _exportClosingStockToExcel(Sheet sheet) {
    final columnWidths = [8.0, 15.0, 25.0, 12.0, 12.0, 12.0, 12.0, 15.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Sl No',
      'Item Code',
      'Item Name',
      'Unit',
      'MRP',
      'Qty',
      'P.Rate',
      'Stock Value',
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

    for (int rowIndex = 0; rowIndex < _closingStockList.length; rowIndex++) {
      final item = _closingStockList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName = (item.variantName != null && item.variantName!.isNotEmpty)
          ? '${item.itemName ?? ''} - ${item.variantName}'
          : item.itemName ?? '';

      final rowData = [
        (item.slNo ?? 0).toString(),
        item.itemCode ?? '',
        itemDisplayName,
        item.unit ?? '',
        (item.mrp ?? 0).toStringAsFixed(2),
        (item.quantity ?? 0).toStringAsFixed(2),
        (item.pRate ?? 0).toStringAsFixed(2),
        (item.stockValue ?? 0).toStringAsFixed(2),
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(
          rowData[colIndex],
        );
      }
    }

    // Add total row
    final totalRow = _closingStockList.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue(
      'Total',
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(
      bold: true,
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
        .value = TextCellValue(
      _totalQuantity.toStringAsFixed(2),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow))
        .value = TextCellValue(
      _totalPRate.toStringAsFixed(2),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
        .value = TextCellValue(
      _totalStockValue.toStringAsFixed(2),
    );
  }

  // Export Stock Manufacture to Excel
  void _exportStockManufactureToExcel(Sheet sheet) {
    final columnWidths = [8.0, 15.0, 25.0, 12.0, 12.0, 12.0, 15.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Sl No',
      'Item Code',
      'Item Name',
      'Qty',
      'Unit',
      'P.Rate',
      'Stock Value',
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

    for (
      int rowIndex = 0;
      rowIndex < _stockManufactureList.length;
      rowIndex++
    ) {
      final item = _stockManufactureList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName = (item.variantName != null && item.variantName!.isNotEmpty)
          ? '${item.itemName ?? '-'} - ${item.variantName}'
          : item.itemName ?? '-';

      final rowData = [
        (item.slNo ?? rowIndex + 1).toString(),
        item.itemCode ?? '-',
        itemDisplayName,
        (item.quantity ?? 0).toString(),
        item.unit ?? '-',
        (item.pRate ?? 0).toStringAsFixed(2),
        (item.stockValue ?? 0).toStringAsFixed(2),
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(
          rowData[colIndex],
        );
      }
    }

    // Add total row
    final totalRow = _stockManufactureList.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue(
      'Total',
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(
      bold: true,
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: totalRow))
        .value = TextCellValue(
      _totalQuantity.toString(),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
        .value = TextCellValue(
      _totalPRate.toStringAsFixed(2),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow))
        .value = TextCellValue(
      _totalStockValue.toStringAsFixed(2),
    );
  }

  // Export Stock History to Excel
  void _exportStockHistoryToExcel(Sheet sheet) {
    final columnWidths = [15.0, 15.0, 15.0, 20.0, 12.0, 12.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Date',
      'Type',
      'Invoice No',
      'Party',
      'Qty In',
      'Qty Out',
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

    for (int rowIndex = 0; rowIndex < _stockHistoryList.length; rowIndex++) {
      final item = _stockHistoryList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (item.invoiceDate != null) {
        try {
          final date = DateTime.parse(item.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = item.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        item.invoiceType ?? '-',
        item.invoiceNo ?? '-',
        item.party ?? '-',
        (item.quantityIn ?? 0).toString(),
        (item.quantityOut ?? 0).toString(),
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(
          rowData[colIndex],
        );
      }
    }

    // Add total row
    final totalRow = _stockHistoryList.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue(
      'Total',
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(
      bold: true,
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: totalRow))
        .value = TextCellValue(
      _totalQuantityIn.toString(),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
        .value = TextCellValue(
      _totalQuantityOut.toString(),
    );
  }

  // Export Stock Category to Excel
  void _exportStockCategoryToExcel(Sheet sheet) {
    final columnWidths = [8.0, 15.0, 25.0, 12.0, 12.0, 12.0, 15.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Sl No',
      'Item Code',
      'Item Name',
      'Qty',
      'Unit',
      'P.Rate',
      'Stock Value',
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

    for (int rowIndex = 0; rowIndex < _stockCategoryList.length; rowIndex++) {
      final item = _stockCategoryList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName = (item.variantName != null && item.variantName!.isNotEmpty)
          ? '${item.itemName ?? '-'} - ${item.variantName}'
          : item.itemName ?? '-';

      final rowData = [
        (item.slNo ?? rowIndex + 1).toString(),
        item.itemCode ?? '-',
        itemDisplayName,
        (item.quantity ?? 0).toString(),
        item.unit ?? '-',
        (item.pRate ?? 0).toStringAsFixed(2),
        (item.stockValue ?? 0).toStringAsFixed(2),
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(
          rowData[colIndex],
        );
      }
    }

    // Add total row
    final totalRow = _stockCategoryList.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue(
      'Total',
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(
      bold: true,
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: totalRow))
        .value = TextCellValue(
      _totalQuantity.toString(),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
        .value = TextCellValue(
      _totalPRate.toStringAsFixed(2),
    );
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow))
        .value = TextCellValue(
      _totalStockValue.toStringAsFixed(2),
    );
  }

  void _exportNegativeStockToExcel(Sheet sheet) {
    final columnWidths = [8.0, 15.0, 25.0, 18.0, 12.0, 14.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Sl No',
      'Item Code',
      'Item Name',
      'Category',
      'Unit',
      'Stock',
      'Sale Rate',
      'Purchase Rate',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#C00000'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < _negativeStockList.length; rowIndex++) {
      final item = _negativeStockList[rowIndex];
      final row = rowIndex + 1;

      final itemDisplayName =
          (item.variantName != null && item.variantName!.isNotEmpty)
              ? '${item.itemName ?? '-'} - ${item.variantName}'
              : item.itemName ?? '-';

      final rowData = [
        (item.slNo ?? rowIndex + 1).toString(),
        item.itemCode ?? '-',
        itemDisplayName,
        item.category ?? '-',
        item.unit ?? '-',
        (item.stock ?? 0).toString(),
        (item.saleRate ?? 0).toStringAsFixed(2),
        (item.purchaseRate ?? 0).toStringAsFixed(2),
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(rowData[colIndex]);
      }
    }
  }
}
