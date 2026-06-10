import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/sales_dao.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_area_wise_sales_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_area_wise_summary_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_item_summary_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/sales_return_detail_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_category_sales_report_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_daybook_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_by_items_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_invoise_wise_profit.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_sales_profit_analysis_repost_model.dart';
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

class SalesReportController extends ChangeNotifier {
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

  // Branch filter
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Category filter
  int? _selectedCategoryId;
  int? get selectedCategoryId => _selectedCategoryId;

  // Area filter
  String? _selectedAreaName;
  String? get selectedAreaName => _selectedAreaName;

  // Item filter
  String? _selectedItemName;
  int? _selectedItemId;
  String? get selectedItemName => _selectedItemName;
  int? get selectedItemId => _selectedItemId;

  // Sale type filter (for Day Book)
  String _selectedSaleType = 'all';
  String get selectedSaleType => _selectedSaleType;

  // Expanded row index
  int? _expandedIndex;
  int? get expandedIndex => _expandedIndex;

  // Report types list
  final List<String> reportTypes = [
    'Day Book',
    'Sales item wise profit',
    'Sales by Category',
    'Invoice Wise Profit',
    'Sales Profit Analysis',
    'Area Wise Detail Report',
    'Area Wise Summary Report',
    'Sales Item Summary',
    'Sales Return Detail',
  ];

  // Day book data
  GetDaybookResponseModel? _daybookData;
  GetDaybookResponseModel? get daybookData => _daybookData;

  // Sales by Item data
  GetSalesByItemsResponseModel? _salesByItemData;
  GetSalesByItemsResponseModel? get salesByItemData => _salesByItemData;

  // Sales by Item list
  List<SalesByItemData> get salesByItemList => _salesByItemData?.items ?? [];

  // Sales by Item total
  SalesByItemsTotal? get salesByItemTotal => _salesByItemData?.total;

  // Sales by Category data
  GetCategorySalesReportModel? _categorySalesData;
  GetCategorySalesReportModel? get categorySalesData => _categorySalesData;

  // Sales by Category list
  List<CategorySalesData> get categorySalesList =>
      _categorySalesData?.categories ?? [];

  // Sales by Category total
  CategorySalesTotal? get categorySalesTotal => _categorySalesData?.total;

  // Invoice Wise Profit data
  GetSalesInvoiceWiseProfitModel? _invoiceWiseProfitData;
  GetSalesInvoiceWiseProfitModel? get invoiceWiseProfitData =>
      _invoiceWiseProfitData;

  // Invoice Wise Profit list
  List<InvoiceWiseProfitData> get invoiceWiseProfitList =>
      _invoiceWiseProfitData?.invoices ?? [];

  // Invoice Wise Profit total
  InvoiceWiseProfitTotal? get invoiceWiseProfitTotal =>
      _invoiceWiseProfitData?.total;

  // Sales Profit Analysis data
  GetSalesProfitAnalysisReportModel? _salesProfitAnalysisData;
  GetSalesProfitAnalysisReportModel? get salesProfitAnalysisData =>
      _salesProfitAnalysisData;

  // Area Wise data
  GetAreaWiseSalesReportModel? _areaWiseData;
  GetAreaWiseSalesReportModel? get areaWiseData => _areaWiseData;

  // Area Wise list
  List<AreaWiseData> get areaWiseList => _areaWiseData?.areas ?? [];

  // Area Wise grand totals
  double get areaWiseGrandTotalQty => _areaWiseData?.grandTotalQty ?? 0;
  double get areaWiseGrandTotalAmount => _areaWiseData?.grandTotalAmount ?? 0;
  int get areaWiseAreasCount => areaWiseList.length;

  // Area Wise Summary data
  GetAreaWiseSummaryReportModel? _areaWiseSummaryData;
  GetAreaWiseSummaryReportModel? get areaWiseSummaryData => _areaWiseSummaryData;

  // Area Wise Summary list
  List<AreaWiseSummaryData> get areaWiseSummaryList => _areaWiseSummaryData?.areas ?? [];

  // Sales Item Summary data
  List<SalesItemSummaryRow> _salesItemSummaryList = [];
  SalesItemSummaryTotal? _salesItemSummaryTotal;
  List<SalesItemSummaryRow> get salesItemSummaryList => _salesItemSummaryList;
  int get salesItemSummaryCount => _salesItemSummaryList.length;
  num get salesItemSummaryTotalQty => _salesItemSummaryTotal?.totalQuantity ??
      _salesItemSummaryList.fold<num>(0, (s, r) => s + (r.quantity ?? 0));
  num get salesItemSummaryTotalAmount => _salesItemSummaryTotal?.totalAmount ??
      _salesItemSummaryList.fold<num>(0, (s, r) => s + (r.totalAmount ?? 0));

    // Sales Return Detail data
    List<SalesReturnDetailRow> _salesReturnDetailRows = [];
    SalesReturnDetailTotal? _salesReturnDetailTotal;
    List<SalesReturnDetailRow> get salesReturnDetailRows => _salesReturnDetailRows;
    int get salesReturnDetailCount => _salesReturnDetailRows.length;
    num get salesReturnDetailTotalQty => _salesReturnDetailTotal?.totalQuantity ??
      _salesReturnDetailRows.fold<num>(0, (s, r) => s + (r.quantity ?? 0));
    num get salesReturnDetailTotalAmount => _salesReturnDetailTotal?.totalAmount ??
      _salesReturnDetailRows.fold<num>(0, (s, r) => s + (r.amount ?? 0));

  // Area Wise Summary grand totals
  double get areaWiseSummaryGrandTotalQty => _areaWiseSummaryData?.grandTotalQty ?? 0;
  int get areaWiseSummaryAreasCount => areaWiseSummaryList.length;

  // Sales Profit Analysis list
  List<SalesProfitAnalysisData> get salesProfitAnalysisList =>
      _salesProfitAnalysisData?.details ?? [];

  // Sales Profit Analysis total
  SalesProfitAnalysisTotal? get salesProfitAnalysisTotal =>
      _salesProfitAnalysisData?.total;

  // Transactions list
  List<DaybookTransaction> get transactions => _daybookData?.transactions ?? [];

  // Summary
  DaybookSummary? get summary => _daybookData?.summary;

  // Filtered transactions for search
  List<DaybookTransaction> _filteredTransactions = [];
  List<DaybookTransaction> get filteredTransactions =>
      _filteredTransactions.isEmpty ? transactions : _filteredTransactions;

  // Search query
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      _fromDate != null ||
      _toDate != null ||
      _selectedCustomerId != null ||
      _selectedBranchId != null ||
      _selectedItemId != null ||
      _selectedSaleType != 'all';

  // Calculate total bill amount from summary (for Day Book)
  num get totalBillAmount => summary?.totalBillAmount ?? 0;

  // Get total transactions count (for Day Book)
  int get totalTransactionsCount =>
      summary?.totalTransactions ?? transactions.length;

  // Get total sale value (for Sales by Item)
  num get totalSaleValue => salesByItemTotal?.totalSaleValue ?? 0;

  // Get total profit (for Sales by Item)
  num get totalProfit => salesByItemTotal?.totalProfit ?? 0;

  // Get total items count (for Sales by Item)
  int get totalItemsCount => salesByItemList.length;

  // Get total sale value (for Sales by Category)
  num get totalCategorySaleValue => categorySalesTotal?.totalSaleValue ?? 0;

  // Get total profit (for Sales by Category)
  num get totalCategoryProfit => categorySalesTotal?.totalProfit ?? 0;

  // Get total categories count (for Sales by Category)
  int get totalCategoriesCount => categorySalesList.length;

  // Get total category quantity
  int get totalCategoryQuantity => categorySalesTotal?.totalQuantity ?? 0;

  // Get total bill amount (for Invoice Wise Profit)
  num get totalInvoiceBillAmount =>
      invoiceWiseProfitTotal?.totalBillAmount ?? 0;

  // Get total bill profit (for Invoice Wise Profit)
  num get totalInvoiceBillProfit =>
      invoiceWiseProfitTotal?.totalBillProfit ?? 0;

  // Get total invoices count (for Invoice Wise Profit)
  int get totalInvoicesCount => invoiceWiseProfitList.length;

  // Get total net amount (for Sales Profit Analysis)
  num get totalAnalysisNetAmount =>
      salesProfitAnalysisTotal?.totalNetAmount ?? 0;

