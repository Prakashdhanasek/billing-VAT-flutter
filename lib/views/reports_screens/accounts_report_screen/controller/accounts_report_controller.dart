import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/model/bill_fifo_settlement_model.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/model/voucher_report_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class AccountsReportController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _selectedReportType;
  String? get selectedReportType => _selectedReportType;

  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  int? _customerId;
  String? _customerName;
  int? get customerId => _customerId;
  String? get customerName => _customerName;

  int? _branchId;
  int? get branchId => _branchId;

  String? _saleType;
  String? get saleType => _saleType;

  String _voucherType = 'All';
  String get voucherType => _voucherType;

  int? _ledgerId;
  int? get ledgerId => _ledgerId;

  String? _ledgerName;
  String? get ledgerName => _ledgerName;

  int? _expandedIndex;
  int? get expandedIndex => _expandedIndex;

  BillFifoSettlementModel? _billFifoData;
  BillFifoSettlementModel? get billFifoData => _billFifoData;
  List<BillFifoRow> get billFifoRows => _billFifoData?.rows ?? [];

  VoucherReportModel? _voucherReportData;
  VoucherReportModel? get voucherReportData => _voucherReportData;
  List<VoucherReportRow> get voucherRows => _voucherReportData?.rows ?? [];

  final List<String> reportTypes = [
    'Bill Fifo Settlement Report',
    'Voucher Report',
  ];

  bool get hasActiveFilters {
    if (_selectedReportType == 'Voucher Report') {
      return _fromDate != null ||
          _toDate != null ||
          _branchId != null ||
          _voucherType != 'All' ||
          _ledgerId != null;
    }
    return _fromDate != null ||
        _toDate != null ||
        _customerId != null ||
        _branchId != null ||
        _saleType != null;
  }

  bool get hasData {
    if (_selectedReportType == 'Voucher Report') {
      return voucherRows.isNotEmpty;
    }
    return billFifoRows.isNotEmpty;
  }

  void resetAll() {
    _selectedReportType = null;
    _clearAllData();
    notifyListeners();
  }

  void setReportType(String? type) {
    _selectedReportType = type;
    _expandedIndex = null;
    notifyListeners();
  }

  void toggleExpandedIndex(int index) {
    _expandedIndex = (_expandedIndex == index) ? null : index;
    notifyListeners();
  }

  void setFilters({
    DateTime? fromDate,
    DateTime? toDate,
    int? customerId,
    String? customerName,
    int? branchId,
    String? saleType,
    String? voucherType,
    int? ledgerId,
    String? ledgerName,
  }) {
    _fromDate = fromDate;
    _toDate = toDate;
    _customerId = customerId;
    _customerName = customerName;
    _branchId = branchId;
    _saleType = saleType;
    _voucherType = voucherType ?? 'All';
    _ledgerId = ledgerId;
    _ledgerName = ledgerName;
    notifyListeners();
  }

  void resetFilters() {
    _fromDate = null;
    _toDate = null;
    _customerId = null;
    _customerName = null;
    _branchId = null;
    _saleType = null;
    _voucherType = 'All';
    _ledgerId = null;
    _ledgerName = null;
    notifyListeners();
  }

  void clearData() {
    _billFifoData = null;
    _voucherReportData = null;
    _expandedIndex = null;
    _fromDate = null;
    _toDate = null;
    _customerId = null;
    _customerName = null;
    _branchId = null;
    _saleType = null;
    _voucherType = 'All';
    _ledgerId = null;
    _ledgerName = null;
    notifyListeners();
  }

  void _clearAllData() {
    _billFifoData = null;
    _voucherReportData = null;
    _expandedIndex = null;
    _fromDate = null;
    _toDate = null;
    _customerId = null;
    _customerName = null;
    _branchId = null;
    _saleType = null;
    _voucherType = 'All';
    _ledgerId = null;
    _ledgerName = null;
  }

  Future<void> fetchReportData(BuildContext context) async {
    switch (_selectedReportType) {
      case 'Bill Fifo Settlement Report':
        await _fetchBillFifoSettlement(context);
        break;
      case 'Voucher Report':
        await _fetchVoucherReport(context);
        break;
      default:
        _billFifoData = null;
        _voucherReportData = null;
        notifyListeners();
    }
  }

  Future<void> _fetchVoucherReport(BuildContext context) async {
    if (_fromDate == null || _toDate == null || _branchId == null) {
      _voucherReportData = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _voucherReportData = null;
    notifyListeners();

    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;
        final from = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
        final to = DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59, 999);

        final branchRows = await db.select(db.branches).get();
        final branchMap = {
          for (final b in branchRows)
            b.id: (b.branchName?.trim().isNotEmpty == true ? b.branchName!.trim() : 'Branch ${b.id}'),
        };

        final ledgerRows = await db.select(db.ledgers).get();
        final ledgerMap = {for (final l in ledgerRows) l.id: l.title};

        final allRows = <VoucherReportRow>[];

        if (_voucherType == 'All' || _voucherType == 'PaymentVoucher') {
          final paymentHeaders = await (db.select(db.paymentVouchers)
                ..where((t) =>
                    t.branchId.equals(_branchId!) &
                    t.voucherDate.isBiggerOrEqualValue(from) &
                    t.voucherDate.isSmallerOrEqualValue(to)))
              .get();

          for (final header in paymentHeaders) {
            final allEntries = await (db.select(db.paymentVoucherEntries)
                  ..where((e) => e.paymentVoucherId.equals(header.paymentVoucherId)))
                .get();

            final matchedEntries = _ledgerId == null
                ? allEntries
                : allEntries.where((e) => e.ledgerId == _ledgerId).toList();
            if (_ledgerId != null && matchedEntries.isEmpty) continue;

            allRows.add(
              VoucherReportRow(
                voucherType: 'PaymentVoucher',
                voucherId: header.paymentVoucherId,
                voucherNo: header.voucherNo,
                voucherDate: header.voucherDate.toIso8601String(),
                paymentMethod: header.paymentMethod,
                branchName: branchMap[header.branchId] ?? '-',
                totalAmount: header.totalAmount,
                remarks: header.remarks,
                entries: matchedEntries
                    .map(
                      (e) => VoucherReportEntry(
                        ledgerName: ledgerMap[e.ledgerId] ?? '-',
                        narration: e.narration,
                        amount: e.amount,
                      ),
                    )
                    .toList(),
              ),
            );
          }
        }

        if (_voucherType == 'All' || _voucherType == 'ReceiptVoucher') {
          final receiptHeaders = await (db.select(db.receiptVouchers)
                ..where((t) =>
                    t.branchId.equals(_branchId!) &
                    t.voucherDate.isBiggerOrEqualValue(from) &
                    t.voucherDate.isSmallerOrEqualValue(to)))
              .get();

          for (final header in receiptHeaders) {
            final allEntries = await (db.select(db.receiptVoucherEntries)
                  ..where((e) => e.receiptVoucherId.equals(header.receiptVoucherId)))
                .get();

            final matchedEntries = _ledgerId == null
                ? allEntries
                : allEntries.where((e) => e.ledgerId == _ledgerId).toList();
            if (_ledgerId != null && matchedEntries.isEmpty) continue;

            allRows.add(
              VoucherReportRow(
                voucherType: 'ReceiptVoucher',
                voucherId: header.receiptVoucherId,
                voucherNo: header.voucherNo,
                voucherDate: header.voucherDate.toIso8601String(),
                paymentMethod: header.paymentMethod,
                branchName: branchMap[header.branchId] ?? '-',
                totalAmount: header.totalAmount,
                remarks: header.remarks,
                entries: matchedEntries
                    .map(
                      (e) => VoucherReportEntry(
                        ledgerName: ledgerMap[e.ledgerId] ?? '-',
                        narration: e.narration,
                        amount: e.amount,
                      ),
                    )
                    .toList(),
              ),
            );
          }
        }

        allRows.sort((a, b) {
          final aDate = DateTime.tryParse(a.voucherDate ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = DateTime.tryParse(b.voucherDate ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
          final dateCompare = bDate.compareTo(aDate);
          if (dateCompare != 0) return dateCompare;
          return (b.voucherId ?? 0).compareTo(a.voucherId ?? 0);
        });

        final indexedRows = <VoucherReportRow>[];
        for (var i = 0; i < allRows.length; i++) {
          final row = allRows[i];
          indexedRows.add(
            VoucherReportRow(
              slNo: i + 1,
              voucherType: row.voucherType,
              voucherId: row.voucherId,
              voucherNo: row.voucherNo,
              voucherDate: row.voucherDate,
              paymentMethod: row.paymentMethod,
              branchName: row.branchName,
              totalAmount: row.totalAmount,
              remarks: row.remarks,
              entries: row.entries,
            ),
          );
        }

        num totalPayment = 0;
        num totalReceipt = 0;
        for (final row in indexedRows) {
          if (row.voucherType == 'PaymentVoucher') {
            totalPayment += row.totalAmount ?? 0;
          } else if (row.voucherType == 'ReceiptVoucher') {
            totalReceipt += row.totalAmount ?? 0;
          }
        }

        _voucherReportData = VoucherReportModel(
          fromDate: DateFormat('yyyy-MM-dd').format(_fromDate!),
          toDate: DateFormat('yyyy-MM-dd').format(_toDate!),
          branchId: _branchId,
          voucherType: _voucherType,
          ledgerId: _ledgerId,
          ledgerName: _ledgerName,
          totalPaymentAmount: totalPayment,
          totalReceiptAmount: totalReceipt,
          rows: indexedRows,
        );
      } catch (e) {
        log('Offline Voucher Report error: $e');
        _voucherReportData = null;
      }

      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final fromDate = DateFormat('yyyy-MM-dd').format(_fromDate!);
      final toDate = DateFormat('yyyy-MM-dd').format(_toDate!);
      final queryParams = <String>[
        'fromDate=$fromDate',
        'toDate=$toDate',
        'branchId=$_branchId',
        'voucherType=$_voucherType',
      ];
      if (_ledgerId != null) {
        queryParams.add('ledgerId=$_ledgerId');
      }
      final endpoint = '${ApiEndpoint.voucherHistory}?${queryParams.join('&')}';

      final response = await ApiProvider().get(endpoint, requiresAuth: true);
      if (response != null && response is Map<String, dynamic>) {
        _voucherReportData = VoucherReportModel.fromJson(response);
      } else {
        _voucherReportData = null;
      }
    } catch (e) {
      log('Voucher Report error: $e');
      _voucherReportData = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _fetchBillFifoSettlement(BuildContext context) async {
    _isLoading = true;
    _billFifoData = null;
    notifyListeners();

    // ── OFFLINE ─────────────────────────────────────────────────────────
    if (OfflineManager.isOffline) {
      try {
        final db = AppDatabase.instance;

        // Build query on SalesHeaders
        final query = db.select(db.salesHeaders)
          ..where((t) {
            Expression<bool> condition = const Constant(true);

            if (_customerId != null) {
              condition = condition & t.customerId.equals(_customerId!);
            }
            if (_branchId != null) {
              condition = condition & t.branchId.equals(_branchId!);
            }
            if (_saleType != null &&
                _saleType!.isNotEmpty &&
                _saleType != 'all') {
              condition = condition & t.saleType.equals(_saleType!);
            }
            if (_fromDate != null) {
              condition =
                  condition &
                  t.invoiceDate.isBiggerOrEqualValue(_fromDate!);
            }
            if (_toDate != null) {
              final endOfDay = DateTime(
                _toDate!.year,
                _toDate!.month,
                _toDate!.day,
                23,
                59,
                59,
              );
              condition =
                  condition & t.invoiceDate.isSmallerOrEqualValue(endOfDay);
            }
            return condition;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.invoiceDate)]);

        final headers = await query.get();

        // Cache customers & branches to avoid repeated DB hits
        final Map<int, Customer> customerCache = {};
        final Map<int, Branche> branchCache = {};

        Future<Customer?> getCustomer(int? id) async {
          if (id == null) return null;
          if (customerCache.containsKey(id)) return customerCache[id];
          final c = await (db.select(db.customers)
                ..where((c) => c.id.equals(id)))
              .getSingleOrNull();
          if (c != null) customerCache[id] = c;
          return c;
        }

        Future<Branche?> getBranch(int? id) async {
          if (id == null) return null;
          if (branchCache.containsKey(id)) return branchCache[id];
          final b = await (db.select(db.branches)
                ..where((b) => b.id.equals(id)))
              .getSingleOrNull();
          if (b != null) branchCache[id] = b;
          return b;
        }

        final List<BillFifoRow> rows = [];
        double totalDebit = 0;
        double totalCredit = 0;
        double totalSettled = 0;
        double totalUnsettled = 0;
        double runningBalance = 0;
        String? partyName;

        final now = DateTime.now();

        for (final h in headers) {
          final customer = await getCustomer(h.customerId);
          final branch = await getBranch(h.branchId);

          if (customer != null && partyName == null) {
            partyName = customer.name;
          }

          final amountD = h.total ?? 0.0;
          final settled = h.paidAmount;
          final unsettled = h.balanceAmount;
          final invoiceDate = h.invoiceDate;
          final ageing = invoiceDate != null
              ? now.difference(invoiceDate).inDays
              : 0;

          runningBalance += amountD - settled;

          totalDebit += amountD;
          totalSettled += settled;
          totalUnsettled += unsettled;

          rows.add(BillFifoRow(
            vchType: h.saleType ?? 'sale',
            vchDate: invoiceDate?.toIso8601String(),
            party: customer?.name ?? 'Walk-in Customer',
            area: branch?.branchName,
            billNo: h.invoiceNumber ?? h.billNo,
            billAgeing: ageing,
            creditDays: 0,
            delayDays: ageing > 0 ? ageing : 0,
            amountD: amountD,
            amountC: 0,
            settledAmount: settled,
            unsettledAmount: unsettled,
            ledgerBalance: runningBalance,
          ));
        }

        _billFifoData = BillFifoSettlementModel(
          partyName: partyName ?? (_customerName ?? ''),
          totalDebit: totalDebit,
          totalCredit: totalCredit,
          totalSettled: totalSettled,
          totalUnsettled: totalUnsettled,
          rows: rows,
        );

        log('Offline Bill Fifo: ${rows.length} rows');
      } catch (e) {
        log('Offline Bill Fifo error: $e');
        _billFifoData = null;
      }

      _isLoading = false;
      notifyListeners();
      return;
    }

    // ── ONLINE ──────────────────────────────────────────────────────────
    try {
      String endpoint = ApiEndpoint.billFifoSettlement;
      final List<String> params = [];

      if (_customerId != null) params.add('customerId=$_customerId');
      if (_branchId != null) params.add('branchId=$_branchId');
      if (_saleType != null && _saleType!.isNotEmpty && _saleType != 'all') {
        params.add('saleType=$_saleType');
      }
      if (_fromDate != null) {
        params.add(
          'fromDate=${_fromDate!.year}-${_fromDate!.month.toString().padLeft(2, '0')}-${_fromDate!.day.toString().padLeft(2, '0')}',
        );
      }
      if (_toDate != null) {
        params.add(
          'toDate=${_toDate!.year}-${_toDate!.month.toString().padLeft(2, '0')}-${_toDate!.day.toString().padLeft(2, '0')}',
        );
      }

      if (params.isNotEmpty) {
        endpoint = '$endpoint?${params.join('&')}';
      }

      log('Bill Fifo Settlement API: $endpoint');

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null) {
        _billFifoData = BillFifoSettlementModel.fromJson(
          response as Map<String, dynamic>,
        );
        log('Bill Fifo Settlement loaded: ${billFifoRows.length} rows');
      } else {
        _billFifoData = null;
        log('No bill fifo data received');
      }
    } catch (e) {
      log('Error fetching Bill Fifo Settlement: $e');
      _billFifoData = null;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> exportToExcel({required BuildContext context}) async {
    if (_selectedReportType == 'Voucher Report') {
      if (_voucherReportData == null || voucherRows.isEmpty) {
        NotifySnackBar.show('No data to export', SnackBarType.Fail);
        return;
      }
      try {
        final excel = Excel.createExcel();
        final Sheet sheet = excel['Voucher Report'];
        excel.delete('Sheet1');

        sheet.appendRow([
          TextCellValue('Ledger Name'),
          TextCellValue(_voucherReportData!.ledgerName ?? _ledgerName ?? ''),
        ]);
        sheet.appendRow([
          TextCellValue('Total Payment'),
          DoubleCellValue((_voucherReportData!.totalPaymentAmount ?? 0).toDouble()),
        ]);
        sheet.appendRow([
          TextCellValue('Total Receipt'),
          DoubleCellValue((_voucherReportData!.totalReceiptAmount ?? 0).toDouble()),
        ]);
        sheet.appendRow([TextCellValue('')]);

        sheet.appendRow([
          TextCellValue('Voucher Type'),
          TextCellValue('Voucher No'),
          TextCellValue('Voucher Date'),
          TextCellValue('Ledger Name'),
          TextCellValue('Amount'),
          TextCellValue('Payment Method'),
          TextCellValue('Branch'),
          TextCellValue('Remarks'),
        ]);

        final fmt = DateFormat('dd/MM/yyyy');
        for (final row in voucherRows) {
          DateTime? parsedDate;
          try {
            if (row.voucherDate != null) {
              parsedDate = DateTime.parse(row.voucherDate!);
            }
          } catch (_) {}

          final ledgerText = row.entries.isNotEmpty
              ? (row.entries.first.ledgerName ?? '-')
              : '-';

          sheet.appendRow([
            TextCellValue(row.voucherType ?? ''),
            TextCellValue(row.voucherNo ?? ''),
            TextCellValue(parsedDate != null ? fmt.format(parsedDate) : (row.voucherDate ?? '')),
            TextCellValue(ledgerText),
            DoubleCellValue((row.totalAmount ?? 0).toDouble()),
            TextCellValue(row.paymentMethod ?? ''),
            TextCellValue(row.branchName ?? ''),
            TextCellValue(row.remarks ?? ''),
          ]);
        }

        final bytes = excel.encode();
        if (bytes == null) {
          NotifySnackBar.show('Failed to generate Excel file', SnackBarType.Fail);
          return;
        }

        final directory = await getTemporaryDirectory();
        final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
        final file = File('${directory.path}/VoucherReport_$timestamp.xlsx');
        await file.writeAsBytes(bytes);

        await Share.shareXFiles([XFile(file.path)], text: 'Voucher Report');
      } catch (e) {
        log('Export error: $e');
        NotifySnackBar.show('Export failed: $e', SnackBarType.Fail);
      }
      return;
    }

    if (_billFifoData == null || billFifoRows.isEmpty) {
      NotifySnackBar.show('No data to export', SnackBarType.Fail);
      return;
    }

    try {
      final excel = Excel.createExcel();
      final Sheet sheet = excel['Bill Fifo Settlement'];
      excel.delete('Sheet1');

      // Summary rows
      sheet.appendRow([
        TextCellValue('Party Name'),
        TextCellValue(_billFifoData!.partyName ?? ''),
      ]);
      sheet.appendRow([
        TextCellValue('Total Debit'),
        DoubleCellValue((_billFifoData!.totalDebit ?? 0).toDouble()),
      ]);
      sheet.appendRow([
        TextCellValue('Total Credit'),
        DoubleCellValue((_billFifoData!.totalCredit ?? 0).toDouble()),
      ]);
      sheet.appendRow([
        TextCellValue('Total Settled'),
        DoubleCellValue((_billFifoData!.totalSettled ?? 0).toDouble()),
      ]);
      sheet.appendRow([
        TextCellValue('Total Unsettled'),
        DoubleCellValue((_billFifoData!.totalUnsettled ?? 0).toDouble()),
      ]);
      sheet.appendRow([TextCellValue('')]);

      // Header
      sheet.appendRow([
        TextCellValue('Vch Type'),
        TextCellValue('Date'),
        TextCellValue('Party'),
        TextCellValue('Bill No'),
        TextCellValue('Area'),
        TextCellValue('Bill Ageing'),
        TextCellValue('Credit Days'),
        TextCellValue('Delay Days'),
        TextCellValue('Debit'),
        TextCellValue('Credit'),
        TextCellValue('Settled'),
        TextCellValue('Unsettled'),
        TextCellValue('Ledger Balance'),
      ]);

      final fmt = DateFormat('dd/MM/yyyy');
      for (final row in billFifoRows) {
        DateTime? parsedDate;
        try {
          if (row.vchDate != null) {
            parsedDate = DateTime.parse(row.vchDate!);
          }
        } catch (_) {}

        sheet.appendRow([
          TextCellValue(row.vchType ?? ''),
          TextCellValue(parsedDate != null ? fmt.format(parsedDate) : (row.vchDate ?? '')),
          TextCellValue(row.party ?? ''),
          TextCellValue(row.billNo ?? ''),
          TextCellValue(row.area ?? ''),
          IntCellValue(row.billAgeing ?? 0),
          IntCellValue(row.creditDays ?? 0),
          IntCellValue(row.delayDays ?? 0),
          DoubleCellValue((row.amountD ?? 0).toDouble()),
          DoubleCellValue((row.amountC ?? 0).toDouble()),
          DoubleCellValue((row.settledAmount ?? 0).toDouble()),
          DoubleCellValue((row.unsettledAmount ?? 0).toDouble()),
          DoubleCellValue((row.ledgerBalance ?? 0).toDouble()),
        ]);
      }

      final bytes = excel.encode();
      if (bytes == null) {
        NotifySnackBar.show('Failed to generate Excel file', SnackBarType.Fail);
        return;
      }

      final directory = await getTemporaryDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${directory.path}/BillFifoSettlement_$timestamp.xlsx');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Bill Fifo Settlement Report',
      );
    } catch (e) {
      log('Export error: $e');
      NotifySnackBar.show('Export failed: $e', SnackBarType.Fail);
    }
  }
}
