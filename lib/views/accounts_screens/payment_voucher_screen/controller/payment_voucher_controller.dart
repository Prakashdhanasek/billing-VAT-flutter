import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/model/GetAllLedgerByBranch_model.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/model/GetAllLedgerByFilter_model.dart';
import 'package:drift/drift.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class PaymentVoucherController extends ChangeNotifier {

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllLedgerByBranch = [];
    _getAllLedgerByFilter = [];
    notifyListeners();
  }

  Future<bool> createPaymentVoucher({
    required BuildContext context,
    required int branchId,
    required DateTime voucherDate,
    required String paymentMethod,
    required String transactionType,
    String? remarks,
    required List<Map<String, dynamic>> entries,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = storeIdStr != null ? int.tryParse(storeIdStr) ?? 0 : 0;
        // Generate voucher number
        final existing = await db.select(db.paymentVouchers).get();
        final seq = (existing.length + 1).toString().padLeft(3, '0');
        final voucherNo = 'PV$seq';
        final now = DateTime.now();
        // Find payment ledger (Cash or Bank) by group name match
        final allLedgers = await db.select(db.ledgers).get();
        final allGroups = await db.select(db.accountGroups).get();
        final groupMap = {for (final g in allGroups) g.id: g.groupName};
        final paymentLedger = allLedgers.firstWhere(
          (l) => l.branchId == branchId &&
              (groupMap[l.accountGroupId]?.toLowerCase().contains(paymentMethod.toLowerCase()) ?? false),
          orElse: () => allLedgers.isNotEmpty ? allLedgers.first : allLedgers.first,
        );
        final totalAmount = entries.fold<double>(
          0.0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0.0));
        final headerId = await db.into(db.paymentVouchers).insert(
          PaymentVouchersCompanion(
            storeId: Value(storeId),
            branchId: Value(branchId),
            voucherNo: Value(voucherNo),
            voucherDate: Value(voucherDate),
            paymentMethod: Value(paymentMethod),
            transactionType: Value(transactionType),
            paymentLedgerId: Value(paymentLedger.id),
            totalAmount: Value(totalAmount),
            remarks: Value(remarks),
            createdDate: Value(now),
          ),
        );
        final entryCompanions = entries.map((e) => PaymentVoucherEntriesCompanion(
              paymentVoucherId: Value(headerId),
              ledgerId: Value((e['ledgerId'] as num).toInt()),
              narration: Value(e['narration'] as String?),
              amount: Value((e['amount'] as num?)?.toDouble() ?? 0.0),
            )).toList();
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.paymentVoucherEntries, entryCompanions);
        });
        log('Offline createPaymentVoucher voucherNo=$voucherNo headerId=$headerId');
        NotifySnackBar.show('Payment voucher created successfully', SnackBarType.Success);
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline createPaymentVoucher error ---> $_errorMessage');
        NotifySnackBar.show(_errorMessage ?? 'Failed to create payment voucher', SnackBarType.Fail);
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      
      final response = await apiProvider.post(
        "/api/PaymentVoucher",
        body: {
          "branchId": branchId,
          "voucherDate": voucherDate.toIso8601String(),
          "paymentMethod": paymentMethod,
          "transactionType": transactionType,
          "remarks": remarks,
          "entries": entries,
        },
        requiresAuth: true,
      );

      log("Payment voucher created response ---> ${jsonEncode(response)}");
      
      NotifySnackBar.show(
        "Payment voucher created successfully",
        SnackBarType.Success,
      );
      return true;

    } catch (e) {
      _errorMessage = e.toString();
      log("Payment voucher create error ---> $_errorMessage");
      NotifySnackBar.show(
        _errorMessage ?? "Failed to create payment voucher",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }




  // list ledger by branch 


  List<GetAllLedgerByBranch> _getAllLedgerByBranch = [];
  List<GetAllLedgerByBranch> get getAllLedgerByBranch => _getAllLedgerByBranch;

  Future<void> fetchAllLedgerByBranch({required BuildContext context, required int branchId}) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _getAllLedgerByBranch = [];
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allLedgers = await db.select(db.ledgers).get();
        final allGroups = await db.select(db.accountGroups).get();
        final groupMap = {for (final g in allGroups) g.id: g.groupName};
        final branchLedgers = allLedgers.where((l) => l.branchId == branchId || l.branchId == null).toList();
        _getAllLedgerByBranch = branchLedgers.map((l) => GetAllLedgerByBranch(
              id: l.id,
              ledgerCode: l.ledgerCode,
              title: l.title,
              accountGroupId: l.accountGroupId,
              accountGroupName: groupMap[l.accountGroupId],
              branchId: l.branchId,
            )).toList();
        log('Offline fetchAllLedgerByBranch count ---> ${_getAllLedgerByBranch.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchAllLedgerByBranch error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getAllLedgerByBranch = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Ledger/branch/$branchId", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getAllLedgerByBranch = getAllLedgerByBranchFromJson(jsonString);

      log("_getAllLedgerByBranch count ---> ${_getAllLedgerByBranch.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllLedgerByBranch error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

   // list ledger by filter


 List<GetAllLedgerByFilter> _getAllLedgerByFilter = [];
  List<GetAllLedgerByFilter> get getAllLedgerByFilter => _getAllLedgerByFilter;

  Future<void> fetchAllLedgerByFilter({required BuildContext context, required int branchId,required String type, }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _getAllLedgerByFilter = [];
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final allLedgers = await db.select(db.ledgers).get();
        final allGroups = await db.select(db.accountGroups).get();
        final groupMap = {for (final g in allGroups) g.id: g.groupName};
        final ledgerMap = {for (final l in allLedgers) l.id: l};

        if (type == 'Vendor') {
          // Return ledgers linked to actual Vendors
          final vendors = await db.select(db.vendors).get();
          final result = <GetAllLedgerByFilter>[];
          for (final v in vendors) {
            if (v.ledgerId != null && ledgerMap.containsKey(v.ledgerId)) {
              final l = ledgerMap[v.ledgerId!]!;
              result.add(GetAllLedgerByFilter(
                id: l.id,
                ledgerCode: v.vendorCode,
                title: v.vendorName,
                accountGroupId: l.accountGroupId,
                accountGroupName: groupMap[l.accountGroupId],
                branchId: l.branchId,
              ));
            } else {
              // No linked ledger — expose vendor directly as a virtual ledger entry
              result.add(GetAllLedgerByFilter(
                id: v.id,
                ledgerCode: v.vendorCode,
                title: v.vendorName,
                accountGroupId: null,
                accountGroupName: 'Sundry Creditors',
                branchId: branchId,
              ));
            }
          }
          _getAllLedgerByFilter = result;
        } else if (type == 'Customer') {
          // Return ledgers linked to actual Customers
          final customers = await db.select(db.customers).get();
          final result = <GetAllLedgerByFilter>[];
          for (final c in customers) {
            if (c.ledgerId != null && ledgerMap.containsKey(c.ledgerId)) {
              final l = ledgerMap[c.ledgerId!]!;
              result.add(GetAllLedgerByFilter(
                id: l.id,
                ledgerCode: null,
                title: c.name,
                accountGroupId: l.accountGroupId,
                accountGroupName: groupMap[l.accountGroupId],
                branchId: l.branchId,
              ));
            } else {
              result.add(GetAllLedgerByFilter(
                id: c.id,
                ledgerCode: c.customersId,
                title: c.name,
                accountGroupId: null,
                accountGroupName: 'Sundry Debtors',
                branchId: branchId,
              ));
            }
          }
          _getAllLedgerByFilter = result;
        } else {
          // All — return all ledgers for branch
          final branchLedgers = allLedgers.where((l) => l.branchId == branchId || l.branchId == null).toList();
          _getAllLedgerByFilter = branchLedgers.map((l) => GetAllLedgerByFilter(
                id: l.id,
                ledgerCode: l.ledgerCode,
                title: l.title,
                accountGroupId: l.accountGroupId,
                accountGroupName: groupMap[l.accountGroupId],
                branchId: l.branchId,
              )).toList();
        }
        log('Offline fetchAllLedgerByFilter type=$type count ---> ${_getAllLedgerByFilter.length}');
      } catch (e) {
        _errorMessage = e.toString();
        log('Offline fetchAllLedgerByFilter error ---> $_errorMessage');
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getAllLedgerByFilter = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Ledger/filter?branchId=$branchId&type=$type", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getAllLedgerByFilter = getAllLedgerByFilterFromJson(jsonString);

      log("_getAllLedgerByFilter count ---> ${_getAllLedgerByFilter.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllLedgerByFilter error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }







}

