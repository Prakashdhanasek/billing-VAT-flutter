import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/database/dao/purchase_dao.dart';
import 'package:accounting_flutter/database/dao/sales_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_register_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/purchase_register_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/purchase_taxsplit_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_spit_tax_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/gstr1_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_tax_split_summary_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class TaxReportController extends ChangeNotifier {
  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Report type selection
  String? _selectedReportType;
  String? get selectedReportType => _selectedReportType;

  // Filter dates
  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  // Party filter
  String? _selectedPartyName;
  int? _selectedCustomerId;
  String? get selectedPartyName => _selectedPartyName;
  int? get selectedCustomerId => _selectedCustomerId;

  // Vendor filter
  String? _selectedVendorName;
  int? _selectedVendorId;
  String? get selectedVendorName => _selectedVendorName;
  int? get selectedVendorId => _selectedVendorId;

  // Branch filter
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Alias getters for easier access
  String? get customerName => _selectedPartyName;
  int? get customerId => _selectedCustomerId;
  String? get vendorName => _selectedVendorName;
  int? get vendorId => _selectedVendorId;
  int? get branchId => _selectedBranchId;

  // Expanded row index
  int? _expandedIndex;
  int? get expandedIndex => _expandedIndex;

  // Sale type filter (for Sales Tax Split Summary / GSTR1)
  String? _selectedSaleType;
  String? get selectedSaleType => _selectedSaleType;

  // Bill type filter (for GSTR1)
  String _selectedBillType = 'B2B';
  String get selectedBillType => _selectedBillType;

  // Report types list
  final List<String> reportTypes = [
    'Sales Register',
    'Purchase Register',
    'Sales Tax Split Report',
    'Purchase Tax Split Report',
    'Sales Tax Split Summary Report',
    'GSTR1',
  ];

  // Sales Register data
  GetSalesRegisterModel? _salesRegisterData;
  GetSalesRegisterModel? get salesRegisterData => _salesRegisterData;

  // Sales Register list
  List<SalesRegisterDetail> get salesRegisterList =>
      _salesRegisterData?.details ?? [];

  // Sales Register total
  SalesRegisterTotal? get salesRegisterTotal => _salesRegisterData?.total;
  SalesRegisterTotal? get salesRegisterTotals => _salesRegisterData?.total;

  // Purchase Register data
  PurchaseRegisterResponseModel? _purchaseRegisterData;
  PurchaseRegisterResponseModel? get purchaseRegisterData =>
      _purchaseRegisterData;

  // Purchase Register list
  List<PurchaseRegisterDetail> get purchaseRegisterList =>
      _purchaseRegisterData?.details ?? [];

  // Purchase Register total
  PurchaseRegisterTotal? get purchaseRegisterTotal =>
      _purchaseRegisterData?.total;
  PurchaseRegisterTotal? get purchaseRegisterTotals =>
      _purchaseRegisterData?.total;

  // Sales Tax Split data
  SalesTaxSplitResponseModel? _salesTaxSplitData;
  SalesTaxSplitResponseModel? get salesTaxSplitData => _salesTaxSplitData;

  // Sales Tax Split list
  List<SalesTaxSplitDetail> get salesTaxSplitList =>
      _salesTaxSplitData?.details ?? [];

  // Sales Tax Split total
  SalesTaxSplitTotal? get salesTaxSplitTotal => _salesTaxSplitData?.total;
  SalesTaxSplitTotal? get salesTaxSplitTotals => _salesTaxSplitData?.total;

  // GSTR1 data
  Gstr1ResponseModel? _gstr1Data;
  Gstr1ResponseModel? get gstr1Data => _gstr1Data;
  List<Gstr1Detail> get gstr1List => _gstr1Data?.details ?? [];
  Gstr1Total? get gstr1Total => _gstr1Data?.total;

  // Sales Tax Split Summary data
  SalesTaxSplitSummaryResponseModel? _salesTaxSplitSummaryData;
  SalesTaxSplitSummaryResponseModel? get salesTaxSplitSummaryData =>
      _salesTaxSplitSummaryData;

  List<SalesTaxSplitSummaryDetail> get salesTaxSplitSummaryList =>
      _salesTaxSplitSummaryData?.details ?? [];

  SalesTaxSplitSummaryTotal? get salesTaxSplitSummaryTotal =>
      _salesTaxSplitSummaryData?.total;

  // Purchase Tax Split data
  PurchaseTaxSplitResponseModel? _purchaseTaxSplitData;
  PurchaseTaxSplitResponseModel? get purchaseTaxSplitData =>
      _purchaseTaxSplitData;

  // Purchase Tax Split list
  List<PurchaseTaxSplitDetail> get purchaseTaxSplitList =>
      _purchaseTaxSplitData?.details ?? [];

  // Purchase Tax Split total
  PurchaseTaxSplitTotal? get purchaseTaxSplitTotal =>
      _purchaseTaxSplitData?.total;
  PurchaseTaxSplitTotal? get purchaseTaxSplitTotals =>
      _purchaseTaxSplitData?.total;

  bool get hasActiveFilters =>
      _fromDate != null ||
      _toDate != null ||
      _selectedCustomerId != null ||
      _selectedVendorId != null ||
      _selectedBranchId != null ||
      _selectedSaleType != null;

  // Get total amount (for Sales Register)
  num get totalSalesRegisterAmount => salesRegisterTotal?.totalAmount ?? 0;

  // Get total tax amount (for Sales Register)
  num get totalSalesRegisterTaxAmount =>
      salesRegisterTotal?.totalTaxAmount ?? 0;

  // Get total taxable amount (for Sales Register)
  num get totalSalesRegisterTaxableAmount =>
      salesRegisterTotal?.totalTaxableAmount ?? 0;

  // Get total count (for Sales Register)
  int get totalSalesRegisterCount => salesRegisterList.length;

  // Get total amount (for Purchase Register)
  num get totalPurchaseRegisterAmount =>
      purchaseRegisterTotal?.totalAmount ?? 0;

  // Get total tax amount (for Purchase Register)
  num get totalPurchaseRegisterTaxAmount =>
      purchaseRegisterTotal?.totalTaxAmount ?? 0;

  // Get total count (for Purchase Register)
  int get totalPurchaseRegisterCount => purchaseRegisterList.length;

  // Get total amount (for Sales Tax Split)
  num get totalSalesTaxSplitAmount => salesTaxSplitTotal?.totalAmount ?? 0;

  // Get total tax amount (for Sales Tax Split)
  num get totalSalesTaxSplitTaxAmount =>
      salesTaxSplitTotal?.totalTaxAmount ?? 0;

  // Get total count (for Sales Tax Split)
  int get totalSalesTaxSplitCount => salesTaxSplitList.length;

  // Get total amount (for Purchase Tax Split)
  num get totalPurchaseTaxSplitAmount =>
      purchaseTaxSplitTotal?.totalAmount ?? 0;

  // Get total tax amount (for Purchase Tax Split)
  num get totalPurchaseTaxSplitTaxAmount =>
      purchaseTaxSplitTotal?.totalTaxAmount ?? 0;

  // Get total count (for Purchase Tax Split)
  int get totalPurchaseTaxSplitCount => purchaseTaxSplitList.length;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedPartyName = null;
    _selectedCustomerId = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedSaleType = null;
    _selectedBillType = 'B2B';
    _expandedIndex = null;
    _salesRegisterData = null;
    _purchaseRegisterData = null;
    _salesTaxSplitData = null;
    _purchaseTaxSplitData = null;
    _salesTaxSplitSummaryData = null;
    _gstr1Data = null;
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

  // Clear filters
  void clearFilters() {
    _fromDate = null;
    _toDate = null;
    _selectedPartyName = null;
    _selectedCustomerId = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedSaleType = null;
    _selectedBillType = 'B2B';
    notifyListeners();
  }

  // Set all filters at once
  void setFilters({
    DateTime? fromDate,
    DateTime? toDate,
    int? customerId,
    String? customerName,
    int? vendorId,
    String? vendorName,
    int? branchId,
    String? saleType,
    String? billType,
  }) {
    _fromDate = fromDate;
    _toDate = toDate;
    _selectedCustomerId = customerId;
    _selectedPartyName = customerName;
    _selectedVendorId = vendorId;
    _selectedVendorName = vendorName;
    _selectedBranchId = branchId;
    _selectedSaleType = saleType;
    if (billType != null) _selectedBillType = billType;
    notifyListeners();
  }

  // Reset filters (alias for clearFilters)
  void resetFilters() {
    clearFilters();
  }

  // Set selected party (customer)
  void setSelectedParty({String? name, int? customerId}) {
    _selectedPartyName = name;
    _selectedCustomerId = customerId;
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

  // Fetch Sales Register data
  Future<void> getSalesRegisterData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? customerId,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final query = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            if (customerId != null) {
              condition = condition & t.customerId.equals(customerId);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();
        final List<SalesRegisterDetail> details = [];
        double totalTaxable = 0, totalTax = 0, totalAmt = 0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];
          String? customerName;
          String? gstin;
          if (h.customerId != null) {
            final customer = await (db.select(db.customers)
                  ..where((c) => c.id.equals(h.customerId!)))
                .getSingleOrNull();
            customerName = customer?.name;
            gstin = customer?.gstin;
          }
          final taxable = (h.subtotal ?? 0.0) - h.discount;
          final tax = h.tax ?? 0.0;
          final total = h.total ?? 0.0;
          details.add(SalesRegisterDetail(
            no: i + 1,
            invoiceDate: h.invoiceDate?.toIso8601String(),
            invoiceNo: h.invoiceNumber,
            refNo: h.billNo,
            party: customerName ?? 'Walk-in Customer',
            narration: null,
            gstin: gstin,
            taxableAmount: taxable,
            taxAmount: tax,
            totalAmount: total,
          ));
          totalTaxable += taxable;
          totalTax += tax;
          totalAmt += total;
        }

        _salesRegisterData = GetSalesRegisterModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          customerId: customerId,
          details: details,
          total: SalesRegisterTotal(
            totalTaxableAmount: totalTaxable,
            totalTaxAmount: totalTax,
            totalAmount: totalAmt,
          ),
        );
        log('Offline sales register: ${details.length} records');
      } catch (e) {
        log('Error fetching offline sales register: $e');
        _salesRegisterData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.salesRegister;
      List<String> queryParams = [];

      if (fromDate != null) {
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (customerId != null) {
        queryParams.add('customerId=$customerId');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Sales Register API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _salesRegisterData = GetSalesRegisterModel.fromJson(response);
        log('Sales Register data loaded: ${salesRegisterList.length} records');
      } else {
        _salesRegisterData = null;
        log('No sales register data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales register data: $e');
      _salesRegisterData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Purchase Register data
  Future<void> getPurchaseRegisterData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? vendorId,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final query = db.select(db.purchaseHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            if (vendorId != null) {
              condition = condition & t.vendorId.equals(vendorId);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();
        final List<PurchaseRegisterDetail> details = [];
        double totalTaxable = 0, totalTax = 0, totalAmt = 0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];
          String? vendorName;
          String? gstin;
          final vendor = await (db.select(db.vendors)
                ..where((v) => v.id.equals(h.vendorId)))
              .getSingleOrNull();
          vendorName = vendor?.vendorCode ?? vendor?.vendorName;
          gstin = vendor?.gstNumber;

          final taxable = h.subTotal;
          final tax = h.taxAmount;
          final total = h.grandTotal;
          details.add(PurchaseRegisterDetail(
            no: i + 1,
            invoiceDate: h.invoiceDate.toIso8601String(),
            invoiceNo: h.invoiceNumber,
            refNo: '${i + 1}',
            party: vendorName ?? 'Unknown Vendor',
            narration: h.remarks,
            gstin: gstin,
            taxableAmount: taxable,
            taxAmount: tax,
            totalAmount: total,
          ));
          totalTaxable += taxable;
          totalTax += tax;
          totalAmt += total;
        }

        _purchaseRegisterData = PurchaseRegisterResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          vendorId: vendorId,
          details: details,
          total: PurchaseRegisterTotal(
            totalTaxableAmount: totalTaxable,
            totalTaxAmount: totalTax,
            totalAmount: totalAmt,
          ),
        );
        log('Offline purchase register: ${details.length} records');
      } catch (e) {
        log('Error fetching offline purchase register: $e');
        _purchaseRegisterData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.purchaseRegister;
      List<String> queryParams = [];

      if (fromDate != null) {
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (vendorId != null) {
        queryParams.add('vendorId=$vendorId');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Purchase Register API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _purchaseRegisterData = PurchaseRegisterResponseModel.fromJson(
          response,
        );
        log(
          'Purchase Register data loaded: ${purchaseRegisterList.length} records',
        );
      } else {
        _purchaseRegisterData = null;
        log('No purchase register data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching purchase register data: $e');
      _purchaseRegisterData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Sales Tax Split data
  Future<void> getSalesTaxSplitData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final salesDao = SalesDao(db);
        final query = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();
        final List<SalesTaxSplitDetail> details = [];
        num tAmt0=0,tSgst0=0,tCgst0=0;
        num tAmt1=0,tSgst1=0,tCgst1=0;
        num tAmt3=0,tSgst3=0,tCgst3=0;
        num tAmt5=0,tSgst5=0,tCgst5=0;
        num tAmt12=0,tSgst12=0,tCgst12=0;
        num tAmt18=0,tSgst18=0,tCgst18=0;
        num tAmt40=0,tSgst40=0,tCgst40=0;
        num tCashDiscount=0,tRoundOff=0,tTotal=0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];
          String? customerName;
          String? gstin;
          if (h.customerId != null) {
            final customer = await (db.select(db.customers)
                  ..where((c) => c.id.equals(h.customerId!)))
                .getSingleOrNull();
            customerName = customer?.name;
            gstin = customer?.gstin;
          }

          final items = await salesDao.getItemsByHeader(h.id);
          num amt0=0,sgst0=0,cgst0=0;
          num amt1=0,sgst1=0,cgst1=0;
          num amt3=0,sgst3=0,cgst3=0;
          num amt5=0,sgst5=0,cgst5=0;
          num amt12=0,sgst12=0,cgst12=0;
          num amt18=0,sgst18=0,cgst18=0;
          num amt40=0,sgst40=0,cgst40=0;

          for (final item in items) {
            final taxable = item.amount - item.tax;
            final halfTax = item.tax / 2;
            final pct = item.taxPercent.round();
            switch (pct) {
              case 0:
                amt0 += taxable; sgst0 += halfTax; cgst0 += halfTax;
                break;
              case 1:
                amt1 += taxable; sgst1 += halfTax; cgst1 += halfTax;
                break;
              case 3:
                amt3 += taxable; sgst3 += halfTax; cgst3 += halfTax;
                break;
              case 5:
                amt5 += taxable; sgst5 += halfTax; cgst5 += halfTax;
                break;
              case 12:
                amt12 += taxable; sgst12 += halfTax; cgst12 += halfTax;
                break;
              case 18:
                amt18 += taxable; sgst18 += halfTax; cgst18 += halfTax;
                break;
              default:
                amt40 += taxable; sgst40 += halfTax; cgst40 += halfTax;
            }
          }

          final cashDiscount = h.cashDiscount;
          final roundOff = h.roundOff;
          final billTotal = h.total ?? 0.0;

          details.add(SalesTaxSplitDetail(
            no: i + 1,
            invoiceDate: h.invoiceDate?.toIso8601String(),
            invoiceType: 'Sales',
            invoiceNo: h.invoiceNumber,
            party: customerName ?? 'Walk-in Customer',
            mop: h.paymentMethod,
            gstin: gstin,
            amount0: amt0, sgst0: sgst0, cgst0: cgst0,
            amount1: amt1, sgst1: sgst1, cgst1: cgst1,
            amount3: amt3, sgst3: sgst3, cgst3: cgst3,
            amount5: amt5, sgst5: sgst5, cgst5: cgst5,
            amount12: amt12, sgst12: sgst12, cgst12: cgst12,
            amount18: amt18, sgst18: sgst18, cgst18: cgst18,
            amount40: amt40, sgst40: sgst40, cgst40: cgst40,
            cashDiscount: cashDiscount,
            roundOff: roundOff,
            total: billTotal,
          ));

          tAmt0+=amt0; tSgst0+=sgst0; tCgst0+=cgst0;
          tAmt1+=amt1; tSgst1+=sgst1; tCgst1+=cgst1;
          tAmt3+=amt3; tSgst3+=sgst3; tCgst3+=cgst3;
          tAmt5+=amt5; tSgst5+=sgst5; tCgst5+=cgst5;
          tAmt12+=amt12; tSgst12+=sgst12; tCgst12+=cgst12;
          tAmt18+=amt18; tSgst18+=sgst18; tCgst18+=cgst18;
          tAmt40+=amt40; tSgst40+=sgst40; tCgst40+=cgst40;
          tCashDiscount+=cashDiscount;
          tRoundOff+=roundOff;
          tTotal+=billTotal;
        }

        _salesTaxSplitData = SalesTaxSplitResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          details: details,
          total: SalesTaxSplitTotal(
            amount0: tAmt0, sgst0: tSgst0, cgst0: tCgst0,
            amount1: tAmt1, sgst1: tSgst1, cgst1: tCgst1,
            amount3: tAmt3, sgst3: tSgst3, cgst3: tCgst3,
            amount5: tAmt5, sgst5: tSgst5, cgst5: tCgst5,
            amount12: tAmt12, sgst12: tSgst12, cgst12: tCgst12,
            amount18: tAmt18, sgst18: tSgst18, cgst18: tCgst18,
            amount40: tAmt40, sgst40: tSgst40, cgst40: tCgst40,
            cashDiscount: tCashDiscount,
            roundOff: tRoundOff,
            total: tTotal,
          ),
        );
        log('Offline sales tax split: ${details.length} records');
      } catch (e) {
        log('Error fetching offline sales tax split: $e');
        _salesTaxSplitData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.salesTaxSplitReport;
      List<String> queryParams = [];

      if (fromDate != null) {
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Sales Tax Split API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _salesTaxSplitData = SalesTaxSplitResponseModel.fromJson(response);
        log('Sales Tax Split data loaded: ${salesTaxSplitList.length} records');
      } else {
        _salesTaxSplitData = null;
        log('No sales tax split data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales tax split data: $e');
      _salesTaxSplitData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Purchase Tax Split data
  Future<void> getPurchaseTaxSplitData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final purchaseDao = PurchaseDao(db);
        final query = db.select(db.purchaseHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();
        final List<PurchaseTaxSplitDetail> details = [];
        num tAmt0=0,tSgst0=0,tCgst0=0;
        num tAmt1=0,tSgst1=0,tCgst1=0;
        num tAmt3=0,tSgst3=0,tCgst3=0;
        num tAmt5=0,tSgst5=0,tCgst5=0;
        num tAmt12=0,tSgst12=0,tCgst12=0;
        num tAmt18=0,tSgst18=0,tCgst18=0;
        num tAmt40=0,tSgst40=0,tCgst40=0;
        num tCashDiscount=0,tRoundOff=0,tTotal=0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];
          String? vendorName;
          String? gstin;
          final vendor = await (db.select(db.vendors)
                ..where((v) => v.id.equals(h.vendorId)))
              .getSingleOrNull();
          vendorName = vendor?.vendorCode ?? vendor?.vendorName;
          gstin = vendor?.gstNumber;

          final items = await purchaseDao.getItemsByHeader(h.purchaseId);
          num amt0=0,sgst0=0,cgst0=0;
          num amt1=0,sgst1=0,cgst1=0;
          num amt3=0,sgst3=0,cgst3=0;
          num amt5=0,sgst5=0,cgst5=0;
          num amt12=0,sgst12=0,cgst12=0;
          num amt18=0,sgst18=0,cgst18=0;
          num amt40=0,sgst40=0,cgst40=0;

          for (final item in items) {
            final taxable = item.lineTotal - item.taxAmount;
            final halfTax = item.taxAmount / 2;
            final pct = item.taxPercent.round();
            switch (pct) {
              case 0:
                amt0 += taxable; sgst0 += halfTax; cgst0 += halfTax;
                break;
              case 1:
                amt1 += taxable; sgst1 += halfTax; cgst1 += halfTax;
                break;
              case 3:
                amt3 += taxable; sgst3 += halfTax; cgst3 += halfTax;
                break;
              case 5:
                amt5 += taxable; sgst5 += halfTax; cgst5 += halfTax;
                break;
              case 12:
                amt12 += taxable; sgst12 += halfTax; cgst12 += halfTax;
                break;
              case 18:
                amt18 += taxable; sgst18 += halfTax; cgst18 += halfTax;
                break;
              default:
                amt40 += taxable; sgst40 += halfTax; cgst40 += halfTax;
            }
          }

          final billTotal = h.grandTotal;

          details.add(PurchaseTaxSplitDetail(
            no: i + 1,
            invoiceDate: h.invoiceDate.toIso8601String(),
            invoiceType: 'LocalPurch',
            invoiceNo: h.invoiceNumber,
            party: vendorName ?? 'Unknown Vendor',
            mop: h.paymentType,
            gstin: gstin,
            amount0: amt0, sgst0: sgst0, cgst0: cgst0,
            amount1: amt1, sgst1: sgst1, cgst1: cgst1,
            amount3: amt3, sgst3: sgst3, cgst3: cgst3,
            amount5: amt5, sgst5: sgst5, cgst5: cgst5,
            amount12: amt12, sgst12: sgst12, cgst12: cgst12,
            amount18: amt18, sgst18: sgst18, cgst18: cgst18,
            amount40: amt40, sgst40: sgst40, cgst40: cgst40,
            cashDiscount: 0,
            roundOff: 0,
            total: billTotal,
          ));

          tAmt0+=amt0; tSgst0+=sgst0; tCgst0+=cgst0;
          tAmt1+=amt1; tSgst1+=sgst1; tCgst1+=cgst1;
          tAmt3+=amt3; tSgst3+=sgst3; tCgst3+=cgst3;
          tAmt5+=amt5; tSgst5+=sgst5; tCgst5+=cgst5;
          tAmt12+=amt12; tSgst12+=sgst12; tCgst12+=cgst12;
          tAmt18+=amt18; tSgst18+=sgst18; tCgst18+=cgst18;
          tAmt40+=amt40; tSgst40+=sgst40; tCgst40+=cgst40;
          tTotal+=billTotal;
        }

        _purchaseTaxSplitData = PurchaseTaxSplitResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          details: details,
          total: PurchaseTaxSplitTotal(
            amount0: tAmt0, sgst0: tSgst0, cgst0: tCgst0,
            amount1: tAmt1, sgst1: tSgst1, cgst1: tCgst1,
            amount3: tAmt3, sgst3: tSgst3, cgst3: tCgst3,
            amount5: tAmt5, sgst5: tSgst5, cgst5: tCgst5,
            amount12: tAmt12, sgst12: tSgst12, cgst12: tCgst12,
            amount18: tAmt18, sgst18: tSgst18, cgst18: tCgst18,
            amount40: tAmt40, sgst40: tSgst40, cgst40: tCgst40,
            cashDiscount: tCashDiscount,
            roundOff: tRoundOff,
            total: tTotal,
          ),
        );
        log('Offline purchase tax split: ${details.length} records');
      } catch (e) {
        log('Error fetching offline purchase tax split: $e');
        _purchaseTaxSplitData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.purchaseTaxSplitReport;
      List<String> queryParams = [];

      if (fromDate != null) {
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Purchase Tax Split API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _purchaseTaxSplitData = PurchaseTaxSplitResponseModel.fromJson(
          response,
        );
        log(
          'Purchase Tax Split data loaded: ${purchaseTaxSplitList.length} records',
        );
      } else {
        _purchaseTaxSplitData = null;
        log('No purchase tax split data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching purchase tax split data: $e');
      _purchaseTaxSplitData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch data based on report type
  Future<void> fetchReportData(BuildContext context) async {
    switch (_selectedReportType) {
      case 'Sales Register':
        await getSalesRegisterData(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          customerId: _selectedCustomerId,
          branchId: _selectedBranchId,
        );
        break;
      case 'Purchase Register':
        await getPurchaseRegisterData(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          vendorId: _selectedVendorId,
          branchId: _selectedBranchId,
        );
        break;
      case 'Sales Tax Split Report':
        await getSalesTaxSplitData(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          branchId: _selectedBranchId,
        );
        break;
      case 'Purchase Tax Split Report':
        await getPurchaseTaxSplitData(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          branchId: _selectedBranchId,
        );
        break;
      case 'Sales Tax Split Summary Report':
        await getSalesTaxSplitSummaryData(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          branchId: _selectedBranchId,
          saleType: _selectedSaleType ?? 'all',
        );
        break;
      case 'GSTR1':
        await getGstr1Data(
          context: context,
          fromDate: _fromDate,
          toDate: _toDate,
          branchId: _selectedBranchId,
          saleType: _selectedSaleType ?? 'all',
          billType: _selectedBillType,
        );
        break;
      default:
        _salesRegisterData = null;
        notifyListeners();
    }
  }

  // Clear data
  void clearData() {
    _salesRegisterData = null;
    _purchaseRegisterData = null;
    _salesTaxSplitData = null;
    _purchaseTaxSplitData = null;
    _salesTaxSplitSummaryData = null;
    _gstr1Data = null;
    _expandedIndex = null;
    _selectedPartyName = null;
    _selectedCustomerId = null;
    _selectedVendorName = null;
    _selectedVendorId = null;
    _selectedBranchId = null;
    _selectedSaleType = null;
    _selectedBillType = 'B2B';
    _fromDate = null;
    _toDate = null;
    notifyListeners();
  }

  // Reset all including report type
  void resetAll() {
    _selectedReportType = null;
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
      final sheet = excel[sheetName];

      // Remove default sheet
      excel.delete('Sheet1');

      switch (_selectedReportType) {
        case 'Sales Register':
          _exportSalesRegisterToExcel(sheet);
          break;
        case 'Purchase Register':
          _exportPurchaseRegisterToExcel(sheet);
          break;
        case 'Sales Tax Split Report':
          _exportSalesTaxSplitToExcel(sheet);
          break;
        case 'Purchase Tax Split Report':
          _exportPurchaseTaxSplitToExcel(sheet);
          break;
        case 'Sales Tax Split Summary Report':
          _exportSalesTaxSplitSummaryToExcel(sheet);
          break;
        case 'GSTR1':
          _exportGstr1ToExcel(sheet);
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

  // Export Sales Register to Excel
  void _exportSalesRegisterToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [
      8.0,
      14.0,
      15.0,
      12.0,
      25.0,
      25.0,
      18.0,
      16.0,
      14.0,
      16.0,
    ];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'No',
      'Invoice Date',
      'Invoice No',
      'Ref No',
      'Party',
      'Narration',
      'GSTIN',
      'Taxable Amount',
      'Tax Amount',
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

    for (int rowIndex = 0; rowIndex < salesRegisterList.length; rowIndex++) {
      final detail = salesRegisterList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (detail.invoiceDate != null) {
        try {
          final date = DateTime.parse(detail.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = detail.invoiceDate ?? '-';
        }
      }

      final rowData = [
        detail.no?.toString() ?? '-',
        formattedDate,
        detail.invoiceNo ?? '-',
        detail.refNo ?? '-',
        detail.party ?? '-',
        detail.narration ?? '-',
        detail.gstin ?? '-',
        detail.taxableAmount?.toStringAsFixed(2) ?? '0',
        detail.taxAmount?.toStringAsFixed(2) ?? '0',
        detail.totalAmount?.toStringAsFixed(2) ?? '0',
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
    if (salesRegisterTotal != null) {
      final totalRow = salesRegisterList.length + 2;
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
          .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
          .value = TextCellValue(
        salesRegisterTotal!.totalTaxableAmount?.toStringAsFixed(2) ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: totalRow))
          .value = TextCellValue(
        salesRegisterTotal!.totalTaxAmount?.toStringAsFixed(2) ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow))
          .value = TextCellValue(
        salesRegisterTotal!.totalAmount?.toStringAsFixed(2) ?? '0',
      );
    }
  }

  // Export Purchase Register to Excel
  void _exportPurchaseRegisterToExcel(Sheet sheet) {
    // Set column widths
    final columnWidths = [
      8.0,
      14.0,
      15.0,
      12.0,
      25.0,
      25.0,
      18.0,
      16.0,
      14.0,
      16.0,
    ];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'No',
      'Invoice Date',
      'Invoice No',
      'Ref No',
      'Vendor',
      'Narration',
      'GSTIN',
      'Taxable Amount',
      'Tax Amount',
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

    for (int rowIndex = 0; rowIndex < purchaseRegisterList.length; rowIndex++) {
      final detail = purchaseRegisterList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (detail.invoiceDate != null) {
        try {
          final date = DateTime.parse(detail.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = detail.invoiceDate ?? '-';
        }
      }

      final rowData = [
        detail.no?.toString() ?? '-',
        formattedDate,
        detail.invoiceNo ?? '-',
        detail.refNo ?? '-',
        detail.party ?? '-',
        detail.narration ?? '-',
        detail.gstin ?? '-',
        detail.taxableAmount?.toStringAsFixed(2) ?? '0',
        detail.taxAmount?.toStringAsFixed(2) ?? '0',
        detail.totalAmount?.toStringAsFixed(2) ?? '0',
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
    if (purchaseRegisterTotal != null) {
      final totalRow = purchaseRegisterList.length + 2;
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
          .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
          .value = TextCellValue(
        purchaseRegisterTotal!.totalTaxableAmount?.toStringAsFixed(2) ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: totalRow))
          .value = TextCellValue(
        purchaseRegisterTotal!.totalTaxAmount?.toStringAsFixed(2) ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow))
          .value = TextCellValue(
        purchaseRegisterTotal!.totalAmount?.toStringAsFixed(2) ?? '0',
      );
    }
  }

  // Export Sales Tax Split to Excel
  void _exportSalesTaxSplitSummaryToExcel(Sheet sheet) {
    final columnWidths = [
      14.0, // Invoice Date
      16.0, // Invoice No
      14.0, // Invoice Type
      13.0, // 0 Amount
      10.0, // 0% GST
      13.0, // 5 Amount
      10.0, // 5% GST
      13.0, // 12 Amount
      10.0, // 12% GST
      13.0, // 18 Amount
      10.0, // 18% GST
      13.0, // 40 Amount
      10.0, // 40% GST
    ];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice No',
      'Invoice Type',
      '0 Amount',
      '0% GST',
      '5 Amount',
      '5% GST',
      '12 Amount',
      '12% GST',
      '18 Amount',
      '18% GST',
      '40 Amount',
      '40% GST',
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

    for (int rowIndex = 0; rowIndex < salesTaxSplitSummaryList.length; rowIndex++) {
      final detail = salesTaxSplitSummaryList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (detail.invoiceDate != null) {
        try {
          final date = DateTime.parse(detail.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = detail.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        detail.invoiceNo ?? '-',
        detail.invoiceType ?? '-',
        detail.amount0?.toStringAsFixed(2) ?? '0.00',
        detail.gst0?.toStringAsFixed(2) ?? '0.00',
        detail.amount5?.toStringAsFixed(2) ?? '0.00',
        detail.gst5?.toStringAsFixed(2) ?? '0.00',
        detail.amount12?.toStringAsFixed(2) ?? '0.00',
        detail.gst12?.toStringAsFixed(2) ?? '0.00',
        detail.amount18?.toStringAsFixed(2) ?? '0.00',
        detail.gst18?.toStringAsFixed(2) ?? '0.00',
        detail.amount40?.toStringAsFixed(2) ?? '0.00',
        detail.gst40?.toStringAsFixed(2) ?? '0.00',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row),
            )
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Total row
    if (salesTaxSplitSummaryTotal != null) {
      final totalRow = salesTaxSplitSummaryList.length + 2;
      final totalCell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow),
      );
      totalCell.value = TextCellValue('Total');
      totalCell.cellStyle = CellStyle(bold: true);

      void setTotal(int col, num? val) {
        final c = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: totalRow),
        );
        c.value = TextCellValue(val?.toStringAsFixed(2) ?? '0.00');
        c.cellStyle = CellStyle(bold: true);
      }

      setTotal(3, salesTaxSplitSummaryTotal!.amount0);
      setTotal(4, salesTaxSplitSummaryTotal!.gst0);
      setTotal(5, salesTaxSplitSummaryTotal!.amount5);
      setTotal(6, salesTaxSplitSummaryTotal!.gst5);
      setTotal(7, salesTaxSplitSummaryTotal!.amount12);
      setTotal(8, salesTaxSplitSummaryTotal!.gst12);
      setTotal(9, salesTaxSplitSummaryTotal!.amount18);
      setTotal(10, salesTaxSplitSummaryTotal!.gst18);
      setTotal(11, salesTaxSplitSummaryTotal!.amount40);
      setTotal(12, salesTaxSplitSummaryTotal!.gst40);
    }
  }

  void _exportGstr1ToExcel(Sheet sheet) {
    final isHsn = _selectedBillType == 'HSN-B2B' || _selectedBillType == 'HSN-B2C';
    final isB2B = _selectedBillType == 'B2B';

    List<String> headers;
    List<double> colWidths;

    if (isHsn) {
      headers = [
        'No', 'HSN', 'Description', 'UQC',
        'Total Quantity', 'Total Value', 'Taxable Value',
        'GST %', 'Integrated Tax', 'Central Tax',
        'State/UT Tax', 'Cess Amount', 'Total Tax',
      ];
      colWidths = [6, 14, 24, 10, 14, 14, 14, 10, 14, 14, 14, 14, 14];
    } else if (isB2B) {
      headers = [
        'No', 'GSTIN', 'Receiver Name', 'Invoice No', 'Invoice Date',
        'Invoice Type', 'Invoice Value', 'Place of Supply',
        'Reverse Charge', 'eCommerce GSTIN', 'Rate',
        'Taxable Value', 'IGST', 'CGST', 'SGST/UTGST',
        'Cess', 'Total Tax',
      ];
      colWidths = [6, 20, 20, 16, 14, 14, 14, 18, 14, 20, 10, 14, 14, 14, 14, 14, 14];
    } else {
      // B2C
      headers = [
        'No', 'Customer Name', 'Invoice No', 'Invoice Date',
        'Invoice Type', 'Invoice Value', 'Place of Supply',
        'eCommerce GSTIN', 'Rate', 'Taxable Value',
        'IGST', 'CGST', 'SGST/UTGST', 'Cess', 'Total Tax',
      ];
      colWidths = [6, 20, 16, 14, 14, 14, 18, 20, 10, 14, 14, 14, 14, 14, 14];
    }

    for (int i = 0; i < colWidths.length; i++) {
      sheet.setColumnWidth(i, colWidths[i]);
    }

    // Header row
    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = CellStyle(
        bold: true,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
    }

    for (int rowIndex = 0; rowIndex < gstr1List.length; rowIndex++) {
      final item = gstr1List[rowIndex];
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

      List<String> rowData;
      if (isHsn) {
        rowData = [
          (item.no ?? (rowIndex + 1)).toString(),
          item.hsn ?? '-',
          item.description ?? '-',
          item.uqc ?? '-',
          item.totalQuantity?.toStringAsFixed(2) ?? '0.00',
          item.totalValue?.toStringAsFixed(2) ?? '0.00',
          item.taxableValue?.toStringAsFixed(2) ?? '0.00',
          item.gstPercent?.toStringAsFixed(2) ?? '0.00',
          item.integratedTax?.toStringAsFixed(2) ?? '0.00',
          item.centralTax?.toStringAsFixed(2) ?? '0.00',
          item.stateUTTax?.toStringAsFixed(2) ?? '0.00',
          item.cessAmount?.toStringAsFixed(2) ?? '0.00',
          item.totalTaxAmt?.toStringAsFixed(2) ?? '0.00',
        ];
      } else if (isB2B) {
        rowData = [
          (item.no ?? (rowIndex + 1)).toString(),
          item.gstin ?? '-',
          item.receiverName ?? '-',
          item.invoiceNumber ?? '-',
          formattedDate,
          item.invoiceType ?? '-',
          item.invoiceValue?.toStringAsFixed(2) ?? '0.00',
          item.placeOfSupply ?? '-',
          item.reverseCharge ?? 'N',
          item.eCommerceGSTIN ?? '-',
          item.rate?.toStringAsFixed(2) ?? '0.00',
          item.taxableValue?.toStringAsFixed(2) ?? '0.00',
          item.integratedTax?.toStringAsFixed(2) ?? '0.00',
          item.centralTax?.toStringAsFixed(2) ?? '0.00',
          item.stateUTTax?.toStringAsFixed(2) ?? '0.00',
          item.cessAmount?.toStringAsFixed(2) ?? '0.00',
          item.totalTaxAmt?.toStringAsFixed(2) ?? '0.00',
        ];
      } else {
        // B2C
        rowData = [
          (item.no ?? (rowIndex + 1)).toString(),
          item.customerName ?? '-',
          item.invoiceNumber ?? '-',
          formattedDate,
          item.invoiceType ?? '-',
          item.invoiceValue?.toStringAsFixed(2) ?? '0.00',
          item.placeOfSupply ?? '-',
          item.eCommerceGSTIN ?? '-',
          item.rate?.toStringAsFixed(2) ?? '0.00',
          item.taxableValue?.toStringAsFixed(2) ?? '0.00',
          item.integratedTax?.toStringAsFixed(2) ?? '0.00',
          item.centralTax?.toStringAsFixed(2) ?? '0.00',
          item.stateUTTax?.toStringAsFixed(2) ?? '0.00',
          item.cessAmount?.toStringAsFixed(2) ?? '0.00',
          item.totalTaxAmt?.toStringAsFixed(2) ?? '0.00',
        ];
      }

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: colIndex, rowIndex: row))
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    // Total row
    final total = _gstr1Data?.total;
    if (total != null) {
      final totalRow = gstr1List.length + 2;

      void setTotalCell(int col, String val, {bool isLabel = false}) {
        final c = sheet.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: totalRow));
        c.value = TextCellValue(val);
        c.cellStyle = CellStyle(
          bold: true,
          backgroundColorHex: ExcelColor.fromHexString('#D9E1F2'),
        );
      }

      setTotalCell(0, 'Total', isLabel: true);

      if (isHsn) {
        // HSN total columns: No|HSN|Desc|UQC|TotalQty|TotalVal|TaxableVal|GST%|IGST|CGST|StateUT|Cess|TotalTax
        setTotalCell(4, total.totalQuantity?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(5, total.totalValue?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(6, total.taxableValue?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(8, total.integratedTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(9, total.centralTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(10, total.stateUTTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(11, total.cessAmount?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(12, total.totalTaxAmt?.toStringAsFixed(2) ?? '0.00');
      } else if (isB2B) {
        // B2B total cols: No|GSTIN|RecvName|InvNo|InvDate|InvType|InvVal|PoS|RevCh|eComm|Rate|TaxableVal|IGST|CGST|StateUT|Cess|TotalTax
        setTotalCell(11, total.taxableValue?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(12, total.integratedTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(13, total.centralTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(14, total.stateUTTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(15, total.cessAmount?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(16, total.totalTaxAmt?.toStringAsFixed(2) ?? '0.00');
      } else {
        // B2C total cols: No|CustName|InvNo|InvDate|InvType|InvVal|PoS|eComm|Rate|TaxableVal|IGST|CGST|StateUT|Cess|TotalTax
        setTotalCell(9, total.taxableValue?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(10, total.integratedTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(11, total.centralTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(12, total.stateUTTax?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(13, total.cessAmount?.toStringAsFixed(2) ?? '0.00');
        setTotalCell(14, total.totalTaxAmt?.toStringAsFixed(2) ?? '0.00');
      }
    }
  }

  void _exportSalesTaxSplitToExcel(Sheet sheet) {
    // Set column widths matching web UI
    final columnWidths = [
      12.0, // Invoice Date
      12.0, // Invoice Type
      15.0, // Invoice No
      20.0, // Party
      10.0, // MOP
      18.0, // GSTIN
      12.0, // 0% Amount
      10.0, // 0% SGST
      10.0, // 0% CGST
      12.0, // 1% Amount
      10.0, // 1% SGST
      10.0, // 1% CGST
      12.0, // 3% Amount
      10.0, // 3% SGST
      10.0, // 3% CGST
      12.0, // 5% Amount
      10.0, // 5% SGST
      10.0, // 5% CGST
      12.0, // 12% Amount
      10.0, // 12% SGST
      10.0, // 12% CGST
      12.0, // 18% Amount
      10.0, // 18% SGST
      10.0, // 18% CGST
      12.0, // 40% Amount
      10.0, // 40% SGST
      10.0, // 40% CGST
      12.0, // Cash Discount
      10.0, // Round Off
      14.0, // Total
    ];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice Type',
      'Invoice No',
      'Party',
      'MOP',
      'GSTIN',
      '0% Amount',
      '0% SGST',
      '0% CGST',
      '1% Amount',
      '1% SGST',
      '1% CGST',
      '3% Amount',
      '3% SGST',
      '3% CGST',
      '5% Amount',
      '5% SGST',
      '5% CGST',
      '12% Amount',
      '12% SGST',
      '12% CGST',
      '18% Amount',
      '18% SGST',
      '18% CGST',
      '40% Amount',
      '40% SGST',
      '40% CGST',
      'Cash Discount',
      'Round Off',
      'Total',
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

    for (int rowIndex = 0; rowIndex < salesTaxSplitList.length; rowIndex++) {
      final detail = salesTaxSplitList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (detail.invoiceDate != null) {
        try {
          final date = DateTime.parse(detail.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = detail.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        detail.invoiceType ?? '-',
        detail.invoiceNo ?? '-',
        detail.party ?? '-',
        detail.mop ?? '-',
        detail.gstin ?? '-',
        detail.amount0?.toStringAsFixed(2) ?? '0.00',
        detail.sgst0?.toStringAsFixed(2) ?? '0.00',
        detail.cgst0?.toStringAsFixed(2) ?? '0.00',
        detail.amount1?.toStringAsFixed(2) ?? '0.00',
        detail.sgst1?.toStringAsFixed(2) ?? '0.00',
        detail.cgst1?.toStringAsFixed(2) ?? '0.00',
        detail.amount3?.toStringAsFixed(2) ?? '0.00',
        detail.sgst3?.toStringAsFixed(2) ?? '0.00',
        detail.cgst3?.toStringAsFixed(2) ?? '0.00',
        detail.amount5?.toStringAsFixed(2) ?? '0.00',
        detail.sgst5?.toStringAsFixed(2) ?? '0.00',
        detail.cgst5?.toStringAsFixed(2) ?? '0.00',
        detail.amount12?.toStringAsFixed(2) ?? '0.00',
        detail.sgst12?.toStringAsFixed(2) ?? '0.00',
        detail.cgst12?.toStringAsFixed(2) ?? '0.00',
        detail.amount18?.toStringAsFixed(2) ?? '0.00',
        detail.sgst18?.toStringAsFixed(2) ?? '0.00',
        detail.cgst18?.toStringAsFixed(2) ?? '0.00',
        detail.amount40?.toStringAsFixed(2) ?? '0.00',
        detail.sgst40?.toStringAsFixed(2) ?? '0.00',
        detail.cgst40?.toStringAsFixed(2) ?? '0.00',
        detail.cashDiscount?.toStringAsFixed(2) ?? '0.00',
        detail.roundOff?.toStringAsFixed(2) ?? '0.00',
        detail.total?.toStringAsFixed(2) ?? '0.00',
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
    if (salesTaxSplitTotal != null) {
      final totalRow = salesTaxSplitList.length + 2;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
          .value = TextCellValue('Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
          .cellStyle = CellStyle(bold: true);

      // Tax slab totals
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount0?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst0?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst0?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount1?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst1?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 11, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst1?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount3?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 13, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst3?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 14, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst3?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 15, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount5?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 16, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst5?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 17, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst5?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 18, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount12?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 19, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst12?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 20, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst12?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 21, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount18?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 22, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst18?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 23, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst18?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 24, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.amount40?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 25, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.sgst40?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 26, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cgst40?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 27, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.cashDiscount?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 28, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.roundOff?.toStringAsFixed(2) ?? '0.00');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 29, rowIndex: totalRow)).value = TextCellValue(salesTaxSplitTotal!.total?.toStringAsFixed(2) ?? '0.00');
    }
  }

  // Export Purchase Tax Split to Excel
  void _exportPurchaseTaxSplitToExcel(Sheet sheet) {
    // Set column widths matching web UI
    final columnWidths = [
      12.0, // Invoice Date
      12.0, // Invoice Type
      15.0, // Invoice No
      20.0, // Party
      10.0, // MOP
      18.0, // GSTIN
      12.0, // 0 Amount
      10.0, // 0% SGST
      10.0, // 0% CGST
      12.0, // 1 Amount
      10.0, // 1% SGST
      10.0, // 1% CGST
      12.0, // 3 Amount
      10.0, // 3% SGST
      10.0, // 3% CGST
      12.0, // 5 Amount
      10.0, // 5% SGST
      10.0, // 5% CGST
      12.0, // 12 Amount
      10.0, // 12% SGST
      10.0, // 12% CGST
      12.0, // 18 Amount
      10.0, // 18% SGST
      10.0, // 18% CGST
      12.0, // 40 Amount
      10.0, // 40% SGST
      10.0, // 40% CGST
      12.0, // Cash Discount
      10.0, // Round Off
      14.0, // Total
    ];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice Type',
      'Invoice No',
      'Party',
      'MOP',
      'GSTIN',
      '0 Amount',
      '0% SGST',
      '0% CGST',
      '1 Amount',
      '1% SGST',
      '1% CGST',
      '3 Amount',
      '3% SGST',
      '3% CGST',
      '5 Amount',
      '5% SGST',
      '5% CGST',
      '12 Amount',
      '12% SGST',
      '12% CGST',
      '18 Amount',
      '18% SGST',
      '18% CGST',
      '40 Amount',
      '40% SGST',
      '40% CGST',
      'Cash Discount',
      'Round Off',
      'Total',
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

    for (int rowIndex = 0; rowIndex < purchaseTaxSplitList.length; rowIndex++) {
      final detail = purchaseTaxSplitList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (detail.invoiceDate != null) {
        try {
          final date = DateTime.parse(detail.invoiceDate!);
          formattedDate = DateFormat('dd-MMM-yyyy').format(date);
        } catch (_) {
          formattedDate = detail.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        detail.invoiceType ?? '-',
        detail.invoiceNo ?? '-',
        detail.party ?? '-',
        detail.mop ?? '-',
        detail.gstin ?? '-',
        (detail.amount0 ?? 0).toStringAsFixed(2),
        (detail.sgst0 ?? 0).toStringAsFixed(2),
        (detail.cgst0 ?? 0).toStringAsFixed(2),
        (detail.amount1 ?? 0).toStringAsFixed(2),
        (detail.sgst1 ?? 0).toStringAsFixed(2),
        (detail.cgst1 ?? 0).toStringAsFixed(2),
        (detail.amount3 ?? 0).toStringAsFixed(2),
        (detail.sgst3 ?? 0).toStringAsFixed(2),
        (detail.cgst3 ?? 0).toStringAsFixed(2),
        (detail.amount5 ?? 0).toStringAsFixed(2),
        (detail.sgst5 ?? 0).toStringAsFixed(2),
        (detail.cgst5 ?? 0).toStringAsFixed(2),
        (detail.amount12 ?? 0).toStringAsFixed(2),
        (detail.sgst12 ?? 0).toStringAsFixed(2),
        (detail.cgst12 ?? 0).toStringAsFixed(2),
        (detail.amount18 ?? 0).toStringAsFixed(2),
        (detail.sgst18 ?? 0).toStringAsFixed(2),
        (detail.cgst18 ?? 0).toStringAsFixed(2),
        (detail.amount40 ?? 0).toStringAsFixed(2),
        (detail.sgst40 ?? 0).toStringAsFixed(2),
        (detail.cgst40 ?? 0).toStringAsFixed(2),
        (detail.cashDiscount ?? 0).toStringAsFixed(2),
        (detail.roundOff ?? 0).toStringAsFixed(2),
        (detail.total ?? 0).toStringAsFixed(2),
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
    if (purchaseTaxSplitTotal != null) {
      final totalRow = purchaseTaxSplitList.length + 2;
      final total = purchaseTaxSplitTotal!;

      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
          .value = TextCellValue(
        'TOTAL',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
          .cellStyle = CellStyle(
        bold: true,
      );

      // Total row data starting from column 6 (0 Amount)
      final totalData = [
        (total.amount0 ?? 0).toStringAsFixed(2),
        (total.sgst0 ?? 0).toStringAsFixed(2),
        (total.cgst0 ?? 0).toStringAsFixed(2),
        (total.amount1 ?? 0).toStringAsFixed(2),
        (total.sgst1 ?? 0).toStringAsFixed(2),
        (total.cgst1 ?? 0).toStringAsFixed(2),
        (total.amount3 ?? 0).toStringAsFixed(2),
        (total.sgst3 ?? 0).toStringAsFixed(2),
        (total.cgst3 ?? 0).toStringAsFixed(2),
        (total.amount5 ?? 0).toStringAsFixed(2),
        (total.sgst5 ?? 0).toStringAsFixed(2),
        (total.cgst5 ?? 0).toStringAsFixed(2),
        (total.amount12 ?? 0).toStringAsFixed(2),
        (total.sgst12 ?? 0).toStringAsFixed(2),
        (total.cgst12 ?? 0).toStringAsFixed(2),
        (total.amount18 ?? 0).toStringAsFixed(2),
        (total.sgst18 ?? 0).toStringAsFixed(2),
        (total.cgst18 ?? 0).toStringAsFixed(2),
        (total.amount40 ?? 0).toStringAsFixed(2),
        (total.sgst40 ?? 0).toStringAsFixed(2),
        (total.cgst40 ?? 0).toStringAsFixed(2),
        (total.cashDiscount ?? 0).toStringAsFixed(2),
        (total.roundOff ?? 0).toStringAsFixed(2),
        (total.total ?? 0).toStringAsFixed(2),
      ];

      for (int i = 0; i < totalData.length; i++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: 6 + i, rowIndex: totalRow),
        );
        cell.value = TextCellValue(totalData[i]);
        cell.cellStyle = CellStyle(bold: true);
      }
    }
  }

  // Fetch GSTR1 data
  Future<void> getGstr1Data({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String saleType = 'all',
    String billType = 'B2B',
  }) async {
    // ── OFFLINE ───────────────────────────────────────────────────────────────
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final salesDao = SalesDao(db);
        final itemDao = ItemDao(db);
        final customerDao = CustomerDao(db);
        final storeDataDao = StoreDataDao(db);

        // Look up branch name once to use as placeOfSupply
        String branchName = 'N/A';
        if (branchId != null) {
          try {
            final branch = await storeDataDao.getBranch(branchId);
            branchName = branch?.branchName ?? 'N/A';
          } catch (_) {}
        }

        final isHsn = billType == 'HSN-B2B' || billType == 'HSN-B2C';
        final isB2bType = billType == 'B2B' || billType == 'HSN-B2B';

        // Build header query with date/branch/saleType filters
        final query = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> cond = const Constant(true);
            if (fromDate != null) {
              cond = cond & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final end = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              cond = cond & t.invoiceDate.isSmallerOrEqualValue(end);
            }
            if (branchId != null) {
              cond = cond & t.branchId.equals(branchId);
            }
            if (saleType != 'all') {
              cond = cond & t.saleType.equals(saleType);
            }
            return cond;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final allHeaders = await query.get();

        // Filter headers by customer GSTIN:
        // B2B/HSN-B2B → customer must have a non-empty GSTIN
        // B2C/HSN-B2C → customer has no GSTIN (walk-in or unregistered)
        final List<({SalesHeader header, Customer? customer})> filteredHeaders = [];
        for (final h in allHeaders) {
          Customer? customer;
          if (h.customerId != null) {
            try {
              customer = await customerDao.getById(h.customerId!);
            } catch (_) {}
          }
          final hasGstin = customer != null &&
              customer.gstin != null &&
              customer.gstin!.trim().isNotEmpty;
          if (isB2bType && hasGstin) {
            filteredHeaders.add((header: h, customer: customer));
          } else if (!isB2bType && !hasGstin) {
            filteredHeaders.add((header: h, customer: customer));
          }
        }

        if (isHsn) {
          // ── HSN mode: group by HSN code across all line items ─────────────
          // Map: hsnCode -> accumulated data
          final Map<String, _HsnAcc> hsnMap = {};

          for (final entry in filteredHeaders) {
            final h = entry.header;
            final items = await salesDao.getItemsByHeader(h.id);
            for (final si in items) {
              Item? masterItem;
              try {
                masterItem = await itemDao.getById(si.itemId);
              } catch (_) {}

              final hsn = masterItem?.hsnCode ?? 'N/A';
              final desc = masterItem?.itemName ?? 'N/A';
              final uqc = masterItem?.unit ?? 'NOS';
              final taxable = si.amount - si.tax;

              hsnMap.putIfAbsent(hsn, () => _HsnAcc(hsn: hsn, description: desc, uqc: uqc, gstPercent: si.taxPercent));
              hsnMap[hsn]!.totalQuantity += si.quantity;
              hsnMap[hsn]!.totalValue += si.amount;
              hsnMap[hsn]!.taxableValue += taxable;

              // Split IGST vs CGST/SGST based on igstAmount in header
              final hasIgst = (h.igstAmount ?? 0) > 0;
              if (hasIgst) {
                hsnMap[hsn]!.integratedTax += si.tax;
              } else {
                hsnMap[hsn]!.centralTax += si.tax / 2;
                hsnMap[hsn]!.stateUTTax += si.tax / 2;
              }
              hsnMap[hsn]!.totalTaxAmt += si.tax;
            }
          }

          final details = <Gstr1Detail>[];
          num tQty = 0, tVal = 0, tTaxable = 0, tIgst = 0, tCgst = 0, tSgst = 0, tCess = 0, tTax = 0;
          int idx = 1;
          for (final acc in hsnMap.values) {
            details.add(Gstr1Detail(
              no: idx++,
              hsn: acc.hsn,
              description: acc.description,
              uqc: acc.uqc,
              totalQuantity: acc.totalQuantity,
              totalValue: acc.totalValue,
              taxableValue: acc.taxableValue,
              gstPercent: acc.gstPercent,
              integratedTax: acc.integratedTax,
              centralTax: acc.centralTax,
              stateUTTax: acc.stateUTTax,
              cessAmount: 0,
              totalTaxAmt: acc.totalTaxAmt,
            ));
            tQty += acc.totalQuantity;
            tVal += acc.totalValue;
            tTaxable += acc.taxableValue;
            tIgst += acc.integratedTax;
            tCgst += acc.centralTax;
            tSgst += acc.stateUTTax;
            tTax += acc.totalTaxAmt;
          }

          _gstr1Data = Gstr1ResponseModel(
            billType: billType,
            fromDate: fromDate?.toIso8601String(),
            toDate: toDate?.toIso8601String(),
            branchId: branchId,
            details: details,
            total: Gstr1Total(
              totalQuantity: tQty,
              totalValue: tVal,
              taxableValue: tTaxable,
              integratedTax: tIgst,
              centralTax: tCgst,
              stateUTTax: tSgst,
              cessAmount: tCess,
              totalTaxAmt: tTax,
            ),
          );
        } else {
          // ── Invoice mode: one row per invoice (B2B / B2C) ─────────────────
          final details = <Gstr1Detail>[];
          num tTaxable = 0, tIgst = 0, tCgst = 0, tSgst = 0, tCess = 0, tTax = 0;

          for (int i = 0; i < filteredHeaders.length; i++) {
            final h = filteredHeaders[i].header;
            final customer = filteredHeaders[i].customer;
            final items = await salesDao.getItemsByHeader(h.id);

            // Derive rate from items
            num rate = 0;
            if (items.isNotEmpty) {
              rate = items.first.taxPercent;
            }

            final taxableValue = (h.total ?? 0) - (h.tax ?? 0);
            final igst = h.igstAmount ?? 0;
            final cgst = h.cgstAmount ?? 0;
            final sgst = h.sgstAmount ?? 0;
            final totalTax = h.tax ?? 0;

            details.add(Gstr1Detail(
              no: i + 1,
              invoiceNumber: h.invoiceNumber,
              invoiceDate: h.invoiceDate?.toIso8601String(),
              invoiceValue: h.total ?? 0,
              invoiceType: 'Regular',
              placeOfSupply: branchName,
              rate: rate,
              taxableValue: taxableValue,
              integratedTax: igst,
              centralTax: cgst,
              stateUTTax: sgst,
              cessAmount: 0,
              totalTaxAmt: totalTax,
              eCommerceGSTIN: '',
              // B2B: populate GSTIN and receiver name from customer
              gstin: billType == 'B2B' ? (customer?.gstin ?? '') : null,
              receiverName: billType == 'B2B' ? (customer?.name ?? 'N/A') : null,
              reverseCharge: billType == 'B2B' ? 'N' : null,
              // B2C: populate customer name
              customerName: billType == 'B2C' ? (customer?.name ?? 'Walk-in Customer') : null,
            ));

            tTaxable += taxableValue;
            tIgst += igst;
            tCgst += cgst;
            tSgst += sgst;
            tTax += totalTax;
          }

          _gstr1Data = Gstr1ResponseModel(
            billType: billType,
            fromDate: fromDate?.toIso8601String(),
            toDate: toDate?.toIso8601String(),
            branchId: branchId,
            details: details,
            total: Gstr1Total(
              taxableValue: tTaxable,
              integratedTax: tIgst,
              centralTax: tCgst,
              stateUTTax: tSgst,
              cessAmount: tCess,
              totalTaxAmt: tTax,
            ),
          );
        }

        log('Offline GSTR1 ($billType): ${_gstr1Data?.details?.length ?? 0} records');
      } catch (e) {
        log('Error fetching offline GSTR1: $e');
        _gstr1Data = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE ────────────────────────────────────────────────────────────────
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.gstr1Report;
      final List<String> queryParams = [];

      if (fromDate != null) {
        queryParams.add(
          'fromDate=${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}',
        );
      }
      if (toDate != null) {
        queryParams.add(
          'toDate=${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}',
        );
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      queryParams.add('saleType=$saleType');
      queryParams.add('billType=$billType');

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('GSTR1 API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _gstr1Data = Gstr1ResponseModel.fromJson(response);
        log('GSTR1 data loaded: ${gstr1List.length} records');
      } else {
        _gstr1Data = null;
        log('No GSTR1 data received');
      }
    } catch (e) {
      log('Error fetching GSTR1 data: $e');
      _gstr1Data = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  // Fetch Sales Tax Split Summary data
  Future<void> getSalesTaxSplitSummaryData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String saleType = 'all',
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final salesDao = SalesDao(db);
        final query = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            if (saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();
        final List<SalesTaxSplitSummaryDetail> details = [];
        num tAmt0 = 0, tGst0 = 0;
        num tAmt5 = 0, tGst5 = 0;
        num tAmt12 = 0, tGst12 = 0;
        num tAmt18 = 0, tGst18 = 0;
        num tAmt40 = 0, tGst40 = 0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];
          final items = await salesDao.getItemsByHeader(h.id);
          num amt0 = 0, gst0 = 0;
          num amt5 = 0, gst5 = 0;
          num amt12 = 0, gst12 = 0;
          num amt18 = 0, gst18 = 0;
          num amt40 = 0, gst40 = 0;

          for (final item in items) {
            final taxable = item.amount - item.tax;
            final pct = item.taxPercent.round();
            switch (pct) {
              case 0:
                amt0 += taxable;
                gst0 += item.tax;
                break;
              case 5:
                amt5 += taxable;
                gst5 += item.tax;
                break;
              case 12:
                amt12 += taxable;
                gst12 += item.tax;
                break;
              case 18:
                amt18 += taxable;
                gst18 += item.tax;
                break;
              default:
                amt40 += taxable;
                gst40 += item.tax;
            }
          }

          details.add(SalesTaxSplitSummaryDetail(
            no: i + 1,
            invoiceDate: h.invoiceDate?.toIso8601String(),
            invoiceNo: h.invoiceNumber,
            invoiceType: h.saleType ?? 'sale',
            amount0: amt0, gst0: gst0,
            amount5: amt5, gst5: gst5,
            amount12: amt12, gst12: gst12,
            amount18: amt18, gst18: gst18,
            amount40: amt40, gst40: gst40,
          ));

          tAmt0 += amt0; tGst0 += gst0;
          tAmt5 += amt5; tGst5 += gst5;
          tAmt12 += amt12; tGst12 += gst12;
          tAmt18 += amt18; tGst18 += gst18;
          tAmt40 += amt40; tGst40 += gst40;
        }

        _salesTaxSplitSummaryData = SalesTaxSplitSummaryResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          details: details,
          total: SalesTaxSplitSummaryTotal(
            amount0: tAmt0, gst0: tGst0,
            amount5: tAmt5, gst5: tGst5,
            amount12: tAmt12, gst12: tGst12,
            amount18: tAmt18, gst18: tGst18,
            amount40: tAmt40, gst40: tGst40,
          ),
        );
        log('Offline sales tax split summary: ${details.length} records');
      } catch (e) {
        log('Error fetching offline sales tax split summary: $e');
        _salesTaxSplitSummaryData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.salesTaxSplitSummaryReport;
      List<String> queryParams = [];

      if (fromDate != null) {
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      queryParams.add('saleType=$saleType');

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Sales Tax Split Summary API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _salesTaxSplitSummaryData =
            SalesTaxSplitSummaryResponseModel.fromJson(response);
        log('Sales Tax Split Summary loaded: ${salesTaxSplitSummaryList.length} records');
      } else {
        _salesTaxSplitSummaryData = null;
        log('No sales tax split summary data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales tax split summary: $e');
      _salesTaxSplitSummaryData = null;
      _isLoading = false;
      notifyListeners();
    }
  }
}

/// Helper accumulator for offline GSTR1 HSN grouping.
class _HsnAcc {
  final String hsn;
  final String description;
  final String uqc;
  final double gstPercent;
  double totalQuantity = 0;
  double totalValue = 0;
  double taxableValue = 0;
  double integratedTax = 0;
  double centralTax = 0;
  double stateUTTax = 0;
  double totalTaxAmt = 0;

  _HsnAcc({
    required this.hsn,
    required this.description,
    required this.uqc,
    required double gstPercent,
  }) : gstPercent = gstPercent;
}
