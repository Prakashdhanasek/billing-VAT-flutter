import 'package:accounting_flutter/model/response_model/master_reponse_model/voucher_history_report_model.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class VoucherHistoryController extends ChangeNotifier {
  bool _isLoading = false;
  VoucherHistoryReportModel? _report;
  DateTime? _fromDate;
  DateTime? _toDate;
  int? _branchId;
  String _voucherType = 'All';

  bool get isLoading => _isLoading;
  VoucherHistoryReportModel? get report => _report;
  List<VoucherHistoryRow> get rows => _report?.rows ?? [];
  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;
  int? get branchId => _branchId;
  String get voucherType => _voucherType;
  num get totalPaymentAmount => _report?.totalPaymentAmount ?? 0;
  num get totalReceiptAmount => _report?.totalReceiptAmount ?? 0;

  bool get hasActiveFilters =>
      _fromDate != null || _toDate != null || _branchId != null || _voucherType != 'All';

  void resetData() {
    _isLoading = false;
    _report = null;
    _fromDate = null;
    _toDate = null;
    _branchId = null;
    _voucherType = 'All';
    notifyListeners();
  }

  void setFilters({
    DateTime? fromDate,
    DateTime? toDate,
    int? branchId,
    String? voucherType,
  }) {
    _fromDate = fromDate;
    _toDate = toDate;
    _branchId = branchId;
    _voucherType = voucherType ?? 'All';
    notifyListeners();
  }

  Future<void> fetchVoucherHistory({required BuildContext context}) async {
    if (_fromDate == null || _toDate == null || _branchId == null) {
      NotifySnackBar.show('Please select date range and branch', SnackBarType.Fail);
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        await _fetchVoucherHistoryOffline();
        _isLoading = false;
        notifyListeners();
        return;
      }

      final fromDate = DateFormat('yyyy-MM-dd').format(_fromDate!);
      final toDate = DateFormat('yyyy-MM-dd').format(_toDate!);
      final endpoint =
          '${ApiEndpoint.voucherHistory}?fromDate=$fromDate&toDate=$toDate&branchId=$_branchId&voucherType=$_voucherType';

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _report = VoucherHistoryReportModel.fromJson(response);
      } else {
        _report = null;
        NotifySnackBar.show('No voucher history found', SnackBarType.Fail);
      }
    } catch (_) {
      _report = null;
      NotifySnackBar.show('Failed to fetch voucher history', SnackBarType.Fail);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _fetchVoucherHistoryOffline() async {
    final db = AppDatabase.instance;

    final from = DateTime(_fromDate!.year, _fromDate!.month, _fromDate!.day);
    final to = DateTime(_toDate!.year, _toDate!.month, _toDate!.day, 23, 59, 59, 999);

    final branchRows = await db.select(db.branches).get();
    final branchMap = {
      for (final b in branchRows) b.id: (b.branchName?.trim().isNotEmpty == true ? b.branchName!.trim() : 'Branch ${b.id}'),
    };

    final ledgerRows = await db.select(db.ledgers).get();
    final ledgerMap = {for (final l in ledgerRows) l.id: l.title};

    final allRows = <VoucherHistoryRow>[];

    if (_voucherType == 'All' || _voucherType == 'PaymentVoucher') {
      final paymentHeaders = await (db.select(db.paymentVouchers)
            ..where((t) =>
                t.branchId.equals(_branchId!) &
                t.voucherDate.isBiggerOrEqualValue(from) &
                t.voucherDate.isSmallerOrEqualValue(to)))
          .get();

      for (final header in paymentHeaders) {
        final entries = await (db.select(db.paymentVoucherEntries)
              ..where((e) => e.paymentVoucherId.equals(header.paymentVoucherId)))
            .get();

        allRows.add(
          VoucherHistoryRow(
            voucherType: 'PaymentVoucher',
            voucherId: header.paymentVoucherId,
            voucherNo: header.voucherNo,
            voucherDate: header.voucherDate.toIso8601String(),
            paymentMethod: header.paymentMethod,
            branchName: branchMap[header.branchId] ?? '-',
            totalAmount: header.totalAmount,
            remarks: header.remarks,
            entries: entries
                .map(
                  (e) => VoucherHistoryEntry(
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
        final entries = await (db.select(db.receiptVoucherEntries)
              ..where((e) => e.receiptVoucherId.equals(header.receiptVoucherId)))
            .get();

        allRows.add(
          VoucherHistoryRow(
            voucherType: 'ReceiptVoucher',
            voucherId: header.receiptVoucherId,
            voucherNo: header.voucherNo,
            voucherDate: header.voucherDate.toIso8601String(),
            paymentMethod: header.paymentMethod,
            branchName: branchMap[header.branchId] ?? '-',
            totalAmount: header.totalAmount,
            remarks: header.remarks,
            entries: entries
                .map(
                  (e) => VoucherHistoryEntry(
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

    final indexedRows = <VoucherHistoryRow>[];
    for (var i = 0; i < allRows.length; i++) {
      final row = allRows[i];
      indexedRows.add(
        VoucherHistoryRow(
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

    _report = VoucherHistoryReportModel(
      fromDate: DateFormat('yyyy-MM-dd').format(_fromDate!),
      toDate: DateFormat('yyyy-MM-dd').format(_toDate!),
      branchId: _branchId,
      voucherType: _voucherType,
      totalPaymentAmount: totalPayment,
      totalReceiptAmount: totalReceipt,
      rows: indexedRows,
    );
  }

  Future<void> deleteVoucher({
    required BuildContext context,
    required VoucherHistoryRow row,
  }) async {
    if (row.voucherId == null) {
      NotifySnackBar.show('Invalid voucher ID', SnackBarType.Fail);
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        if (row.voucherType == 'PaymentVoucher') {
          await db.transaction(() async {
            await (db.delete(db.paymentVoucherEntries)
                  ..where((t) => t.paymentVoucherId.equals(row.voucherId!)))
                .go();
            await (db.delete(db.paymentVouchers)
                  ..where((t) => t.paymentVoucherId.equals(row.voucherId!)))
                .go();
          });
        } else if (row.voucherType == 'ReceiptVoucher') {
          await db.transaction(() async {
            await (db.delete(db.receiptVoucherEntries)
                  ..where((t) => t.receiptVoucherId.equals(row.voucherId!)))
                .go();
            await (db.delete(db.receiptVouchers)
                  ..where((t) => t.receiptVoucherId.equals(row.voucherId!)))
                .go();
          });
        } else {
          _isLoading = false;
          notifyListeners();
          NotifySnackBar.show('Unsupported voucher type', SnackBarType.Fail);
          return;
        }

        NotifySnackBar.show('Voucher deleted successfully', SnackBarType.Success);
        await fetchVoucherHistory(context: context);
      } else {
        String endpoint;
        if (row.voucherType == 'PaymentVoucher') {
          endpoint = '${ApiEndpoint.paymentVoucher}/${row.voucherId}';
        } else if (row.voucherType == 'ReceiptVoucher') {
          endpoint = '${ApiEndpoint.receiptVoucher}/${row.voucherId}';
        } else {
          _isLoading = false;
          notifyListeners();
          NotifySnackBar.show('Unsupported voucher type', SnackBarType.Fail);
          return;
        }

        final response = await ApiProvider().delete(endpoint, requiresAuth: true);
        if (response != null) {
          NotifySnackBar.show('Voucher deleted successfully', SnackBarType.Success);
          await fetchVoucherHistory(context: context);
        } else {
          _isLoading = false;
          notifyListeners();
          NotifySnackBar.show('Failed to delete voucher', SnackBarType.Fail);
        }
      }
    } catch (_) {
      _isLoading = false;
      notifyListeners();
      NotifySnackBar.show('Failed to delete voucher', SnackBarType.Fail);
    }
  }
}
