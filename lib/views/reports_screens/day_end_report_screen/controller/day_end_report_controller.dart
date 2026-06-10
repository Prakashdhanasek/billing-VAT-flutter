import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/model/request_model/day_end_closing_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/day_end_report_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class DayEndReportController extends ChangeNotifier {
  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Closing loading state
  bool _isClosing = false;
  bool get isClosing => _isClosing;

  // Report data
  DayEndReportResponseModel? _dayEndReport;
  DayEndReportResponseModel? get dayEndReport => _dayEndReport;

  // Filter: date
  DateTime? _selectedDate;
  DateTime? get selectedDate => _selectedDate;

  // Filter: branchId
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  // Closing form fields
  int? _transferLedgerId;
  int? get transferLedgerId => _transferLedgerId;

  num? _nextDayOpeningBalance;
  num? get nextDayOpeningBalance => _nextDayOpeningBalance;

  String? _closingNotes;
  String? get closingNotes => _closingNotes;

  // Ledgers for transfer dropdown
  List<GetLedgerResponseModel> _ledgers = [];
  List<GetLedgerResponseModel> get ledgers => _ledgers;

  // Filtered ledgers for search
  List<GetLedgerResponseModel> _filteredLedgers = [];
  List<GetLedgerResponseModel> get filteredLedgers => _filteredLedgers;

  // Selected ledger name
  String? _selectedLedgerName;
  String? get selectedLedgerName => _selectedLedgerName;

  // Reset all data to initial state
  void resetData() {
    _isLoading = false;
    _isClosing = false;
    _dayEndReport = null;
    _selectedDate = null;
    _selectedBranchId = null;
    _transferLedgerId = null;
    _nextDayOpeningBalance = null;
    _closingNotes = null;
    _ledgers = [];
    _filteredLedgers = [];
    _selectedLedgerName = null;
    notifyListeners();
  }

  // Set selected date
  void setSelectedDate(DateTime? date) {
    _selectedDate = date;
    notifyListeners();
  }

  // Set selected branch
  void setSelectedBranch(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // Set transfer ledger
  void setTransferLedger(int? ledgerId, {String? ledgerName}) {
    _transferLedgerId = ledgerId;
    _selectedLedgerName = ledgerName;
    notifyListeners();
  }

  // Get ledgers filtered by selected branch (deduplicated by title)
  List<GetLedgerResponseModel> get _branchLedgers {
    List<GetLedgerResponseModel> branchList;
    if (_selectedBranchId == null) {
      branchList = _ledgers;
    } else {
      branchList = _ledgers
          .where((ledger) =>
              ledger.branchId == _selectedBranchId || ledger.branchId == null)
          .toList();
    }

    // Deduplicate by title (case-insensitive), keep first occurrence
    final seenTitles = <String>{};
    final deduped = <GetLedgerResponseModel>[];
    for (final ledger in branchList) {
      final key = (ledger.title ?? '').toLowerCase().trim();
      if (key.isNotEmpty && !seenTitles.contains(key)) {
        seenTitles.add(key);
        deduped.add(ledger);
      }
    }
    return deduped;
  }

  // Search/filter ledgers (branch-wise)
  void searchLedgers(String query) {
    final baseLedgers = _branchLedgers;
    if (query.isEmpty) {
      _filteredLedgers = List.from(baseLedgers);
    } else {
      _filteredLedgers = baseLedgers
          .where((ledger) =>
              (ledger.title ?? '').toLowerCase().contains(query.toLowerCase()) ||
              (ledger.ledgerCode ?? '').toLowerCase().contains(query.toLowerCase()))
          .toList();
    }
    notifyListeners();
  }

  // Set next day opening balance
  void setNextDayOpeningBalance(num? amount) {
    _nextDayOpeningBalance = amount;
    notifyListeners();
  }

  // Set closing notes
  void setClosingNotes(String? notes) {
    _closingNotes = notes;
    notifyListeners();
  }

  // Clear closing form
  void clearClosingForm() {
    _transferLedgerId = null;
    _nextDayOpeningBalance = null;
    _closingNotes = null;
    _selectedLedgerName = null;
    _filteredLedgers = List.from(_branchLedgers);
    notifyListeners();
  }

  // Check if filters are active
  bool get hasActiveFilters => _selectedDate != null || _selectedBranchId != null;

  // Compute business day window based on shop opening time
  // With shop open time (e.g., 9 AM): 9 AM today → 8:59 AM tomorrow
  // Without shop open time: midnight to midnight
  Future<List<DateTime>> _getBusinessDayWindow(DateTime reportDate, int? branchId) async {
    DateTime dayStart;
    DateTime dayEnd;

    String? shopOpeningTime;
    if (branchId != null) {
      final db = AppDatabase.instance;
      final dao = StoreDataDao(db);
      final settings = await dao.getGeneralSettings(branchId);
      shopOpeningTime = settings?.shopOpeningTime;
    }

    if (shopOpeningTime != null && shopOpeningTime.contains(':')) {
      try {
        final parts = shopOpeningTime.split(':');
        final openHour = int.parse(parts[0]);
        final openMinute = int.parse(parts[1]);
        // Business day: openTime on reportDate → openTime on reportDate+1
        dayStart = DateTime(reportDate.year, reportDate.month, reportDate.day, openHour, openMinute);
        dayEnd = dayStart.add(const Duration(hours: 24));
      } catch (_) {
        // Fallback to midnight-to-midnight
        dayStart = DateTime(reportDate.year, reportDate.month, reportDate.day);
        dayEnd = dayStart.add(const Duration(days: 1));
      }
    } else {
      // No shop opening time: midnight to midnight
      dayStart = DateTime(reportDate.year, reportDate.month, reportDate.day);
      dayEnd = dayStart.add(const Duration(days: 1));
    }

    return [dayStart, dayEnd];
  }

  /// Compute carried-forward opening cash when no previous day-end closing exists.
  /// Sums all cash inflows minus outflows from the last closing (or the very start)
  /// up to [dayStart] of the current report.
  Future<double> _computeCarriedForwardCash(
    AppDatabase db,
    int branchId,
    DateTime dayStart,
  ) async {
    // Find the most recent closing for this branch (anywhere in history)
    final lastClosing = await (db.select(db.dayEndClosings)
      ..where((d) => d.branchId.equals(branchId))
      ..orderBy([(d) => OrderingTerm.desc(d.closingDate)])
      ..limit(1))
      .getSingleOrNull();

    double baseCash = 0;
    DateTime fromDate;
    if (lastClosing != null) {
      baseCash = lastClosing.remainingCash;
      // Start from the day after the last closing
      final window = await _getBusinessDayWindow(
        lastClosing.closingDate.add(const Duration(days: 1)),
        branchId,
      );
      fromDate = window[0];
    } else {
      // No closing at all — sum from the beginning of time
      fromDate = DateTime(2000);
    }

    if (!fromDate.isBefore(dayStart)) return baseCash;

    // Sum cash sales
    double salesCash = 0;
    {
      var q = db.select(db.salesHeaders)
        ..where((s) => s.invoiceDate.isBiggerOrEqualValue(fromDate))
        ..where((s) => s.invoiceDate.isSmallerThanValue(dayStart))
        ..where((s) => s.status.equals(InvoiceStatus.active.index))
        ..where((s) => s.branchId.equals(branchId));
      final rows = await q.get();
      for (final s in rows) {
        if ((s.paymentMethod ?? '').toLowerCase() == 'cash') {
          salesCash += s.total ?? 0;
        }
      }
    }

    // Sum cash purchases
    double purchaseCash = 0;
    {
      var q = db.select(db.purchaseHeaders)
        ..where((p) => p.invoiceDate.isBiggerOrEqualValue(fromDate))
        ..where((p) => p.invoiceDate.isSmallerThanValue(dayStart))
        ..where((p) => p.branchId.equals(branchId));
      final rows = await q.get();
      for (final p in rows) {
        if (p.paymentType.toLowerCase() == 'cash') {
          purchaseCash += p.grandTotal;
        }
      }
    }

    // Sum cash sales returns
    double salesReturnCash = 0;
    {
      var q = db.select(db.salesReturnHeaders)
        ..where((sr) => sr.returnDate.isBiggerOrEqualValue(fromDate))
        ..where((sr) => sr.returnDate.isSmallerThanValue(dayStart))
        ..where((sr) => sr.branchId.equals(branchId));
      final rows = await q.get();
      for (final sr in rows) {
        if (sr.refundMethod == RefundMethod.cashRefund) {
          salesReturnCash += sr.totalAmount;
        }
      }
    }

    // Sum cash purchase returns
    double purchaseReturnCash = 0;
    {
      var q = db.select(db.purchaseReturns)
        ..where((pr) => pr.returnDate.isBiggerOrEqualValue(fromDate))
        ..where((pr) => pr.returnDate.isSmallerThanValue(dayStart))
        ..where((pr) => pr.branchId.equals(branchId));
      final rows = await q.get();
      for (final pr in rows) {
        if (pr.paymentType.toLowerCase() == 'cash') {
          purchaseReturnCash += pr.grandTotal;
        }
      }
    }

    return baseCash + salesCash - salesReturnCash - purchaseCash + purchaseReturnCash;
  }

  // Fetch Day End Report
  Future<void> fetchDayEndReport({
    required BuildContext context,
    DateTime? date,
    int? branchId,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final reportDate = date ?? DateTime.now();

        // Compute business day window using shop opening time
        final window = await _getBusinessDayWindow(reportDate, branchId);
        final dayStart = window[0];
        final dayEnd = window[1];

        // Query active sales for the business day window
        var query = db.select(db.salesHeaders)
          ..where((s) => s.invoiceDate.isBiggerOrEqualValue(dayStart))
          ..where((s) => s.invoiceDate.isSmallerThanValue(dayEnd))
          ..where((s) => s.status.equals(InvoiceStatus.active.index));

        if (branchId != null) {
          query = query..where((s) => s.branchId.equals(branchId));
        }

        final sales = await query.get();

        // Sales Summary
        double totalSales = 0;
        double totalDiscount = 0;
        double totalTax = 0;
        double totalRoundOff = 0;

        // Cash Flow
        double salesInCash = 0;
        double salesInCredit = 0;
        double salesInCard = 0;
        double salesInUpi = 0;

        for (final sale in sales) {
          totalSales += sale.total ?? 0;
          totalDiscount += sale.discount;
          totalTax += sale.tax ?? 0;
          totalRoundOff += sale.roundOff;

          final method = (sale.paymentMethod ?? '').toLowerCase();
          final amount = sale.total ?? 0;
          if (method == 'cash') {
            salesInCash += amount;
          } else if (method == 'credit') {
            salesInCredit += amount;
          } else if (method == 'card') {
            salesInCard += amount;
          } else if (method == 'upi') {
            salesInUpi += amount;
          }
        }

        final netSales = totalSales - totalDiscount;

        // Query purchases for the business day window
        double purchaseCash = 0;
        double purchaseCredit = 0;
        {
          var purchaseQuery = db.select(db.purchaseHeaders)
            ..where((p) => p.invoiceDate.isBiggerOrEqualValue(dayStart))
            ..where((p) => p.invoiceDate.isSmallerThanValue(dayEnd));
          if (branchId != null) {
            purchaseQuery = purchaseQuery..where((p) => p.branchId.equals(branchId));
          }
          final purchases = await purchaseQuery.get();
          for (final purchase in purchases) {
            final method = purchase.paymentType.toLowerCase();
            final amount = purchase.grandTotal;
            if (method == 'cash') {
              purchaseCash += amount;
            } else if (method == 'credit') {
              purchaseCredit += amount;
            }
          }
        }

        // Query purchase returns for the business day window
        double purchaseReturnCash = 0;
        double purchaseReturnCredit = 0;
        {
          var prQuery = db.select(db.purchaseReturns)
            ..where((pr) => pr.returnDate.isBiggerOrEqualValue(dayStart))
            ..where((pr) => pr.returnDate.isSmallerThanValue(dayEnd));
          if (branchId != null) {
            prQuery = prQuery..where((pr) => pr.branchId.equals(branchId));
          }
          final returns = await prQuery.get();
          for (final ret in returns) {
            final method = ret.paymentType.toLowerCase();
            final amount = ret.grandTotal;
            if (method == 'cash') {
              purchaseReturnCash += amount;
            } else if (method == 'credit') {
              purchaseReturnCredit += amount;
            }
          }
        }

        // Query sales returns for the business day window
        double salesReturnCash = 0;
        double salesReturnCard = 0;
        double salesReturnCreditNote = 0;
        double totalSalesReturn = 0;
        {
          var srQuery = db.select(db.salesReturnHeaders)
            ..where((sr) => sr.returnDate.isBiggerOrEqualValue(dayStart))
            ..where((sr) => sr.returnDate.isSmallerThanValue(dayEnd));
          if (branchId != null) {
            srQuery = srQuery..where((sr) => sr.branchId.equals(branchId));
          }
          final salesReturns = await srQuery.get();
          for (final sr in salesReturns) {
            final amount = sr.totalAmount;
            totalSalesReturn += amount;
            switch (sr.refundMethod) {
              case RefundMethod.cashRefund:
                salesReturnCash += amount;
                break;
              case RefundMethod.bankTransfer:
                salesReturnCard += amount;
                break;
              case RefundMethod.creditNote:
                salesReturnCreditNote += amount;
                break;
              case RefundMethod.upiRefund:
                salesReturnCard += amount;
                break;
              default:
                salesReturnCash += amount;
                break;
            }
          }
        }

        // Check if day was already closed & get opening cash
        bool isClosed = false;
        bool canClose = true;
        double openingCash = 0;

        // Check if business day has ended — only allow closing after dayEnd
        final now = DateTime.now();
        if (now.isBefore(dayEnd)) {
          canClose = false;
        }

        if (branchId != null) {
          // Normalize report date to midnight for consistent closingDate matching
          // (closingDate is now stored at midnight, but older records may have time)
          final reportMidnight = DateTime(dayStart.year, dayStart.month, dayStart.day);
          final nextMidnight = DateTime(dayStart.year, dayStart.month, dayStart.day + 1);

          final closing = await (db.select(db.dayEndClosings)
            ..where((d) => d.closingDate.isBiggerOrEqualValue(reportMidnight))
            ..where((d) => d.closingDate.isSmallerThanValue(nextMidnight))
            ..where((d) => d.branchId.equals(branchId)))
            .getSingleOrNull();
          if (closing != null) {
            isClosed = true;
            canClose = false;
            openingCash = closing.openingCash;
          } else {
            // Get opening cash from the most recent previous closing
            final prevClosing = await (db.select(db.dayEndClosings)
              ..where((d) => d.branchId.equals(branchId))
              ..where((d) => d.closingDate.isSmallerThanValue(reportMidnight))
              ..orderBy([(d) => OrderingTerm.desc(d.closingDate)])
              ..limit(1))
              .getSingleOrNull();
            if (prevClosing != null) {
              openingCash = prevClosing.remainingCash;
            } else {
              // No previous closing found — compute opening cash by summing
              // all cash transactions from the start up to this day's window.
              // This handles the case when the user didn't close previous days.
              openingCash = await _computeCarriedForwardCash(db, branchId, dayStart);
            }
          }
        }

        final netCashOnHand = openingCash + salesInCash - salesReturnCash - purchaseCash + purchaseReturnCash;

        // Determine shopOpeningTime string for the response
        String? shopOpenTimeStr;
        if (branchId != null) {
          final dao = StoreDataDao(db);
          final settings = await dao.getGeneralSettings(branchId);
          shopOpenTimeStr = settings?.shopOpeningTime;
        }

        _dayEndReport = DayEndReportResponseModel(
          reportDate: DateFormat('yyyy-MM-dd').format(reportDate),
          isClosed: isClosed,
          canCloseDayEnd: canClose && !isClosed,
          shopOpeningTime: shopOpenTimeStr,
          salesSummary: SalesSummary(
            totalSales: totalSales,
            totalReturn: totalSalesReturn,
            totalCharges: 0,
            totalDiscount: totalDiscount,
            totalTaxAmount: totalTax,
            totalRoundOff: totalRoundOff,
            netSales: netSales,
          ),
          cashFlowSummary: CashFlowSummary(
            openingCash: openingCash,
            salesInCash: salesInCash,
            salesInCredit: salesInCredit,
            salesInCard: salesInCard,
            salesInUpi: salesInUpi,
            salesReturnCash: salesReturnCash,
            salesReturnCard: salesReturnCard,
            salesReturnCreditNote: salesReturnCreditNote,
            salesOrderAdvanceCash: 0,
            salesOrderAdvanceCard: 0,
            purchaseCash: purchaseCash,
            purchaseCredit: purchaseCredit,
            purchaseReturnCash: purchaseReturnCash,
            purchaseReturnCredit: purchaseReturnCredit,
            receiptInCash: 0,
            paymentInCash: 0,
            netCashOnHand: netCashOnHand,
          ),
        );

        _isLoading = false;
        notifyListeners();
      } catch (e) {
        log('Error fetching offline day end report: $e');
        _dayEndReport = null;
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      String endpoint = ApiEndpoint.dayEndReport;
      List<String> queryParams = [];

      if (date != null) {
        queryParams.add('date=${date.toIso8601String()}');
      }
      if (branchId != null) {
        queryParams.add('branchId=$branchId');
      }

      if (queryParams.isNotEmpty) {
        endpoint = '$endpoint?${queryParams.join('&')}';
      }

      log('Day End Report API endpoint: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _dayEndReport = DayEndReportResponseModel.fromJson(response);
        log('Day End Report loaded: isClosed=${_dayEndReport?.isClosed}, canCloseDayEnd=${_dayEndReport?.canCloseDayEnd}, shopOpeningTime=${_dayEndReport?.shopOpeningTime}');
      } else {
        _dayEndReport = null;
        log('No day end report data received');
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      log('Error fetching day end report: $e');
      _dayEndReport = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch ledgers for transfer dropdown
  Future<void> fetchLedgers({required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);
        final localLedgers = await dao.getLedgers();

        final seenIds = <int>{};
        _ledgers = [];
        for (final ledger in localLedgers) {
          if (!seenIds.contains(ledger.id)) {
            seenIds.add(ledger.id);
            _ledgers.add(GetLedgerResponseModel(
              id: ledger.id,
              ledgerCode: ledger.ledgerCode,
              title: ledger.title,
              accountGroupId: ledger.accountGroupId,
              storeId: ledger.storeId,
              branchId: ledger.branchId,
            ));
          }
        }
        _filteredLedgers = List.from(_branchLedgers);
        notifyListeners();
      } catch (e) {
        log('Error fetching offline ledgers: $e');
      }
      return;
    }
    try {
      final response = await ApiProvider().get(
        ApiEndpoint.getLedger,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        final allLedgers = response
            .map((item) => GetLedgerResponseModel.fromJson(item))
            .toList();

        // Deduplicate by id
        final seenIds = <int>{};
        _ledgers = [];
        for (final ledger in allLedgers) {
          if (ledger.id != null && !seenIds.contains(ledger.id)) {
            seenIds.add(ledger.id!);
            _ledgers.add(ledger);
          }
        }

        log('Ledgers loaded: total=${allLedgers.length}, after dedup=${_ledgers.length}, branch=$_selectedBranchId');
        for (final l in _branchLedgers) {
          log('  Ledger: id=${l.id}, title=${l.title}, branchId=${l.branchId}, group=${l.accountGroupName}');
        }

        _filteredLedgers = List.from(_branchLedgers);
        notifyListeners();
      }
    } catch (e) {
      log('Error fetching ledgers: $e');
    }
  }

  // Close Day End
  Future<bool> closeDayEnd({required BuildContext context}) async {
    if (_selectedDate == null || _selectedBranchId == null) {
      NotifySnackBar.show('Please select date and branch', SnackBarType.Fail);
      return false;
    }

    if (_transferLedgerId == null) {
      NotifySnackBar.show('Please select a transfer ledger', SnackBarType.Fail);
      return false;
    }

    if (_nextDayOpeningBalance == null || _nextDayOpeningBalance == 0) {
      NotifySnackBar.show('Please enter next day opening balance', SnackBarType.Fail);
      return false;
    }

    if (OfflineManager.isOffline) {
      _isClosing = true;
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final now = DateTime.now();
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '') ?? 0;

        // Get the cash flow data from the current report
        final cashFlow = _dayEndReport?.cashFlowSummary;
        final netCash = cashFlow?.netCashOnHand?.toDouble() ?? 0.0;
        final transferAmount = netCash - (_nextDayOpeningBalance?.toDouble() ?? 0.0);

        // Get transfer ledger name
        final transferLedger = _ledgers.where((l) => l.id == _transferLedgerId).toList();
        final transferLedgerName = transferLedger.isNotEmpty ? transferLedger.first.title : null;

        // Save to local DayEndClosings table
        // Normalize closingDate to midnight to ensure consistent date-range queries
        final normalizedDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);

        // Create a payment voucher for the transfer amount to the selected ledger
        int? paymentVoucherId;
        if (transferAmount > 0 && _transferLedgerId != null) {
          // Find the Cash ledger (payment source)
          final allLedgers = await db.select(db.ledgers).get();
          final allGroups = await db.select(db.accountGroups).get();
          final groupMap = {for (final g in allGroups) g.id: g.groupName};
          final cashLedger = allLedgers.where(
            (l) => l.branchId == _selectedBranchId &&
                (groupMap[l.accountGroupId]?.toLowerCase().contains('cash') ?? false),
          ).toList();
          final paymentLedgerId = cashLedger.isNotEmpty ? cashLedger.first.id : allLedgers.first.id;

          // Generate voucher number
          final existingVouchers = await db.select(db.paymentVouchers).get();
          final seq = (existingVouchers.length + 1).toString().padLeft(3, '0');
          final voucherNo = 'PV$seq';

          paymentVoucherId = await db.into(db.paymentVouchers).insert(
            PaymentVouchersCompanion(
              storeId: Value(storeId),
              branchId: Value(_selectedBranchId!),
              voucherNo: Value(voucherNo),
              voucherDate: Value(normalizedDate),
              paymentMethod: const Value('CASH'),
              transactionType: const Value('Debit'),
              paymentLedgerId: Value(paymentLedgerId),
              totalAmount: Value(transferAmount),
              remarks: Value('Day End Transfer - ${DateFormat('dd MMM yyyy').format(normalizedDate)}'),
              createdDate: Value(now),
            ),
          );

          // Insert voucher entry for the target ledger
          await db.into(db.paymentVoucherEntries).insert(
            PaymentVoucherEntriesCompanion(
              paymentVoucherId: Value(paymentVoucherId),
              ledgerId: Value(_transferLedgerId!),
              narration: Value('Day End Cash Transfer'),
              amount: Value(transferAmount),
            ),
          );

          // Create journal entries so the transfer appears in ledger detail views
          final journalId = await db.into(db.journalEntries).insert(
            JournalEntriesCompanion(
              storeId: Value(storeId),
              branchId: Value(_selectedBranchId!),
              voucherNo: Value(voucherNo),
              voucherDate: Value(normalizedDate),
              description: Value('Day End Cash Transfer - ${DateFormat('dd MMM yyyy').format(normalizedDate)}'),
              referenceType: const Value('PaymentVoucher'),
              referenceId: Value(paymentVoucherId),
              createdDate: Value(now),
            ),
          );

          // Debit the transfer ledger (bank/target)
          await db.into(db.journalEntryDetails).insert(
            JournalEntryDetailsCompanion(
              journalEntryId: Value(journalId),
              ledgerId: Value(_transferLedgerId!),
              debitAmount: Value(transferAmount),
              creditAmount: const Value(0),
              narration: Value('Day End Cash Transfer'),
            ),
          );

          // Credit the cash ledger (source)
          await db.into(db.journalEntryDetails).insert(
            JournalEntryDetailsCompanion(
              journalEntryId: Value(journalId),
              ledgerId: Value(paymentLedgerId),
              debitAmount: const Value(0),
              creditAmount: Value(transferAmount),
              narration: Value('Day End Cash Transfer'),
            ),
          );

          log('Created payment voucher $voucherNo (id=$paymentVoucherId) for transfer ₹$transferAmount to ledger $_transferLedgerId');
        }

        await db.into(db.dayEndClosings).insert(DayEndClosingsCompanion(
          closingDate: Value(normalizedDate),
          storeId: Value(storeId),
          branchId: Value(_selectedBranchId!),
          netCashOnHand: Value(netCash),
          transferLedgerId: Value(_transferLedgerId),
          transferLedgerName: Value(transferLedgerName),
          transferAmount: Value(transferAmount),
          remainingCash: Value(_nextDayOpeningBalance?.toDouble() ?? 0.0),
          paymentVoucherId: Value(paymentVoucherId),
          notes: Value(_closingNotes ?? ''),
          closedAt: Value(now),
          openingCash: Value(cashFlow?.openingCash?.toDouble() ?? 0.0),
          totalSalesCash: Value(cashFlow?.salesInCash?.toDouble() ?? 0.0),
          totalReturnsCash: Value(cashFlow?.salesReturnCash?.toDouble() ?? 0.0),
          totalPurchasesCash: Value(cashFlow?.purchaseCash?.toDouble() ?? 0.0),
          totalPurchaseReturnsCash: Value(cashFlow?.purchaseReturnCash?.toDouble() ?? 0.0),
          totalReceiptsCash: Value(cashFlow?.receiptInCash?.toDouble() ?? 0.0),
          totalPaymentsCash: Value(cashFlow?.paymentInCash?.toDouble() ?? 0.0),
        ));

        NotifySnackBar.show('Day closed successfully (offline)', SnackBarType.Success);
        clearClosingForm();

        // Refresh the report to show updated status
        await fetchDayEndReport(
          context: context,
          date: _selectedDate,
          branchId: _selectedBranchId,
        );

        _isClosing = false;
        notifyListeners();
        return true;
      } catch (e) {
        log('Error closing day end offline: $e');
        NotifySnackBar.show(
          'Error closing day: ${e.toString()}',
          SnackBarType.Fail,
        );
        _isClosing = false;
        notifyListeners();
        return false;
      }
    }

    _isClosing = true;
    notifyListeners();

    try {
      LoaderOverlay.show(context);

      final requestModel = DayEndClosingRequestModel(
        closingDate: _selectedDate!.toIso8601String(),
        branchId: _selectedBranchId,
        transferLedgerId: _transferLedgerId,
        nextDayOpeningBalance: _nextDayOpeningBalance ?? 0,
        notes: _closingNotes ?? '',
      );

      log('Day End Closing request: ${requestModel.toJson()}');

      final response = await ApiProvider().post(
        ApiEndpoint.dayEndClosing,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        // Check if the response indicates an error (string message from 400)
        if (response is String) {
          NotifySnackBar.show(response, SnackBarType.Fail);
          _isClosing = false;
          notifyListeners();
          return false;
        }

        // Check if the response is a map with an error key
        if (response is Map<String, dynamic> && response.containsKey('error')) {
          NotifySnackBar.show(
            response['error'] ?? 'Failed to close day',
            SnackBarType.Fail,
          );
          _isClosing = false;
          notifyListeners();
          return false;
        }

        // Check for map with message key
        if (response is Map<String, dynamic> && response.containsKey('message')) {
          final msg = response['message'] ?? '';
          if (response.containsKey('status') && response['status'] != true) {
            NotifySnackBar.show(msg, SnackBarType.Fail);
            _isClosing = false;
            notifyListeners();
            return false;
          }
        }

        NotifySnackBar.show('Day closed successfully', SnackBarType.Success);
        clearClosingForm();

        // Refresh the report to show updated status
        await fetchDayEndReport(
          context: context,
          date: _selectedDate,
          branchId: _selectedBranchId,
        );

        _isClosing = false;
        notifyListeners();
        return true;
      } else {
        NotifySnackBar.show('Failed to close day', SnackBarType.Fail);
        _isClosing = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      log('Error closing day end: $e');
      NotifySnackBar.show(
        'Error closing day: ${e.toString()}',
        SnackBarType.Fail,
      );
      _isClosing = false;
      notifyListeners();
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Clear data
  void clearData() {
    _dayEndReport = null;
    notifyListeners();
  }

  // Clear filters
  void clearFilters() {
    _selectedDate = null;
    _selectedBranchId = null;
    notifyListeners();
  }

  // Reset all
  void resetAll() {
    _isLoading = false;
    _isClosing = false;
    _dayEndReport = null;
    _selectedDate = null;
    _selectedBranchId = null;
    _transferLedgerId = null;
    _nextDayOpeningBalance = null;
    _closingNotes = null;
    _selectedLedgerName = null;
    _ledgers = [];
    _filteredLedgers = [];
    notifyListeners();
  }

  // Format currency
  String formatCurrency(num? value) {
    if (value == null) return '₹0.00';
    final formatter = NumberFormat('#,##,##0.00', 'en_IN');
    return '₹${formatter.format(value)}';
  }

  // Format currency for Excel (plain number string)
  String _formatNum(num? value) {
    if (value == null) return '0.00';
    return value.toStringAsFixed(2);
  }

  // Export Day End Report to Excel
  Future<void> exportToExcel({required BuildContext context}) async {
    if (_dayEndReport == null) {
      NotifySnackBar.show('No report data to export', SnackBarType.Fail);
      return;
    }

    try {
      final excel = Excel.createExcel();
      final sheet = excel['Day End Report'];
      excel.delete('Sheet1');

      final report = _dayEndReport!;
      final reportDate = report.reportDate != null
          ? DateFormat('dd MMM yyyy').format(DateTime.parse(report.reportDate!))
          : 'N/A';
      final status = (report.isClosed ?? false) ? 'Closed' : 'Open';

      // Column widths
      sheet.setColumnWidth(0, 30);
      sheet.setColumnWidth(1, 18);

      final headerStyle = CellStyle(
        bold: true,
        fontSize: 12,
        backgroundColorHex: ExcelColor.fromHexString('#4472C4'),
        fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      );
      final sectionStyle = CellStyle(
        bold: true,
        fontSize: 11,
        backgroundColorHex: ExcelColor.fromHexString('#D9E2F3'),
      );
      final boldStyle = CellStyle(bold: true, fontSize: 10);

      int row = 0;

      // Title
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Day End Report');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = CellStyle(bold: true, fontSize: 14);
      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Date: $reportDate');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue('Status: $status');
      row += 2;

      // ---- Sales Summary ----
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Sales Summary');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = headerStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue('Amount (₹)');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = headerStyle;
      row++;

      final sales = report.salesSummary;
      final salesRows = [
        ['Total Sales', _formatNum(sales?.totalSales)],
        ['Total Return', _formatNum(sales?.totalReturn)],
        ['Total Charges', _formatNum(sales?.totalCharges)],
        ['Total Discount', _formatNum(sales?.totalDiscount)],
        ['Total Tax', _formatNum(sales?.totalTaxAmount)],
        ['Round Off', _formatNum(sales?.totalRoundOff)],
        ['Net Sales', _formatNum(sales?.netSales)],
      ];

      for (final r in salesRows) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        if (r[0] == 'Net Sales') {
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = boldStyle;
          sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = boldStyle;
        }
        row++;
      }
      row++;

      // ---- Cash Flow Summary ----
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Cash Flow Summary');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = headerStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue('Amount (₹)');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = headerStyle;
      row++;

      final cf = report.cashFlowSummary;

      // Opening Cash
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Opening Cash');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = boldStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(_formatNum(cf?.openingCash));
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = boldStyle;
      row++;

      // Sales section
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Sales');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = sectionStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = sectionStyle;
      row++;
      for (final r in [
        ['Cash Sales', _formatNum(cf?.salesInCash)],
        ['Credit Sales', _formatNum(cf?.salesInCredit)],
        ['Card Sales', _formatNum(cf?.salesInCard)],
        ['UPI Sales', _formatNum(cf?.salesInUpi)],
      ]) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        row++;
      }

      // Sales Returns section
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Sales Returns');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = sectionStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = sectionStyle;
      row++;
      for (final r in [
        ['Return (Cash)', _formatNum(cf?.salesReturnCash)],
        ['Return (Card)', _formatNum(cf?.salesReturnCard)],
        ['Return (Credit Note)', _formatNum(cf?.salesReturnCreditNote)],
      ]) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        row++;
      }

      // Sales Order Advance section
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Sales Order Advance');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = sectionStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = sectionStyle;
      row++;
      for (final r in [
        ['Advance (Cash)', _formatNum(cf?.salesOrderAdvanceCash)],
        ['Advance (Card)', _formatNum(cf?.salesOrderAdvanceCard)],
      ]) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        row++;
      }

      // Purchase section
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Purchase');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = sectionStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = sectionStyle;
      row++;
      for (final r in [
        ['Purchase (Cash)', _formatNum(cf?.purchaseCash)],
        ['Purchase (Credit)', _formatNum(cf?.purchaseCredit)],
        ['Return (Cash)', _formatNum(cf?.purchaseReturnCash)],
        ['Return (Credit)', _formatNum(cf?.purchaseReturnCredit)],
      ]) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        row++;
      }

      // Vouchers section
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Vouchers');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = sectionStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = sectionStyle;
      row++;
      for (final r in [
        ['Receipt (Cash)', _formatNum(cf?.receiptInCash)],
        ['Payment (Cash)', _formatNum(cf?.paymentInCash)],
      ]) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue(r[0]);
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(r[1]);
        row++;
      }

      // Net Cash on Hand
      row++;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).value = TextCellValue('Net Cash on Hand');
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row)).cellStyle = boldStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).value = TextCellValue(_formatNum(cf?.netCashOnHand));
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)).cellStyle = boldStyle;

      // Save and share
      final fileBytes = excel.save();
      if (fileBytes == null) {
        NotifySnackBar.show('Failed to generate Excel file', SnackBarType.Fail);
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'DayEndReport_${reportDate.replaceAll(' ', '_')}_$timestamp.xlsx';
      final filePath = '${directory.path}/$fileName';

      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      final box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Day End Report - $reportDate',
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
}
