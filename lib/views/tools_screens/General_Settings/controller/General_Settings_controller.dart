import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/model/GetallGeneralSettings_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class GeneralSettingsController extends ChangeNotifier{


  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;



    //---------api get  GeneralSettings-----------

  List<GetallGeneralSettings> _getGeneralSettings = [];
  List<GetallGeneralSettings> get getGeneralSettings => _getGeneralSettings;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getGeneralSettings = [];
    notifyListeners();
  }

  Future<void> fetchGeneralSettings({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Skip network check entirely when offline mode is active
      bool hasInternet = false;
      if (!OfflineManager.isOffline) {
        try {
          final result = await InternetAddress.lookup('www.google.com');
          hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        } catch (_) {}
      }

      if (hasInternet) {
        // Try API first
        final apiProvider = ApiProvider();
        final response = await apiProvider.get("/api/GeneralSettings", requiresAuth: true);

        if (response != null && response is List) {
          final jsonString = jsonEncode(response);
          _getGeneralSettings = getallGeneralSettingsFromJson(jsonString);

          // Save to local DB for offline use
          await _saveSettingsToLocalDb(_getGeneralSettings);
        } else {
          _getGeneralSettings = [];
        }
      } else {
        // Offline: load from local DB
        await _loadSettingsFromLocalDb();
      }

      log("_getGeneralSettings count ---> ${_getGeneralSettings.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getGeneralSettings error ---> $_errorMessage");
      // Fall back to local DB on any error
      await _loadSettingsFromLocalDb();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveSettingsToLocalDb(List<GetallGeneralSettings> settingsList) async {
    try {
      final db = AppDatabase.instance;
      for (final s in settingsList) {
        if (s.branchId == null) continue;
        // Delete existing row for this branch to avoid duplicates
        await (db.delete(db.generalSettingsTable)
          ..where((t) => t.branchId.equals(s.branchId!)))
          .go();
        await db.into(db.generalSettingsTable).insert(
          GeneralSettingsTableCompanion(
            branchId: Value(s.branchId!),
            storeId: Value(0),
            switchToRegionalLanguage: Value(s.switchToRegionalLanguage ?? false),
            negativeStockEntry: Value(s.negativeStockEntry ?? false),
            showCashReceived: Value(s.showCashReceived ?? false),
            showCashBalance: Value(s.showCashBalance ?? false),
            receiptPreview: Value(s.receiptPreview ?? false),
            printPreviewScreen: Value(s.printPreviewScreen ?? false),
            showVariantType: Value(s.showVariantType ?? false),
            kotReceiptPrintCount: Value(s.kotReceiptPrintCount ?? 1),
            cashReceiptPrintCount: Value(s.cashReceiptPrintCount ?? 1),
            sendKotToKitchen: Value(s.sendKotToKitchen ?? true),
            sendCashReceipt: Value(s.sendCashReceipt ?? true),
            enableTakeawayUpdate: Value(s.enableTakeawayUpdate ?? true),
            tableOrderWaitTime: Value(s.tableOrderWaitTime ?? 30),
            shopOpeningTime: Value(s.shopOpeningTime),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    } catch (e) {
      log('Error saving general settings to local DB: $e');
    }
  }

  Future<void> _loadSettingsFromLocalDb() async {
    try {
      final db = AppDatabase.instance;
      final dao = StoreDataDao(db);

      // Get all branches and load settings for each
      final branches = await dao.getAllBranches();
      _getGeneralSettings = [];

      for (final branch in branches) {
        final settings = await dao.getGeneralSettings(branch.id);
        if (settings != null) {
          _getGeneralSettings.add(GetallGeneralSettings(
            branchId: settings.branchId,
            branchName: branch.branchName,
            switchToRegionalLanguage: settings.switchToRegionalLanguage,
            negativeStockEntry: settings.negativeStockEntry,
            showCashReceived: settings.showCashReceived,
            showCashBalance: settings.showCashBalance,
            receiptPreview: settings.receiptPreview,
            printPreviewScreen: settings.printPreviewScreen,
            showVariantType: settings.showVariantType,
            kotReceiptPrintCount: settings.kotReceiptPrintCount,
            cashReceiptPrintCount: settings.cashReceiptPrintCount,
            sendKotToKitchen: settings.sendKotToKitchen,
            sendCashReceipt: settings.sendCashReceipt,
            enableTakeawayUpdate: settings.enableTakeawayUpdate,
            tableOrderWaitTime: settings.tableOrderWaitTime,
            shopOpeningTime: settings.shopOpeningTime,
          ));
        } else {
          // No settings saved yet — create defaults for this branch
          _getGeneralSettings.add(GetallGeneralSettings(
            branchId: branch.id,
            branchName: branch.branchName,
            switchToRegionalLanguage: false,
            negativeStockEntry: false,
            showCashReceived: false,
            showCashBalance: false,
            receiptPreview: false,
            printPreviewScreen: false,
            showVariantType: false,
            kotReceiptPrintCount: 1,
            cashReceiptPrintCount: 1,
            sendKotToKitchen: true,
            sendCashReceipt: true,
            enableTakeawayUpdate: true,
            tableOrderWaitTime: 30,
          ));
        }
      }
    } catch (e) {
      log('Error loading general settings from local DB: $e');
    }
  }

  // Update setting locally and call API
  Future<void> updateSetting({
    required int index,
    bool? switchToRegionalLanguage,
    bool? negativeStockEntry,
    bool? showCashReceived,
    bool? showCashBalance,
    bool? receiptPreview,
    bool? printPreviewScreen,
    bool? showVariantType,
    int? kotReceiptPrintCount,
    int? cashReceiptPrintCount,
    bool? sendKotToKitchen,
    bool? sendCashReceipt,
    bool? enableTakeawayUpdate,
    int? tableOrderWaitTime,
    String? shopOpeningTime,
    String? shopClosingTime,
    bool? rentalMode,
    bool? rentalItemShowSale,
  }) async {
    log("updateSetting called - index: $index, list length: ${_getGeneralSettings.length}");
    
    if (index < 0 || index >= _getGeneralSettings.length) {
      log("Invalid index, returning early");
      return;
    }

    final settings = _getGeneralSettings[index];
    
    // Update local state
    if (switchToRegionalLanguage != null) {
      settings.switchToRegionalLanguage = switchToRegionalLanguage;
    }
    if (negativeStockEntry != null) {
      settings.negativeStockEntry = negativeStockEntry;
    }
    if (showCashReceived != null) {
      settings.showCashReceived = showCashReceived;
    }
    if (showCashBalance != null) {
      settings.showCashBalance = showCashBalance;
    }
    if (receiptPreview != null) {
      settings.receiptPreview = receiptPreview;
    }
    if (printPreviewScreen != null) {
      settings.printPreviewScreen = printPreviewScreen;
    }
    if (showVariantType != null) {
      settings.showVariantType = showVariantType;
    }
    if (kotReceiptPrintCount != null) {
      settings.kotReceiptPrintCount = kotReceiptPrintCount;
    }
    if (cashReceiptPrintCount != null) {
      settings.cashReceiptPrintCount = cashReceiptPrintCount;
    }
    if (sendKotToKitchen != null) {
      settings.sendKotToKitchen = sendKotToKitchen;
    }
    if (sendCashReceipt != null) {
      settings.sendCashReceipt = sendCashReceipt;
    }
    if (enableTakeawayUpdate != null) {
      settings.enableTakeawayUpdate = enableTakeawayUpdate;
    }
    if (tableOrderWaitTime != null) {
      settings.tableOrderWaitTime = tableOrderWaitTime;
    }
    if (shopOpeningTime != null) {
      settings.shopOpeningTime = shopOpeningTime;
    }
    if (rentalMode != null) {
      settings.rentalMode = rentalMode;
    }
    if (rentalItemShowSale != null) {
      settings.rentalItemShowSale = rentalItemShowSale;
    }
    notifyListeners();

    // Always save to local DB
    try {
      if (settings.branchId != null) {
        final db = AppDatabase.instance;
        // Delete existing row for this branch to avoid duplicates
        await (db.delete(db.generalSettingsTable)
          ..where((t) => t.branchId.equals(settings.branchId!)))
          .go();
        await db.into(db.generalSettingsTable).insert(
          GeneralSettingsTableCompanion(
            branchId: Value(settings.branchId!),
            storeId: Value(0),
            switchToRegionalLanguage: Value(settings.switchToRegionalLanguage ?? false),
            negativeStockEntry: Value(settings.negativeStockEntry ?? false),
            showCashReceived: Value(settings.showCashReceived ?? false),
            showCashBalance: Value(settings.showCashBalance ?? false),
            receiptPreview: Value(settings.receiptPreview ?? false),
            printPreviewScreen: Value(settings.printPreviewScreen ?? false),
            showVariantType: Value(settings.showVariantType ?? false),
            kotReceiptPrintCount: Value(settings.kotReceiptPrintCount ?? 1),
            cashReceiptPrintCount: Value(settings.cashReceiptPrintCount ?? 1),
            sendKotToKitchen: Value(settings.sendKotToKitchen ?? true),
            sendCashReceipt: Value(settings.sendCashReceipt ?? true),
            enableTakeawayUpdate: Value(settings.enableTakeawayUpdate ?? true),
            tableOrderWaitTime: Value(settings.tableOrderWaitTime ?? 30),
            shopOpeningTime: Value(settings.shopOpeningTime),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    } catch (e) {
      log('Error saving setting to local DB: $e');
    }

    // Call API if online
    try {
      bool hasInternet = false;
      try {
        final result = await InternetAddress.lookup('www.google.com');
        hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {}

      if (!hasInternet) {
        NotifySnackBar.show("Settings saved locally", SnackBarType.Success);
        return;
      }

      final apiProvider = ApiProvider();
      
      final requestBody = [
        {
          "branchId": settings.branchId,
          "switchToRegionalLanguage": settings.switchToRegionalLanguage,
          "negativeStockEntry": settings.negativeStockEntry,
          "showCashReceived": settings.showCashReceived,
          "showCashBalance": settings.showCashBalance,
          "receiptPreview": settings.receiptPreview,
          "printPreviewScreen": settings.printPreviewScreen,
          "showVariantType": settings.showVariantType,
          "kotReceiptPrintCount": settings.kotReceiptPrintCount,
          "cashReceiptPrintCount": settings.cashReceiptPrintCount,
          "sendKotToKitchen": settings.sendKotToKitchen,
          "sendCashReceipt": settings.sendCashReceipt,
          "enableTakeawayUpdate": settings.enableTakeawayUpdate,
          "tableOrderWaitTime": settings.tableOrderWaitTime,
          "shopOpeningTime": settings.shopOpeningTime,
          "rentalMode": settings.rentalMode,
          "rentalItemShowSale": settings.rentalItemShowSale,
          "orderTypeSettings": settings.orderTypeSettings
              ?.map((e) => {"id": e.id, "isActive": e.isActive})
              .toList(),
        }
      ];
      
      log("Calling API with body: $requestBody");
      
      final response = await apiProvider.post(
        "/api/GeneralSettings",
        body: requestBody,
        requiresAuth: true,
      );

      log("API response: $response");

      if (response != null) {
        log("Setting updated successfully for branch: ${settings.branchName}");
        NotifySnackBar.show("Settings updated successfully", SnackBarType.Success);
      }
    } catch (e) {
      log("Failed to update setting: $e");
      NotifySnackBar.show("Failed to update settings", SnackBarType.Fail);
      // Revert local state on error
      if (switchToRegionalLanguage != null) {
        settings.switchToRegionalLanguage = !switchToRegionalLanguage;
      }
      if (negativeStockEntry != null) {
        settings.negativeStockEntry = !negativeStockEntry;
      }
      if (showCashReceived != null) {
        settings.showCashReceived = !showCashReceived;
      }
      if (showCashBalance != null) {
        settings.showCashBalance = !showCashBalance;
      }
      if (receiptPreview != null) {
        settings.receiptPreview = !receiptPreview;
      }
      if (printPreviewScreen != null) {
        settings.printPreviewScreen = !printPreviewScreen;
      }
      if (showVariantType != null) {
        settings.showVariantType = !showVariantType;
      }
      if (sendKotToKitchen != null) {
        settings.sendKotToKitchen = !sendKotToKitchen;
      }
      if (sendCashReceipt != null) {
        settings.sendCashReceipt = !sendCashReceipt;
      }
      if (enableTakeawayUpdate != null) {
        settings.enableTakeawayUpdate = !enableTakeawayUpdate;
      }
      if (rentalMode != null) {
        settings.rentalMode = !rentalMode;
      }
      if (rentalItemShowSale != null) {
        settings.rentalItemShowSale = !rentalItemShowSale;
      }
      notifyListeners();
    }
  }

  // Update order type isActive and call API
  Future<void> updateOrderTypeSetting({
    required int branchIndex,
    required int orderTypeIndex,
    required bool isActive,
  }) async {
    log("updateOrderTypeSetting called - branchIndex: $branchIndex, orderTypeIndex: $orderTypeIndex, isActive: $isActive");

    if (branchIndex < 0 || branchIndex >= _getGeneralSettings.length) {
      log("Invalid branchIndex, returning early");
      return;
    }

    final settings = _getGeneralSettings[branchIndex];
    final orderTypes = settings.orderTypeSettings;

    if (orderTypes == null || orderTypeIndex < 0 || orderTypeIndex >= orderTypes.length) {
      log("Invalid orderTypeIndex or orderTypeSettings is null");
      return;
    }

    final previousValue = orderTypes[orderTypeIndex].isActive;
    orderTypes[orderTypeIndex].isActive = isActive;
    notifyListeners();

    // Call API if online, otherwise just save locally
    try {
      bool hasInternet = false;
      try {
        final result = await InternetAddress.lookup('www.google.com');
        hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {}

      if (!hasInternet) {
        NotifySnackBar.show("Settings saved locally", SnackBarType.Success);
        return;
      }

      final apiProvider = ApiProvider();

      final requestBody = [
        {
          "branchId": settings.branchId,
          "switchToRegionalLanguage": settings.switchToRegionalLanguage,
          "negativeStockEntry": settings.negativeStockEntry,
          "showCashReceived": settings.showCashReceived,
          "showCashBalance": settings.showCashBalance,
          "receiptPreview": settings.receiptPreview,
          "printPreviewScreen": settings.printPreviewScreen,
          "showVariantType": settings.showVariantType,
          "kotReceiptPrintCount": settings.kotReceiptPrintCount,
          "cashReceiptPrintCount": settings.cashReceiptPrintCount,
          "sendKotToKitchen": settings.sendKotToKitchen,
          "sendCashReceipt": settings.sendCashReceipt,
          "enableTakeawayUpdate": settings.enableTakeawayUpdate,
          "tableOrderWaitTime": settings.tableOrderWaitTime,
          "shopOpeningTime": settings.shopOpeningTime,
          "orderTypeSettings": settings.orderTypeSettings
              ?.map((e) => {"id": e.id, "isActive": e.isActive})
              .toList(),
        }
      ];

      log("Calling API with body: $requestBody");

      final response = await apiProvider.post(
        "/api/GeneralSettings",
        body: requestBody,
        requiresAuth: true,
      );

      log("API response: $response");

      if (response != null) {
        log("Order type '${orderTypes[orderTypeIndex].name}' updated to isActive: $isActive");
        NotifySnackBar.show("Settings updated successfully", SnackBarType.Success);
      }
    } catch (e) {
      log("Failed to update order type setting: $e");
      NotifySnackBar.show("Failed to update settings", SnackBarType.Fail);
      // Revert local state on error
      orderTypes[orderTypeIndex].isActive = previousValue;
      notifyListeners();
    }
  }
}