  // Get total profit (for Sales Profit Analysis)
  num get totalAnalysisProfit => salesProfitAnalysisTotal?.totalProfit ?? 0;

  // Get total quantity (for Sales Profit Analysis)
  int get totalAnalysisQuantity => salesProfitAnalysisTotal?.totalQuantity ?? 0;

  // Get total details count (for Sales Profit Analysis)
  int get totalAnalysisDetailsCount => salesProfitAnalysisList.length;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _selectedReportType = null;
    _fromDate = null;
    _toDate = null;
    _selectedPartyName = null;
    _selectedCustomerId = null;
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedAreaName = null;
    _selectedItemName = null;
    _selectedItemId = null;
    _expandedIndex = null;
    _daybookData = null;
    _salesByItemData = null;
    _categorySalesData = null;
    _invoiceWiseProfitData = null;
    _salesProfitAnalysisData = null;
    _areaWiseData = null;
    _areaWiseSummaryData = null;
    _salesItemSummaryList = [];
    _salesItemSummaryTotal = null;
    _salesReturnDetailRows = [];
    _salesReturnDetailTotal = null;
    _filteredTransactions = [];
    _searchQuery = '';
    _selectedSaleType = 'all';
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
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedAreaName = null;
    _selectedSaleType = 'all';
    notifyListeners();
  }

  // Set selected category
  void setSelectedCategory({int? categoryId}) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  // Set selected area
  void setSelectedArea({String? areaName}) {
    _selectedAreaName = areaName;
    notifyListeners();
  }

  // Set selected party
  void setSelectedParty({String? name, int? customerId}) {
    _selectedPartyName = name;
    _selectedCustomerId = customerId;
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

  // Set sale type
  void setSelectedSaleType(String saleType) {
    _selectedSaleType = saleType;
    notifyListeners();
  }

  // Search transactions
  void searchTransactions(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      _filteredTransactions = [];
    } else { 
      _filteredTransactions = transactions.where((transaction) {
        final party = (transaction.party ?? '').toLowerCase();
        final invoiceNo = (transaction.invoiceNo ?? '').toLowerCase();
        final invoiceType = (transaction.invoiceType ?? '').toLowerCase();
        final searchLower = query.toLowerCase();
        return party.contains(searchLower) ||
            invoiceNo.contains(searchLower) ||
            invoiceType.contains(searchLower);
      }).toList();
    }
    notifyListeners();
  }

  // Clear search
  void clearSearch() {
    _searchQuery = '';
    _filteredTransactions = [];
    notifyListeners();
  }

  // Fetch Day Book data
  Future<void> getDayBookData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? customerId,
    int? branchId,
    String? saleType,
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
            if (customerId != null) {
              condition = condition & t.customerId.equals(customerId);
            }
            if (branchId != null) {
              condition = condition & t.branchId.equals(branchId);
            }
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.desc(t.invoiceDate)]);

        final headers = await query.get();

        final List<DaybookTransaction> txns = [];
        num totalGross = 0, totalDiscount = 0, totalTaxable = 0, totalTax = 0;
        num totalRoundOff = 0, totalCashDiscount = 0, totalBill = 0;
        num totalCash = 0, totalCard = 0, totalUpi = 0, totalCredit = 0;

        for (int i = 0; i < headers.length; i++) {
          final h = headers[i];

          String? customerName;
          String? gstin;
          String? contactNo;
          if (h.customerId != null) {
            final customer = await (db.select(db.customers)
                  ..where((c) => c.id.equals(h.customerId!)))
                .getSingleOrNull();
            customerName = customer?.name;
            gstin = customer?.gstin;
            contactNo = customer?.mobileNumber;
          }

          final payments = await salesDao.getPaymentDetails(h.id);
          num cashAmt = 0, cardAmt = 0, upiAmt = 0, creditAmt = 0;
          for (final p in payments) {
            switch (p.paymentMethod.toLowerCase()) {
              case 'cash':
                cashAmt += p.amount;
                break;
              case 'card':
                cardAmt += p.amount;
                break;
              case 'upi':
                upiAmt += p.amount;
                break;
              case 'credit':
                creditAmt += p.amount;
                break;
            }
          }

          final grossAmount = h.subtotal ?? 0.0;
          final discount = h.discount;
          final taxableAmount = grossAmount - discount;
          final taxAmount = h.tax ?? 0.0;
          final billAmount = h.total ?? 0.0;

          txns.add(DaybookTransaction(
            no: i + 1,
            invoiceDate: h.invoiceDate?.toIso8601String(),
            invoiceType: 'Sales',
            invoiceNo: h.invoiceNumber,
            mop: h.paymentMethod,
            party: customerName,
            gstin: gstin,
            taxType: h.taxType,
            contactNo: contactNo,
            grossAmount: grossAmount,
            discount: discount,
            taxableAmount: taxableAmount,
            exempted: 0,
            taxAmount: taxAmount,
            roundOff: h.roundOff,
            cashDiscount: h.cashDiscount,
            cashAmount: cashAmt,
            cardAmount: cardAmt,
            upiAmount: upiAmt,
            creditAmount: creditAmt,
            billAmount: billAmount,
          ));

          totalGross += grossAmount;
          totalDiscount += discount;
          totalTaxable += taxableAmount;
          totalTax += taxAmount;
          totalRoundOff += h.roundOff;
          totalCashDiscount += h.cashDiscount;
          totalBill += billAmount;
          totalCash += cashAmt;
          totalCard += cardAmt;
          totalUpi += upiAmt;
          totalCredit += creditAmt;
        }

        _daybookData = GetDaybookResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          summary: DaybookSummary(
            totalGrossAmount: totalGross,
            totalDiscount: totalDiscount,
            totalTaxableAmount: totalTaxable,
            totalExempted: 0,
            totalTaxAmount: totalTax,
            totalRoundOff: totalRoundOff,
            totalCashDiscount: totalCashDiscount,
            totalCashAmount: totalCash,
            totalCardAmount: totalCard,
            totalUpiAmount: totalUpi,
            totalCreditAmount: totalCredit,
            totalBillAmount: totalBill,
            totalSales: headers.length,
            totalReturns: 0,
            totalTransactions: headers.length,
          ),
          transactions: txns,
        );

        log('Offline day book: ${txns.length} transactions');
      } catch (e) {
        log('Error fetching offline day book: $e');
        _daybookData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      // Build query string for date filters
      String endpoint = ApiEndpoint.getDayBook;
      List<String> queryParams = [];

      if (fromDate != null) {
        // Format date as yyyy-MM-dd
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        // Format date as yyyy-MM-dd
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
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams.add('saleType=$saleType');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Day Book API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _daybookData = GetDaybookResponseModel.fromJson(response);
        log(
          'Day book data fetched successfully: ${transactions.length} transactions',
        );
      } else {
        _daybookData = null;
        log('No day book data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching day book data: $e');
      _daybookData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Sales by Item data
  Future<void> getSalesByItemData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;

        // Get filtered sales headers
        final hQuery = db.select(db.salesHeaders)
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
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          });
        final headers = await hQuery.get();
        final headerIds = headers.map((h) => h.id).toSet();

        // Get all sales items for those headers
        final allItems = await db.select(db.salesItems).get();
        final filteredItems = allItems.where((si) => headerIds.contains(si.salesHeaderId)).toList();

        // Group by itemId + variantId
        final Map<String, List<SalesItem>> grouped = {};
        for (final si in filteredItems) {
          final key = '${si.itemId}_${si.variantId ?? 0}';
          grouped.putIfAbsent(key, () => []).add(si);
        }

        // Pre-fetch all items
        final allDbItems = await db.select(db.items).get();
        final itemMap = {for (final it in allDbItems) it.id: it};

        final List<SalesByItemData> resultItems = [];
        num totalQty = 0, totalCost = 0, totalSale = 0, totalProfit = 0;

        for (final entry in grouped.entries) {
          final items = entry.value;
          final firstItem = items.first;
          final dbItem = itemMap[firstItem.itemId];

          num qty = 0, costVal = 0, saleVal = 0;
          for (final si in items) {
            qty += si.quantity;
            costVal += si.quantity * si.costRate;
            saleVal += si.amount;
          }
          final profit = saleVal - costVal;
          final margin = saleVal > 0 ? (profit / saleVal) * 100 : 0;

          resultItems.add(SalesByItemData(
            itemCode: dbItem?.itemCode,
            itemName: dbItem?.itemName ?? 'Unknown',
            variantId: firstItem.variantId,
            variantName: firstItem.variantName,
            quantity: qty,
            costValue: costVal,
            saleValue: saleVal,
            profit: profit,
            profitMargin: margin,
          ));

          totalQty += qty;
          totalCost += costVal;
          totalSale += saleVal;
          totalProfit += profit;
        }

        final totalMargin = totalSale > 0 ? (totalProfit / totalSale) * 100 : 0;

        _salesByItemData = GetSalesByItemsResponseModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          items: resultItems,
          total: SalesByItemsTotal(
            totalQuantity: totalQty,
            totalCostValue: totalCost,
            totalSaleValue: totalSale,
            totalProfit: totalProfit,
            totalProfitMargin: totalMargin,
          ),
        );

        log('Offline sales by item: ${resultItems.length} items');
      } catch (e) {
        log('Error fetching offline sales by item: $e');
        _salesByItemData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      // Build query string for filters
      String endpoint = ApiEndpoint.getSalesByItem;
      List<String> queryParams = [];

      if (fromDate != null) {
        // Format date as yyyy-MM-dd
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        // Format date as yyyy-MM-dd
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

      log('Sales by Item API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _salesByItemData = GetSalesByItemsResponseModel.fromJson(response);
        log(
          'Sales by Item data fetched successfully: ${salesByItemList.length} items',
        );
      } else {
        _salesByItemData = null;
        log('No sales by item data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales by item data: $e');
      _salesByItemData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Sales by Category data
  Future<void> getSalesByCategoryData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;

        // Get filtered sales headers
        final hQuery = db.select(db.salesHeaders)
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
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          });
        final headers = await hQuery.get();
        final headerIds = headers.map((h) => h.id).toSet();

        // Get all sales items for those headers
        final allSalesItems = await db.select(db.salesItems).get();
        final filteredItems = allSalesItems.where((si) => headerIds.contains(si.salesHeaderId)).toList();

        // Pre-fetch all items and categories
        final allDbItems = await db.select(db.items).get();
        final itemMap = {for (final it in allDbItems) it.id: it};
        final allCategories = await db.select(db.categories).get();
        final catMap = {for (final c in allCategories) c.id: c};

        // Group by categoryId
        final Map<int, List<SalesItem>> grouped = {};
        for (final si in filteredItems) {
          final dbItem = itemMap[si.itemId];
          if (dbItem == null) continue;
          final catId = dbItem.categoryId;
          if (categoryId != null && catId != categoryId) continue;
          grouped.putIfAbsent(catId, () => []).add(si);
        }

        final List<CategorySalesData> resultCategories = [];
        int totalQty = 0;
        double totalCost = 0, totalSale = 0, totalProfit = 0;

        for (final entry in grouped.entries) {
          final catId = entry.key;
          final items = entry.value;
          final cat = catMap[catId];

          int qty = 0;
          double costVal = 0, saleVal = 0;
          for (final si in items) {
            qty += si.quantity.toInt();
            costVal += si.quantity * si.costRate;
            saleVal += si.amount;
          }
          final profit = saleVal - costVal;
          final margin = saleVal > 0 ? (profit / saleVal) * 100 : 0.0;

          resultCategories.add(CategorySalesData(
            categoryId: catId,
            categoryCode: cat?.categoryCode,
            subCategory: cat?.categoryName,
            quantity: qty,
            costValue: costVal,
            saleValue: saleVal,
            profit: profit,
            profitMargin: margin,
          ));

          totalQty += qty;
          totalCost += costVal;
          totalSale += saleVal;
          totalProfit += profit;
        }

        final totalMargin = totalSale > 0 ? (totalProfit / totalSale) * 100 : 0.0;

        _categorySalesData = GetCategorySalesReportModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          categoryId: categoryId,
          categories: resultCategories,
          total: CategorySalesTotal(
            totalQuantity: totalQty,
            totalCostValue: totalCost,
            totalSaleValue: totalSale,
            totalProfit: totalProfit,
            totalProfitMargin: totalMargin,
          ),
        );

        log('Offline sales by category: ${resultCategories.length} categories');
      } catch (e) {
        log('Error fetching offline sales by category: $e');
        _categorySalesData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      // Build query string for filters
      String endpoint = ApiEndpoint.categorySalesReport;
      List<String> queryParams = [];

      if (fromDate != null) {
        // Format date as yyyy-MM-dd
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        // Format date as yyyy-MM-dd
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Sales by Category API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _categorySalesData = GetCategorySalesReportModel.fromJson(response);
        log(
          'Sales by Category data fetched successfully: ${categorySalesList.length} categories',
        );
      } else {
        _categorySalesData = null;
        log('No sales by category data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales by category data: $e');
      _categorySalesData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Invoice Wise Profit data
  Future<void> getInvoiceWiseProfitData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    int? customerId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final salesDao = SalesDao(db);

        final hQuery = db.select(db.salesHeaders)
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
            if (customerId != null) {
              condition = condition & t.customerId.equals(customerId);
            }
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.desc(t.invoiceDate)]);
        final headers = await hQuery.get();

        // Pre-fetch customers
        final allCustomers = await db.select(db.customers).get();
        final custMap = {for (final c in allCustomers) c.id: c};

        final List<InvoiceWiseProfitData> resultInvoices = [];
        double totalGross = 0, totalDiscount = 0, totalTaxable = 0, totalTax = 0;
        double totalRoundOff = 0, totalCashDiscount = 0, totalBill = 0;
        double totalCostVal = 0, totalSaleVal = 0, totalBillProfit = 0;

        for (final h in headers) {
          final customer = h.customerId != null ? custMap[h.customerId] : null;

          // Get cost value from sales items
          final items = await salesDao.getItemsByHeader(h.id);
          double costValue = 0;
          for (final si in items) {
            costValue += si.quantity * si.costRate;
          }

          final grossAmount = (h.subtotal ?? 0.0);
          final discount = h.discount;
          final taxableAmount = grossAmount - discount;
          final taxAmount = (h.tax ?? 0.0);
          final billAmount = (h.total ?? 0.0);
          final saleValue = billAmount;
          final billProfit = saleValue - costValue;

          resultInvoices.add(InvoiceWiseProfitData(
            invoiceDate: h.invoiceDate?.toIso8601String(),
            invoiceType: 'Sales',
            invoiceNo: h.invoiceNumber,
            customer: customer?.name,
            grossAmount: grossAmount,
            discount: discount,
            taxableAmount: taxableAmount,
            taxAmount: taxAmount,
            roundOff: h.roundOff,
            cashDiscount: h.cashDiscount,
            billAmount: billAmount,
            costValue: costValue,
            saleValue: saleValue,
            billProfit: billProfit,
          ));

          totalGross += grossAmount;
          totalDiscount += discount;
          totalTaxable += taxableAmount;
          totalTax += taxAmount;
          totalRoundOff += h.roundOff;
          totalCashDiscount += h.cashDiscount;
          totalBill += billAmount;
          totalCostVal += costValue;
          totalSaleVal += saleValue;
          totalBillProfit += billProfit;
        }

        _invoiceWiseProfitData = GetSalesInvoiceWiseProfitModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          customerId: customerId,
          invoices: resultInvoices,
          total: InvoiceWiseProfitTotal(
            totalGrossAmount: totalGross,
            totalDiscount: totalDiscount,
            totalTaxableAmount: totalTaxable,
            totalTaxAmount: totalTax,
            totalRoundOff: totalRoundOff,
            totalCashDiscount: totalCashDiscount,
            totalBillAmount: totalBill,
            totalCostValue: totalCostVal,
            totalSaleValue: totalSaleVal,
            totalBillProfit: totalBillProfit,
          ),
        );

        log('Offline invoice wise profit: ${resultInvoices.length} invoices');
      } catch (e) {
        log('Error fetching offline invoice wise profit: $e');
        _invoiceWiseProfitData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      // Build query string for filters
      String endpoint = ApiEndpoint.InvoiceWiseProfit;
      List<String> queryParams = [];

      if (fromDate != null) {
        // Format date as yyyy-MM-dd
        final formattedFromDate =
            '${fromDate.year}-${fromDate.month.toString().padLeft(2, '0')}-${fromDate.day.toString().padLeft(2, '0')}';
        queryParams.add('fromDate=$formattedFromDate');
      }
      if (toDate != null) {
        // Format date as yyyy-MM-dd
        final formattedToDate =
            '${toDate.year}-${toDate.month.toString().padLeft(2, '0')}-${toDate.day.toString().padLeft(2, '0')}';
        queryParams.add('toDate=$formattedToDate');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (customerId != null) {
        queryParams.add('customerId=$customerId');
      }
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams.add('saleType=$saleType');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Invoice Wise Profit API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _invoiceWiseProfitData = GetSalesInvoiceWiseProfitModel.fromJson(
          response,
        );
        log(
          'Invoice Wise Profit data fetched successfully: ${invoiceWiseProfitList.length} invoices',
        );
      } else {
        _invoiceWiseProfitData = null;
        log('No invoice wise profit data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching invoice wise profit data: $e');
      _invoiceWiseProfitData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Sales Profit Analysis data
  Future<void> getSalesProfitAnalysisData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    int? categoryId,
    int? itemId,
    String? invoiceNo,
    int? customerId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final salesDao = SalesDao(db);

        // Get filtered sales headers
        final hQuery = db.select(db.salesHeaders)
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
            if (customerId != null) {
              condition = condition & t.customerId.equals(customerId);
            }
            if (invoiceNo != null && invoiceNo.isNotEmpty) {
              condition = condition & t.invoiceNumber.equals(invoiceNo);
            }
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.desc(t.invoiceDate)]);
        final headers = await hQuery.get();

        // Pre-fetch all items
        final allDbItems = await db.select(db.items).get();
        final itemMap = {for (final it in allDbItems) it.id: it};

        final List<SalesProfitAnalysisData> resultDetails = [];
        int totalQty = 0;
        num totalTaxable = 0, totalTaxAmt = 0, totalNet = 0;
        num totalCostVal = 0, totalSaleVal = 0, totalProfit = 0;

        for (final h in headers) {
          final items = await salesDao.getItemsByHeader(h.id);

          for (final si in items) {
            final dbItem = itemMap[si.itemId];

            // Apply filters
            if (categoryId != null && dbItem?.categoryId != categoryId) continue;
            if (itemId != null && si.itemId != itemId) continue;

            final qty = si.quantity.toInt();
            final taxable = si.amount - si.tax;
            final costValue = si.quantity * si.costRate;
            final saleValue = si.amount;
            final profit = saleValue - costValue;

            resultDetails.add(SalesProfitAnalysisData(
              invoiceDate: h.invoiceDate?.toIso8601String(),
              invoiceType: 'Sales',
              invoiceNo: h.invoiceNumber,
              itemCode: dbItem?.itemCode,
              itemName: dbItem?.itemName ?? 'Unknown',
              variantId: si.variantId,
              variantName: si.variantName,
              quantity: qty,
              price: si.rate,
              taxable: taxable,
              taxAmount: si.tax,
              netAmount: saleValue,
              costValue: costValue,
              saleValue: saleValue,
              profit: profit,
            ));

            totalQty += qty;
            totalTaxable += taxable;
            totalTaxAmt += si.tax;
            totalNet += saleValue;
            totalCostVal += costValue;
            totalSaleVal += saleValue;
            totalProfit += profit;
          }
        }

        _salesProfitAnalysisData = GetSalesProfitAnalysisReportModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          branchId: branchId,
          categoryId: categoryId,
          itemId: itemId,
          details: resultDetails,
          total: SalesProfitAnalysisTotal(
            totalQuantity: totalQty,
            totalTaxable: totalTaxable,
            totalTaxAmount: totalTaxAmt,
            totalNetAmount: totalNet,
            totalCostValue: totalCostVal,
            totalSaleValue: totalSaleVal,
            totalProfit: totalProfit,
          ),
        );

        log('Offline sales profit analysis: ${resultDetails.length} details');
      } catch (e) {
        log('Error fetching offline sales profit analysis: $e');
        _salesProfitAnalysisData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      // Build query string for filters
      String endpoint = ApiEndpoint.SalesProfitAnalysisReport;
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
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }
      if (itemId != null) {
        queryParams.add('itemId=$itemId');
      }
      if (invoiceNo != null && invoiceNo.isNotEmpty) {
        queryParams.add('invoiceNo=$invoiceNo');
      }
      if (customerId != null) {
        queryParams.add('customerId=$customerId');
      }
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams.add('saleType=$saleType');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Sales Profit Analysis API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _salesProfitAnalysisData = GetSalesProfitAnalysisReportModel.fromJson(
          response,
        );
        log(
          'Sales Profit Analysis data fetched successfully: ${salesProfitAnalysisList.length} details',
        );
      } else {
        _salesProfitAnalysisData = null;
        log('No sales profit analysis data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching sales profit analysis data: $e');
      _salesProfitAnalysisData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch Area Wise data
  Future<void> getAreaWiseData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    String? area,
    int? categoryId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;

        // 1. Get all sales headers in the date range
        final headerQuery = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);
            if (fromDate != null) {
              condition = condition & t.invoiceDate.isBiggerOrEqualValue(fromDate);
            }
            if (toDate != null) {
              final endOfDay = DateTime(toDate.year, toDate.month, toDate.day, 23, 59, 59);
              condition = condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            return condition;
          });
        final headers = await headerQuery.get();

        // 2. Build a map: areaName → customerId → List<SalesItem rows>
        // We need: customer.areaId → area.areaName, then group items
        final Map<String, Map<int, List<Map<String, dynamic>>>> areaMap = {};

        for (final h in headers) {
          if (h.customerId == null) continue;

          // Get customer
          final customer = await (db.select(db.customers)
                ..where((c) => c.id.equals(h.customerId!)))
              .getSingleOrNull();
          if (customer == null || customer.areaId == null) continue;

          // Get area name
          final areaRow = await (db.select(db.areas)
                ..where((a) => a.id.equals(customer.areaId!)))
              .getSingleOrNull();
          if (areaRow == null) continue;

          final areaName = areaRow.areaName;

          // Filter by area if specified
          if (area != null && area.isNotEmpty && areaName.toLowerCase() != area.toLowerCase()) continue;

          // Get sales items for this header
          final salesItems = await (db.select(db.salesItems)
                ..where((si) => si.salesHeaderId.equals(h.id)))
              .get();

          for (final si in salesItems) {
            // Get item details
            final item = await (db.select(db.items)
                  ..where((i) => i.id.equals(si.itemId)))
                .getSingleOrNull();
            if (item == null) continue;

            areaMap.putIfAbsent(areaName, () => {});
            areaMap[areaName]!.putIfAbsent(customer.id, () => []);
            areaMap[areaName]![customer.id]!.add({
              'itemId': si.itemId,
              'itemName': item.itemName,
              'hsnCode': item.hsnCode,
              'variantId': si.variantId,
              'variantName': si.variantName,
              'qty': si.quantity,
              'amount': si.amount,
              'customerName': customer.name,
              'mobileNumber': customer.mobileNumber,
            });
          }
        }

        // 3. Build the model
        double grandTotalQty = 0;
        double grandTotalAmount = 0;
        final List<AreaWiseData> areas = [];

        for (final entry in areaMap.entries) {
          final areaName = entry.key;
          final customerMap = entry.value;
          double areaTotalQty = 0;
          double areaTotalAmount = 0;
          final List<AreaWiseCustomer> customers = [];

          for (final custEntry in customerMap.entries) {
            final custId = custEntry.key;
            final itemRows = custEntry.value;

            // Aggregate items by (itemId, variantId)
            final Map<String, Map<String, dynamic>> itemAgg = {};
            for (final row in itemRows) {
              final key = '${row['itemId']}_${row['variantId'] ?? 0}';
              if (itemAgg.containsKey(key)) {
                itemAgg[key]!['qty'] = (itemAgg[key]!['qty'] as double) + (row['qty'] as double);
                itemAgg[key]!['amount'] = (itemAgg[key]!['amount'] as double) + (row['amount'] as double);
              } else {
                itemAgg[key] = Map<String, dynamic>.from(row);
              }
            }

            double custTotalQty = 0;
            double custTotalAmount = 0;
            final List<AreaWiseItem> areaItems = [];

            for (final agg in itemAgg.values) {
              final qty = (agg['qty'] as double);
              final amount = (agg['amount'] as double);
              custTotalQty += qty;
              custTotalAmount += amount;
              areaItems.add(AreaWiseItem(
                itemId: agg['itemId'] as int?,
                itemName: agg['itemName'] as String?,
                hsnCode: agg['hsnCode'] as String?,
                variantId: agg['variantId'] as int?,
                variantName: agg['variantName'] as String?,
                qty: qty,
                amount: amount,
              ));
            }

            areaTotalQty += custTotalQty;
            areaTotalAmount += custTotalAmount;

            customers.add(AreaWiseCustomer(
              customerId: custId,
              customerName: itemRows.first['customerName'] as String?,
              mobileNumber: itemRows.first['mobileNumber'] as String?,
              items: areaItems,
              totalQty: custTotalQty,
              totalAmount: custTotalAmount,
            ));
          }

          grandTotalQty += areaTotalQty;
          grandTotalAmount += areaTotalAmount;

          areas.add(AreaWiseData(
            areaName: areaName,
            customers: customers,
            totalQty: areaTotalQty,
            totalAmount: areaTotalAmount,
          ));
        }

        _areaWiseData = GetAreaWiseSalesReportModel(
          areas: areas,
          grandTotalQty: grandTotalQty,
          grandTotalAmount: grandTotalAmount,
        );

        log('Offline area wise: ${areas.length} areas');
      } catch (e) {
        log('Error fetching offline area wise data: $e');
        _areaWiseData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.areaWiseSalesReport;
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
      if (area != null && area.isNotEmpty) {
        queryParams.add('area=${Uri.encodeComponent(area)}');
      }
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams.add('saleType=$saleType');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Area Wise API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _areaWiseData = GetAreaWiseSalesReportModel.fromJson(response);
        log('Area Wise data fetched successfully: ${areaWiseList.length} areas');
      } else {
        _areaWiseData = null;
        log('No area wise data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching area wise data: $e');
      _areaWiseData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch data based on report type
  Future<void> fetchReportData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? customerId,
    int? branchId,
    int? categoryId,
    int? itemId,
    String? area,
    String? saleType,
  }) async {
    switch (_selectedReportType) {
      case 'Day Book':
        await getDayBookData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          customerId: customerId,
          branchId: branchId,
          saleType: saleType,
        );
        break;
      case 'Sales item wise profit':
        await getSalesByItemData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          saleType: saleType,
        );
        break;
      case 'Sales by Category':
        await getSalesByCategoryData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          categoryId: categoryId,
          saleType: saleType,
        );
        break;
      case 'Invoice Wise Profit':
        await getInvoiceWiseProfitData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          customerId: customerId,
          saleType: saleType,
        );
        break;
      case 'Sales Profit Analysis':
        await getSalesProfitAnalysisData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          categoryId: categoryId,
          itemId: itemId,
          customerId: customerId,
          saleType: saleType,
        );
        break;
      case 'Area Wise Detail Report':
        await getAreaWiseData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          area: area,
          categoryId: categoryId,
          saleType: saleType,
        );
        break;
      case 'Area Wise Summary Report':
        await getAreaWiseSummaryData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          area: area,
          branchId: branchId,
          categoryId: categoryId,
          saleType: saleType,
        );
        break;
      case 'Sales Item Summary':
        await getSalesItemSummaryData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          saleType: saleType,
        );
        break;
      case 'Sales Return Detail':
        await getSalesReturnDetailData(
          context: context,
          fromDate: fromDate,
          toDate: toDate,
          branchId: branchId,
          saleType: saleType,
        );
        break;
      default:
        _daybookData = null;
        notifyListeners();
    }
  }

  Future<void> getSalesReturnDetailData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String? saleType,
  }) async {
    _isLoading = true;
    notifyListeners();

    if (OfflineManager.isOffline) {
      try {
        _salesReturnDetailTotal = null;
        final db = AppDatabase.instance;

        final headerQuery = db.select(db.salesReturnHeaders)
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

        // Match online behavior for saleType by checking linked sales invoice type.
        final allSalesHeaders = await db.select(db.salesHeaders).get();
        final salesHeaderMap = {for (final sh in allSalesHeaders) sh.id: sh};

        final filteredHeaders = headers.where((h) {
          if (saleType == null || saleType.isEmpty || saleType == 'all') {
            return true;
          }
          final invoiceId = h.invoiceId;
          if (invoiceId == null) {
            return false;
          }
          final linkedSale = salesHeaderMap[invoiceId];
          return linkedSale?.saleType == saleType;
        }).toList();

        final headerById = {for (final h in filteredHeaders) h.id: h};
        final headerIds = headerById.keys.toSet();

        final items = await db.select(db.salesReturnItems).get();
        final filteredItems = items
            .where((i) => headerIds.contains(i.salesReturnHeaderId))
            .toList();

        final dbItems = await db.select(db.items).get();
        final itemMap = {for (final i in dbItems) i.id: i};

        final customers = await db.select(db.customers).get();
        final customerMap = {for (final c in customers) c.id: c};

        final rows = <SalesReturnDetailRow>[];
        for (final ri in filteredItems) {
          final header = headerById[ri.salesReturnHeaderId];
          if (header == null) continue;
          final item = itemMap[ri.itemId];
          final customer = header.customerId != null ? customerMap[header.customerId!] : null;
          final refundName = header.refundMethod.name;
          final mop = refundName.isEmpty
              ? ''
              : refundName[0].toUpperCase() + refundName.substring(1);

          rows.add(SalesReturnDetailRow(
            invoiceDate: header.returnDate.toIso8601String(),
            invoiceType: 'Sales Return',
            invoiceNo: header.returnNumber,
            mop: mop,
            customer: header.customerName ?? customer?.name ?? '',
            taxType: header.taxType ?? 'GST',
            contactNo: customer?.mobileNumber ?? '',
            address: customer?.location ?? '',
            grossAmount: header.totalAmount,
            discount: header.discount,
            taxableAmount: header.taxableAmount,
            cgstAmount: header.cgstAmount,
            sgstAmount: header.sgstAmount,
            roundOff: header.roundOff,
            billAmount: header.totalAmount,
            productCode: item?.itemCode ?? '',
            productName: item?.itemName ?? 'Unknown',
            variantName: null,
            barcode: item?.barcode ?? '',
            quantity: ri.quantity,
            unit: item?.unit ?? '',
            price: ri.rate,
            cost: ri.costRate,
            gstPercent: item?.tax ?? 0,
            amount: ri.amount,
            itemDiscount: 0,
            taxable: ri.amount,
            tax: ri.tax,
            netAmount: ri.amount,
          ));
        }

        num grossAmount = 0;
        num discountAmount = 0;
        num taxableAmount = 0;
        num cgstAmount = 0;
        num sgstAmount = 0;
        num roundOff = 0;
        num billAmount = 0;
        for (final h in filteredHeaders) {
          grossAmount += h.totalAmount;
          discountAmount += h.discount;
          taxableAmount += h.taxableAmount;
          cgstAmount += h.cgstAmount;
          sgstAmount += h.sgstAmount;
          roundOff += h.roundOff;
          billAmount += h.totalAmount;
        }

        num totalQty = 0;
        num totalAmount = 0;
        num totalTaxable = 0;
        num totalTax = 0;
        for (final r in rows) {
          totalQty += r.quantity ?? 0;
          totalAmount += r.amount ?? 0;
          totalTaxable += r.taxable ?? 0;
          totalTax += r.tax ?? 0;
        }

        _salesReturnDetailRows = rows;
        _salesReturnDetailTotal = SalesReturnDetailTotal(
          grossAmount: grossAmount,
          discount: discountAmount,
          taxableAmount: taxableAmount,
          cgstAmount: cgstAmount,
          sgstAmount: sgstAmount,
          roundOff: roundOff,
          billAmount: billAmount,
          totalQuantity: totalQty,
          totalAmount: totalAmount,
          totalTaxable: totalTaxable,
          totalTax: totalTax,
        );
        log('Offline Sales Return Detail: ${rows.length} rows');
      } catch (e) {
        log('Error fetching offline Sales Return Detail: $e');
        _salesReturnDetailRows = [];
        _salesReturnDetailTotal = null;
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
      if (saleType != null && saleType.isNotEmpty) {
        queryParams.add('saleType=$saleType');
      }

      final endpoint = queryParams.isEmpty
          ? ApiEndpoint.salesReturnDetail
          : '${ApiEndpoint.salesReturnDetail}?${queryParams.join('&')}';

      log('Sales Return Detail endpoint: $endpoint');
      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response is Map<String, dynamic>) {
        final parsed = SalesReturnDetailResponse.fromJson(response);
        _salesReturnDetailRows = parsed.rows;
        _salesReturnDetailTotal = parsed.total;
      } else {
        _salesReturnDetailRows = [];
        _salesReturnDetailTotal = null;
      }
      log('Sales Return Detail: ${_salesReturnDetailRows.length} rows');
    } catch (e) {
      log('Error fetching Sales Return Detail: $e');
      _salesReturnDetailRows = [];
      _salesReturnDetailTotal = null;
    }
    _isLoading = false;
    notifyListeners();
  }

  // Fetch Sales Item Summary data
  Future<void> getSalesItemSummaryData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String? saleType,
  }) async {
    _isLoading = true;
    notifyListeners();

    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;

        final hQuery = db.select(db.salesHeaders)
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
            if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
              condition = condition & t.saleType.equals(saleType);
            }
            return condition;
          });
        final headers = await hQuery.get();
        final headerIds = headers.map((h) => h.id).toSet();

        final allSalesItems = await db.select(db.salesItems).get();
        final filtered = allSalesItems.where((si) => headerIds.contains(si.salesHeaderId)).toList();

        // Group by itemId + variantId
        final Map<String, List<SalesItem>> grouped = {};
        for (final si in filtered) {
          final key = '${si.itemId}_${si.variantId ?? 0}';
          grouped.putIfAbsent(key, () => []).add(si);
        }

        final allDbItems = await db.select(db.items).get();
        final itemMap = {for (final it in allDbItems) it.id: it};

        final allCategories = await db.select(db.categories).get();
        final categoryMap = {for (final c in allCategories) c.id: c.categoryName};

        final allManufacturers = await db.select(db.manufacturers).get();
        final manufacturerMap = {for (final m in allManufacturers) m.id: m.name};

        final result = <SalesItemSummaryRow>[];
        for (final entry in grouped.entries) {
          final items = entry.value;
          final firstItem = items.first;
          final dbItem = itemMap[firstItem.itemId];
          final categoryName = dbItem != null ? categoryMap[dbItem.categoryId] : null;
          final manufacturerName = dbItem?.manufacturerId != null
              ? manufacturerMap[dbItem!.manufacturerId!]
              : null;

          num qty = 0;
          num totalAmt = 0;
          for (final si in items) {
            qty += si.quantity;
            totalAmt += si.amount;
          }
          final avgPrice = qty > 0 ? totalAmt / qty : 0;

          result.add(SalesItemSummaryRow(
            itemCode: dbItem?.itemCode,
            itemName: dbItem?.itemName ?? 'Unknown',
            variantName: firstItem.variantName,
            category: categoryName,
            manufacturer: manufacturerName,
            price: avgPrice,
            quantity: qty,
            totalAmount: totalAmt,
          ));
        }

        _salesItemSummaryList = result;
        log('Offline Sales Item Summary: ${result.length} rows');
      } catch (e) {
        log('Error fetching offline Sales Item Summary: $e');
        _salesItemSummaryList = [];
        _salesItemSummaryTotal = null;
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
      if (saleType != null && saleType.isNotEmpty) {
        queryParams.add('saleType=$saleType');
      }
      final endpoint = queryParams.isEmpty
          ? ApiEndpoint.salesItemSummary
          : '${ApiEndpoint.salesItemSummary}?${queryParams.join('&')}';

      log('Sales Item Summary endpoint: $endpoint');
      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response is Map<String, dynamic>) {
        final parsed = SalesItemSummaryResponse.fromJson(response);
        _salesItemSummaryList = parsed.items;
        _salesItemSummaryTotal = parsed.total;
      } else if (response is List) {
        _salesItemSummaryList = response
            .map((e) => SalesItemSummaryRow.fromJson(e as Map<String, dynamic>))
            .toList();
        _salesItemSummaryTotal = null;
      } else {
        _salesItemSummaryList = [];
        _salesItemSummaryTotal = null;
      }
      log('Sales Item Summary: ${_salesItemSummaryList.length} rows');
    } catch (e) {
      log('Error fetching Sales Item Summary: $e');
      _salesItemSummaryList = [];
    }
    _isLoading = false;
    notifyListeners();
  }

  // Clear data
  void clearData() {
    _daybookData = null;
    _salesByItemData = null;
    _categorySalesData = null;
    _invoiceWiseProfitData = null;
    _salesProfitAnalysisData = null;
    _areaWiseData = null;
    _areaWiseSummaryData = null;
    _salesItemSummaryList = [];
    _salesItemSummaryTotal = null;
    _salesReturnDetailRows = [];
    _salesReturnDetailTotal = null;
    _filteredTransactions = [];
    _expandedIndex = null;
    _searchQuery = '';
    _selectedPartyName = null;
    _selectedCustomerId = null;
    _selectedBranchId = null;
    _selectedCategoryId = null;
    _selectedAreaName = null;
    _selectedItemName = null;
    _selectedItemId = null;
    _fromDate = null;
    _toDate = null;
    _selectedSaleType = 'all';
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
      NotifySnackBar.show('Please select a report type first', SnackBarType.Fail);
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheetName = _selectedReportType!.replaceAll(' ', '_');
      final sheet = excel[sheetName];

      // Remove default sheet
      excel.delete('Sheet1');

      switch (_selectedReportType) {
        case 'Day Book':
          _exportDayBookToExcel(sheet);
          break;
        case 'Sales item wise profit':
          _exportSalesByItemToExcel(sheet);
          break;
        case 'Sales by Category':
          _exportSalesByCategoryToExcel(sheet);
          break;
        case 'Invoice Wise Profit':
          _exportInvoiceWiseProfitToExcel(sheet);
          break;
        case 'Sales Profit Analysis':
          _exportSalesProfitAnalysisToExcel(sheet);
          break;
        case 'Area Wise Detail Report':
          _exportAreaWiseToExcel(sheet);
          break;
        case 'Area Wise Summary Report':
          _exportAreaWiseSummaryToExcel(sheet);
          break;
        case 'Sales Item Summary':
          _exportSalesItemSummaryToExcel(sheet);
          break;
        case 'Sales Return Detail':
          _exportSalesReturnDetailToExcel(sheet);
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

  // Export Day Book to Excel
  void _exportDayBookToExcel(Sheet sheet) {
    // Set column widths for better structure
    final columnWidths = [12.0, 15.0, 12.0, 25.0, 18.0, 14.0, 15.0, 12.0, 12.0, 12.0, 14.0, 14.0, 14.0, 14.0, 14.0];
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
      'Round Off',
      'Cash Amount',
      'Card Amount',
      'Credit Amount',
      'UPI Amount',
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
    for (int rowIndex = 0; rowIndex < transactions.length; rowIndex++) {
      final transaction = transactions[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (transaction.invoiceDate != null) {
        try {
          final date = DateTime.parse(transaction.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = transaction.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        transaction.invoiceNo ?? '-',
        transaction.invoiceType ?? '-',
        transaction.party ?? '-',
        transaction.gstin ?? '-',
        transaction.contactNo ?? '-',
        transaction.taxableAmount?.toString() ?? '0',
        transaction.discount?.toString() ?? '0',
        transaction.taxAmount?.toString() ?? '0',
        transaction.roundOff?.toString() ?? '0',
        transaction.cashAmount?.toString() ?? '0',
        transaction.cardAmount?.toString() ?? '0',
        transaction.creditAmount?.toString() ?? '0',
        transaction.upiAmount?.toString() ?? '0',
        transaction.billAmount?.toString() ?? '0',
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

    // Add summary row
    if (summary != null) {
      final summaryRow = transactions.length + 2;
      sheet
          .cell(
            CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow),
          )
          .value = TextCellValue(
        'Total',
      );
      sheet
          .cell(
            CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow),
          )
          .cellStyle = CellStyle(
        bold: true,
      );

      sheet
          .cell(
            CellIndex.indexByColumnRow(columnIndex: 14, rowIndex: summaryRow),
          )
          .value = TextCellValue(
        summary!.totalBillAmount?.toString() ?? '0',
      );
      sheet
          .cell(
            CellIndex.indexByColumnRow(columnIndex: 14, rowIndex: summaryRow),
          )
          .cellStyle = CellStyle(
        bold: true,
      );
    }
  }

  // Export Sales by Item to Excel
  void _exportSalesByItemToExcel(Sheet sheet) {
    // Set column widths for better structure
    final columnWidths = [15.0, 30.0, 12.0, 15.0, 15.0, 15.0, 15.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Item Code',
      'Item Name',
      'Quantity',
      'Cost Value',
      'Sale Value',
      'Profit',
      'Profit Margin %',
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

    for (int rowIndex = 0; rowIndex < salesByItemList.length; rowIndex++) {
      final item = salesByItemList[rowIndex];
      final row = rowIndex + 1;

      final rowData = [
        item.itemCode ?? '-',
        item.itemName ?? '-',
        item.quantity?.toString() ?? '0',
        item.costValue?.toString() ?? '0',
        item.saleValue?.toString() ?? '0',
        item.profit?.toString() ?? '0',
        '${item.profitMargin?.toStringAsFixed(2) ?? '0'}%',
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
    if (salesByItemTotal != null) {
      final totalRow = salesByItemList.length + 2;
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
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: totalRow))
          .value = TextCellValue(
        salesByItemTotal!.totalQuantity?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: totalRow))
          .value = TextCellValue(
        salesByItemTotal!.totalCostValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: totalRow))
          .value = TextCellValue(
        salesByItemTotal!.totalSaleValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
          .value = TextCellValue(
        salesByItemTotal!.totalProfit?.toString() ?? '0',
      );
    }
  }

  // Export Sales by Category to Excel
  void _exportSalesByCategoryToExcel(Sheet sheet) {
    // Set column widths for better structure
    final columnWidths = [15.0, 25.0, 12.0, 15.0, 15.0, 15.0, 15.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Category Code',
      'Category Name',
      'Quantity',
      'Cost Value',
      'Sale Value',
      'Profit',
      'Profit Margin %',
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

    for (int rowIndex = 0; rowIndex < categorySalesList.length; rowIndex++) {
      final category = categorySalesList[rowIndex];
      final row = rowIndex + 1;

      final rowData = [
        category.categoryCode ?? '-',
        category.subCategory ?? '-',
        category.quantity?.toString() ?? '0',
        category.costValue?.toString() ?? '0',
        category.saleValue?.toString() ?? '0',
        category.profit?.toString() ?? '0',
        '${category.profitMargin?.toStringAsFixed(2) ?? '0'}%',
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
    if (categorySalesTotal != null) {
      final totalRow = categorySalesList.length + 2;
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
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: totalRow))
          .value = TextCellValue(
        categorySalesTotal!.totalQuantity?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: totalRow))
          .value = TextCellValue(
        categorySalesTotal!.totalCostValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: totalRow))
          .value = TextCellValue(
        categorySalesTotal!.totalSaleValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
          .value = TextCellValue(
        categorySalesTotal!.totalProfit?.toString() ?? '0',
      );
    }
  }

  // Export Invoice Wise Profit to Excel
  void _exportInvoiceWiseProfitToExcel(Sheet sheet) {
    // Set column widths for better structure
    final columnWidths = [14.0, 15.0, 14.0, 25.0, 16.0, 12.0, 14.0, 14.0, 14.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice No',
      'Invoice Type',
      'Customer',
      'Taxable Amount',
      'Discount',
      'Tax Amount',
      'Bill Amount',
      'Cost Value',
      'Bill Profit',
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
      rowIndex < invoiceWiseProfitList.length;
      rowIndex++
    ) {
      final invoice = invoiceWiseProfitList[rowIndex];
      final row = rowIndex + 1;

      String formattedDate = '-';
      if (invoice.invoiceDate != null) {
        try {
          final date = DateTime.parse(invoice.invoiceDate!);
          formattedDate = DateFormat('dd/MM/yyyy').format(date);
        } catch (_) {
          formattedDate = invoice.invoiceDate ?? '-';
        }
      }

      final rowData = [
        formattedDate,
        invoice.invoiceNo ?? '-',
        invoice.invoiceType ?? '-',
        invoice.customer ?? '-',
        invoice.taxableAmount?.toString() ?? '0',
        invoice.discount?.toString() ?? '0',
        invoice.taxAmount?.toString() ?? '0',
        invoice.billAmount?.toString() ?? '0',
        invoice.costValue?.toString() ?? '0',
        invoice.billProfit?.toString() ?? '0',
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
    if (invoiceWiseProfitTotal != null) {
      final totalRow = invoiceWiseProfitList.length + 2;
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
        invoiceWiseProfitTotal!.totalBillAmount?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow))
          .value = TextCellValue(
        invoiceWiseProfitTotal!.totalBillProfit?.toString() ?? '0',
      );
    }
  }

  // Export Sales Profit Analysis to Excel
  void _exportSalesProfitAnalysisToExcel(Sheet sheet) {
    // Set column widths for better structure
    final columnWidths = [14.0, 14.0, 15.0, 15.0, 28.0, 10.0, 12.0, 14.0, 14.0, 14.0, 14.0, 14.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice Type',
      'Invoice No',
      'Item Code',
      'Item Name',
      'Quantity',
      'Price',
      'Taxable',
      'Tax Amount',
      'Net Amount',
      'Cost Value',
      'Sale Value',
      'Profit',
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
      rowIndex < salesProfitAnalysisList.length;
      rowIndex++
    ) {
      final detail = salesProfitAnalysisList[rowIndex];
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

      final itemDisplayName = (detail.variantName != null && detail.variantName!.isNotEmpty)
          ? '${detail.itemName ?? '-'} (${detail.variantName})'
          : detail.itemName ?? '-';

      final rowData = [
        formattedDate,
        detail.invoiceType ?? '-',
        detail.invoiceNo ?? '-',
        detail.itemCode ?? '-',
        itemDisplayName,
        detail.quantity?.toString() ?? '0',
        detail.price?.toString() ?? '0',
        detail.taxable?.toString() ?? '0',
        detail.taxAmount?.toString() ?? '0',
        detail.netAmount?.toString() ?? '0',
        detail.costValue?.toString() ?? '0',
        detail.saleValue?.toString() ?? '0',
        detail.profit?.toString() ?? '0',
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
    if (salesProfitAnalysisTotal != null) {
      final totalRow = salesProfitAnalysisList.length + 2;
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
        salesProfitAnalysisTotal!.totalQuantity?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: totalRow))
          .value = TextCellValue(
        salesProfitAnalysisTotal!.totalNetAmount?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: totalRow))
          .value = TextCellValue(
        salesProfitAnalysisTotal!.totalCostValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 11, rowIndex: totalRow))
          .value = TextCellValue(
        salesProfitAnalysisTotal!.totalSaleValue?.toString() ?? '0',
      );
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: totalRow))
          .value = TextCellValue(
        salesProfitAnalysisTotal!.totalProfit?.toString() ?? '0',
      );
    }
  }

  // Export Area Wise to Excel
  void _exportAreaWiseToExcel(Sheet sheet) {
    final columnWidths = [18.0, 25.0, 15.0, 25.0, 12.0, 14.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Area',
      'Customer',
      'Mobile',
      'Item',
      'HSN',
      'Qty',
      'Amount',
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

    int rowIndex = 1;
    for (final area in areaWiseList) {
      for (final customer in area.customers ?? []) {
        for (final item in customer.items ?? []) {
          final itemDisplayName = (item.variantName != null && item.variantName!.isNotEmpty)
              ? '${item.itemName ?? '-'} (${item.variantName})'
              : item.itemName ?? '-';

          final rowData = [
            area.areaName ?? '-',
            customer.customerName ?? '-',
            customer.mobileNumber ?? '-',
            itemDisplayName,
            item.hsnCode ?? '-',
            item.qty?.toString() ?? '0',
            item.amount?.toString() ?? '0',
          ];

          for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
            sheet
                .cell(CellIndex.indexByColumnRow(
                    columnIndex: colIndex, rowIndex: rowIndex))
                .value = TextCellValue(rowData[colIndex]);
          }
          rowIndex++;
        }
      }
    }

    // Grand total row
    if (_areaWiseData != null) {
      rowIndex++;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
          .value = TextCellValue('Grand Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
          .cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: rowIndex))
          .value = TextCellValue(
              _areaWiseData!.grandTotalQty?.toString() ?? '0');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: rowIndex))
          .value = TextCellValue(
              _areaWiseData!.grandTotalAmount?.toString() ?? '0');
    }
  }

  // Export Sales Item Summary to Excel
  void _exportSalesItemSummaryToExcel(Sheet sheet) {
    final columnWidths = [15.0, 28.0, 20.0, 18.0, 18.0, 12.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Item Code',
      'Item Name',
      'Variant',
      'Category',
      'Manufacturer',
      'Price',
      'Qty',
      'Amount',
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

    for (int rowIndex = 0; rowIndex < salesItemSummaryList.length; rowIndex++) {
      final row = salesItemSummaryList[rowIndex];
      final excelRow = rowIndex + 1;

      final rowData = [
        row.itemCode ?? '-',
        row.itemName ?? '-',
        row.variantName ?? '-',
        row.category ?? '-',
        row.manufacturer ?? '-',
        row.price?.toString() ?? '0',
        row.quantity?.toString() ?? '0',
        row.totalAmount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: colIndex,
                rowIndex: excelRow,
              ),
            )
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    final totalRow = salesItemSummaryList.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue('Total');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(bold: true);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: totalRow))
        .value = TextCellValue(salesItemSummaryTotalQty.toString());
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
        .value = TextCellValue(salesItemSummaryTotalAmount.toString());
  }

  void _exportSalesReturnDetailToExcel(Sheet sheet) {
    final columnWidths = [14.0, 14.0, 18.0, 24.0, 12.0, 10.0, 12.0, 12.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Invoice Date',
      'Invoice No',
      'MOP',
      'Customer',
      'Product',
      'Qty',
      'Price',
      'Amount',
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

    for (int rowIndex = 0; rowIndex < salesReturnDetailRows.length; rowIndex++) {
      final row = salesReturnDetailRows[rowIndex];
      final excelRow = rowIndex + 1;

      String formattedDate = row.invoiceDate ?? '-';
      if (row.invoiceDate != null && row.invoiceDate!.isNotEmpty) {
        try {
          formattedDate = DateFormat('dd/MM/yyyy').format(DateTime.parse(row.invoiceDate!));
        } catch (_) {
          formattedDate = row.invoiceDate!;
        }
      }

      final rowData = [
        formattedDate,
        row.invoiceNo ?? '-',
        row.mop ?? '-',
        row.customer ?? '-',
        row.variantName != null && row.variantName!.isNotEmpty
            ? '${row.productName ?? '-'} (${row.variantName})'
            : row.productName ?? '-',
        row.quantity?.toString() ?? '0',
        row.price?.toString() ?? '0',
        row.amount?.toString() ?? '0',
      ];

      for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: colIndex,
                rowIndex: excelRow,
              ),
            )
            .value = TextCellValue(rowData[colIndex]);
      }
    }

    final totalRow = salesReturnDetailRows.length + 2;
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .value = TextCellValue('Total');
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: totalRow))
        .cellStyle = CellStyle(bold: true);
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: totalRow))
        .value = TextCellValue(salesReturnDetailTotalQty.toString());
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: totalRow))
        .value = TextCellValue(salesReturnDetailTotalAmount.toString());
  }

  // Fetch Area Wise Summary data
  Future<void> getAreaWiseSummaryData({
    required BuildContext context,
    DateTime? fromDate,
    DateTime? toDate,
    String? area,
    int? branchId,
    int? categoryId,
    String? saleType,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;

        // 1. Get all sales headers in the date range
        final headerQuery = db.select(db.salesHeaders)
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
          });
        final headers = await headerQuery.get();

        // 2. Build map: areaName → itemKey → aggregated qty
        final Map<String, Map<String, Map<String, dynamic>>> areaItemMap = {};

        for (final h in headers) {
          if (h.customerId == null) continue;

          final customer = await (db.select(db.customers)
                ..where((c) => c.id.equals(h.customerId!)))
              .getSingleOrNull();
          if (customer == null || customer.areaId == null) continue;

          final areaRow = await (db.select(db.areas)
                ..where((a) => a.id.equals(customer.areaId!)))
              .getSingleOrNull();
          if (areaRow == null) continue;

          final areaName = areaRow.areaName;

          // Filter by area if specified
          if (area != null && area.isNotEmpty && areaName.toLowerCase() != area.toLowerCase()) continue;

          // Get sales items
          final salesItems = await (db.select(db.salesItems)
                ..where((si) => si.salesHeaderId.equals(h.id)))
              .get();

          for (final si in salesItems) {
            final item = await (db.select(db.items)
                  ..where((i) => i.id.equals(si.itemId)))
                .getSingleOrNull();
            if (item == null) continue;

            final key = '${si.itemId}_${si.variantId ?? 0}';
            areaItemMap.putIfAbsent(areaName, () => {});

            if (areaItemMap[areaName]!.containsKey(key)) {
              areaItemMap[areaName]![key]!['qty'] =
                  (areaItemMap[areaName]![key]!['qty'] as double) + si.quantity;
            } else {
              areaItemMap[areaName]![key] = {
                'itemId': si.itemId,
                'itemName': item.itemName,
                'hsnCode': item.hsnCode,
                'variantId': si.variantId,
                'variantName': si.variantName,
                'qty': si.quantity,
              };
            }
          }
        }

        // 3. Build the model
        double grandTotalQty = 0;
        final List<AreaWiseSummaryData> areas = [];

        for (final entry in areaItemMap.entries) {
          final areaName = entry.key;
          final itemMap = entry.value;
          double areaTotalQty = 0;
          final List<AreaWiseSummaryItem> items = [];

          for (final agg in itemMap.values) {
            final qty = (agg['qty'] as double);
            areaTotalQty += qty;
            items.add(AreaWiseSummaryItem(
              itemId: agg['itemId'] as int?,
              itemName: agg['itemName'] as String?,
              hsnCode: agg['hsnCode'] as String?,
              variantId: agg['variantId'] as int?,
              variantName: agg['variantName'] as String?,
              qty: qty,
            ));
          }

          grandTotalQty += areaTotalQty;

          areas.add(AreaWiseSummaryData(
            areaName: areaName,
            items: items,
            totalQty: areaTotalQty,
          ));
        }

        _areaWiseSummaryData = GetAreaWiseSummaryReportModel(
          fromDate: fromDate?.toIso8601String(),
          toDate: toDate?.toIso8601String(),
          areas: areas,
          grandTotalQty: grandTotalQty,
        );

        log('Offline area wise summary: ${areas.length} areas');
      } catch (e) {
        log('Error fetching offline area wise summary data: $e');
        _areaWiseSummaryData = null;
      }
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.areaWiseSummaryReport;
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
      if (area != null && area.isNotEmpty) {
        queryParams.add('area=${Uri.encodeComponent(area)}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }
      if (categoryId != null) {
        queryParams.add('categoryId=$categoryId');
      }
      if (saleType != null && saleType.isNotEmpty && saleType != 'all') {
        queryParams.add('saleType=$saleType');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Area Wise Summary API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _areaWiseSummaryData = GetAreaWiseSummaryReportModel.fromJson(response);
        log('Area Wise Summary data fetched successfully: ${areaWiseSummaryList.length} areas');
      } else {
        _areaWiseSummaryData = null;
        log('No area wise summary data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching area wise summary data: $e');
      _areaWiseSummaryData = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Export Area Wise Summary to Excel
  void _exportAreaWiseSummaryToExcel(Sheet sheet) {
    final columnWidths = [18.0, 25.0, 12.0, 14.0];
    for (int i = 0; i < columnWidths.length; i++) {
      sheet.setColumnWidth(i, columnWidths[i]);
    }

    final headers = [
      'Area',
      'Item',
      'HSN',
      'Qty',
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

    int rowIndex = 1;
    for (final area in areaWiseSummaryList) {
      for (final item in area.items ?? []) {
        final itemDisplayName = (item.variantName != null && item.variantName!.isNotEmpty)
            ? '${item.itemName ?? '-'} (${item.variantName})'
            : item.itemName ?? '-';

        final rowData = [
          area.areaName ?? '-',
          itemDisplayName,
          item.hsnCode ?? '-',
          item.qty?.toString() ?? '0',
        ];

        for (int colIndex = 0; colIndex < rowData.length; colIndex++) {
          sheet
              .cell(CellIndex.indexByColumnRow(
                  columnIndex: colIndex, rowIndex: rowIndex))
              .value = TextCellValue(rowData[colIndex]);
        }
        rowIndex++;
      }
    }

    // Grand total row
    if (_areaWiseSummaryData != null) {
      rowIndex++;
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
          .value = TextCellValue('Grand Total');
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex))
          .cellStyle = CellStyle(bold: true);
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: rowIndex))
          .value = TextCellValue(
              _areaWiseSummaryData!.grandTotalQty?.toString() ?? '0');
    }
  }
}
