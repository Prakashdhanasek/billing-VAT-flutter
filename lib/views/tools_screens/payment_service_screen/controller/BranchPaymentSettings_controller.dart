import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart' hide PosTerminal, UpiAccount;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/model/GetAllBranchPaymentSettings_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class BranchpaymentsettingsController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  //---------api get  BranchPaymentSettings-----------

  List<GetBranchPaymentSettings> _getBranchPaymentSettings = [];
  List<GetBranchPaymentSettings> get getBranchPaymentSettings =>
      _getBranchPaymentSettings;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getBranchPaymentSettings = [];
    notifyListeners();
  }

  Future<void> fetchBranchPaymentSettings({
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) {
      // Offline: build from local DB (pos_terminals + upi_accounts)
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        final branches = await dao.getAllBranches();
        _getBranchPaymentSettings = await Future.wait(
          branches.map((branch) async {
            final posTerminals = await dao.getPosTerminals(branch.id);
            final upiAccounts = await dao.getUpiAccounts(branch.id);
            return GetBranchPaymentSettings(
              branchId: branch.id,
              branchName: branch.branchName,
              selectedPosTerminal: posTerminals
                  .where((t) => t.isDefault)
                  .map((t) => t.terminalName)
                  .firstOrNull,
              selectedUpi: upiAccounts
                  .where((u) => u.isDefault)
                  .map((u) => u.upiId)
                  .firstOrNull,
              posTerminals: posTerminals
                  .map((t) => PosTerminal(
                        id: t.id,
                        terminalName: t.terminalName,
                        isDefault: t.isDefault,
                      ))
                  .toList(),
              upiAccounts: upiAccounts
                  .map((u) => UpiAccount(
                        id: u.id,
                        upiId: u.upiId,
                        accountName: u.accountName,
                        isDefault: u.isDefault,
                      ))
                  .toList(),
            );
          }),
        );
        log('fetchBranchPaymentSettings offline: ${_getBranchPaymentSettings.length} branches');
      } catch (e) {
        _errorMessage = e.toString();
        log('fetchBranchPaymentSettings offline error: $e');
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getBranchPaymentSettings = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/BranchPaymentSettings",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getBranchPaymentSettings = getBranchPaymentSettingsFromJson(jsonString);

      log(
        "_getBranchPaymentSettings count ---> ${_getBranchPaymentSettings.length}",
      );
    } catch (e) {
      _errorMessage = e.toString();
      log("_getBranchPaymentSettings error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Add POS Terminal
  Future<bool> addPosTerminal({
    required int branchId,
    required String terminalName,
    bool isDefault = false,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '0') ?? 0;
        final dao = StoreDataDao(AppDatabase.instance);
        final newId = await dao.insertPosTerminal(PosTerminalsCompanion(
          branchId: Value(branchId),
          storeId: Value(storeId),
          terminalName: Value(terminalName),
          isDefault: Value(isDefault),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ));
        if (isDefault) {
          await dao.setPosTerminalDefault(branchId, newId);
        }
        log('POS Terminal added to local DB (offline): $terminalName');
        NotifySnackBar.show('POS Terminal added successfully', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Add POS Terminal offline error: $e');
        NotifySnackBar.show('Failed to add POS Terminal', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/BranchPaymentSettings/pos-terminal",
        body: {
          "branchId": branchId,
          "terminalName": terminalName,
          "isDefault": isDefault,
        },
        requiresAuth: true,
      );

      if (response != null) {
        log("POS Terminal added successfully");
        NotifySnackBar.show(
          "POS Terminal added successfully",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Add POS Terminal error: $e");
      NotifySnackBar.show("Failed to add POS Terminal", SnackBarType.Fail);
      return false;
    }
  }

  // Add UPI Account
  Future<bool> addUpiAccount({
    required int branchId,
    required String upiId,
    required String accountName,
    bool isDefault = false,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '0') ?? 0;
        final dao = StoreDataDao(AppDatabase.instance);
        final newId = await dao.insertUpiAccount(UpiAccountsCompanion(
          branchId: Value(branchId),
          storeId: Value(storeId),
          upiId: Value(upiId),
          accountName: Value(accountName),
          isDefault: Value(isDefault),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ));
        if (isDefault) {
          await dao.setUpiAccountDefault(branchId, newId);
        }
        log('UPI Account added to local DB (offline): $upiId');
        NotifySnackBar.show('UPI Account added successfully', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Add UPI Account offline error: $e');
        NotifySnackBar.show('Failed to add UPI Account', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/BranchPaymentSettings/upi-account",
        body: {
          "branchId": branchId,
          "upiId": upiId,
          "accountName": accountName,
          "isDefault": isDefault,
        },
        requiresAuth: true,
      );

      if (response != null) {
        log("UPI Account added successfully");
        NotifySnackBar.show(
          "UPI Account added successfully",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Add UPI Account error: $e");
      NotifySnackBar.show("Failed to add UPI Account", SnackBarType.Fail);
      return false;
    }
  }

  // Set Default POS Terminal
  Future<bool> setPosTerminalDefault({
    required int branchId,
    required int posTerminalId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.setPosTerminalDefault(branchId, posTerminalId);
        NotifySnackBar.show('Default POS Terminal updated', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Set POS Terminal Default offline error: $e');
        NotifySnackBar.show('Failed to update default', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "/api/BranchPaymentSettings/pos-terminal-set-default",
        body: {"branchId": branchId, "posTerminalId": posTerminalId},
        requiresAuth: true,
      );

      if (response != null) {
        log("POS Terminal default updated successfully");
        NotifySnackBar.show(
          "Default POS Terminal updated",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Set POS Terminal Default error: $e");
      NotifySnackBar.show("Failed to update default", SnackBarType.Fail);
      return false;
    }
  }

  // Set Default UPI Account
  Future<bool> setUpiAccountDefault({
    required int branchId,
    required int upiAccountId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.setUpiAccountDefault(branchId, upiAccountId);
        NotifySnackBar.show('Default UPI Account updated', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Set UPI Account Default offline error: $e');
        NotifySnackBar.show('Failed to update default', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "/api/BranchPaymentSettings/upi-account-set-default",
        body: {"branchId": branchId, "upiAccountId": upiAccountId},
        requiresAuth: true,
      );

      if (response != null) {
        log("UPI Account default updated successfully");
        NotifySnackBar.show(
          "Default UPI Account updated",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Set UPI Account Default error: $e");
      NotifySnackBar.show("Failed to update default", SnackBarType.Fail);
      return false;
    }
  }

  // Update local state for POS Terminal default
  void updatePosTerminalDefault({
    required int branchIndex,
    required int terminalId,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    final branch = _getBranchPaymentSettings[branchIndex];
    if (branch.posTerminals != null) {
      for (var terminal in branch.posTerminals!) {
        terminal.isDefault = terminal.id == terminalId;
      }
    }
    notifyListeners();
  }

  // Update local state for UPI Account default
  void updateUpiAccountDefault({
    required int branchIndex,
    required int upiAccountId,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    final branch = _getBranchPaymentSettings[branchIndex];
    if (branch.upiAccounts != null) {
      for (var upiAccount in branch.upiAccounts!) {
        upiAccount.isDefault = upiAccount.id == upiAccountId;
      }
    }
    notifyListeners();
  }

  // Add POS Terminal to local list
  void addPosTerminalToLocal({
    required int branchIndex,
    required PosTerminal terminal,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    _getBranchPaymentSettings[branchIndex].posTerminals ??= [];
    _getBranchPaymentSettings[branchIndex].posTerminals!.add(terminal);
    notifyListeners();
  }

  // Add UPI Account to local list
  void addUpiAccountToLocal({
    required int branchIndex,
    required UpiAccount upiAccount,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    _getBranchPaymentSettings[branchIndex].upiAccounts ??= [];
    _getBranchPaymentSettings[branchIndex].upiAccounts!.add(upiAccount);
    notifyListeners();
  }

  // Delete POS Terminal
  Future<bool> deletePosTerminal({required int terminalId}) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.deletePosTerminal(terminalId);
        NotifySnackBar.show('POS Terminal deleted successfully', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Delete POS Terminal offline error: $e');
        NotifySnackBar.show('Failed to delete POS Terminal', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.delete(
        "/api/BranchPaymentSettings/pos-terminal/$terminalId",
        requiresAuth: true,
      );

      if (response != null) {
        log("POS Terminal deleted successfully");
        NotifySnackBar.show(
          "POS Terminal deleted successfully",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Delete POS Terminal error: $e");
      NotifySnackBar.show("Failed to delete POS Terminal", SnackBarType.Fail);
      return false;
    }
  }

  // Delete UPI Account
  Future<bool> deleteUpiAccount({required int upiAccountId}) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.deleteUpiAccount(upiAccountId);
        NotifySnackBar.show('UPI Account deleted successfully', SnackBarType.Success);
        return true;
      } catch (e) {
        log('Delete UPI Account offline error: $e');
        NotifySnackBar.show('Failed to delete UPI Account', SnackBarType.Fail);
        return false;
      }
    }
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.delete(
        "/api/BranchPaymentSettings/upi-account/$upiAccountId",
        requiresAuth: true,
      );

      if (response != null) {
        log("UPI Account deleted successfully");
        NotifySnackBar.show(
          "UPI Account deleted successfully",
          SnackBarType.Success,
        );
        return true;
      }
      return false;
    } catch (e) {
      log("Delete UPI Account error: $e");
      NotifySnackBar.show("Failed to delete UPI Account", SnackBarType.Fail);
      return false;
    }
  }

  // Remove POS Terminal from local list
  void removePosTerminalFromLocal({
    required int branchIndex,
    required int terminalId,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    _getBranchPaymentSettings[branchIndex].posTerminals?.removeWhere(
      (terminal) => terminal.id == terminalId,
    );
    notifyListeners();
  }

  // Remove UPI Account from local list
  void removeUpiAccountFromLocal({
    required int branchIndex,
    required int upiAccountId,
  }) {
    if (branchIndex < 0 || branchIndex >= _getBranchPaymentSettings.length)
      return;

    _getBranchPaymentSettings[branchIndex].upiAccounts?.removeWhere(
      (upiAccount) => upiAccount.id == upiAccountId,
    );
    notifyListeners();
  }
}
