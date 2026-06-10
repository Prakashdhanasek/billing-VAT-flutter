import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/update_receipt_settings_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/receipt_template_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/selected_template_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

class ReceiptTemplateController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Templates list
  List<ReceiptTemplateData> _templates = [];
  List<ReceiptTemplateData> get templates => _templates;

  // Currently applied template
  ReceiptTemplateData? _appliedTemplate;
  ReceiptTemplateData? get appliedTemplate => _appliedTemplate;

  // Selected template settings (from GET /api/receipt-settings)
  SelectedTemplateData? _selectedTemplateSettings;
  SelectedTemplateData? get selectedTemplateSettings => _selectedTemplateSettings;

  // Selected template (for editing)
  ReceiptTemplateData? _selectedTemplate;
  ReceiptTemplateData? get selectedTemplate => _selectedTemplate;

  // Filter by paper size
  String? _filterPaperSize;
  String? get filterPaperSize => _filterPaperSize;

  // Filtered templates based on paper size (applied template first)
  List<ReceiptTemplateData> get filteredTemplates {
    List<ReceiptTemplateData> result;
    if (_filterPaperSize == null || _filterPaperSize!.isEmpty) {
      result = List.from(_templates);
    } else {
      result = _templates.where((t) => t.paperSize == _filterPaperSize).toList();
    }
    // Sort to show applied template first
    result.sort((a, b) {
      if (a.isApplied == true && b.isApplied != true) return -1;
      if (b.isApplied == true && a.isApplied != true) return 1;
      return 0;
    });
    return result;
  }

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _templates = [];
    _appliedTemplate = null;
    _selectedTemplateSettings = null;
    _selectedTemplate = null;
    _filterPaperSize = null;
    notifyListeners();
  }

  // ------------------- GET ALL TEMPLATES -------------------

  Future<void> fetchReceiptTemplates({
    required BuildContext context,
    bool showLoader = true,
  }) async {
    if (OfflineManager.isOffline) {
      await _fetchTemplatesFromLocalDb();
      return;
    }
    _isLoading = true;
    if (showLoader) {
      LoaderOverlay.show(context);
    }
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.receiptTemplates,
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      final parsed = ReceiptTemplatesResponse.fromJson(jsonDecode(jsonString));

      if (parsed.success == true && parsed.data != null) {
        _templates = parsed.data!;

        // Find the applied template
        _appliedTemplate = _templates.firstWhere(
          (t) => t.isApplied == true,
          orElse: () =>
              _templates.isNotEmpty ? _templates.first : ReceiptTemplateData(),
        );

        // Set selected template to applied template by default
        _selectedTemplate = _appliedTemplate;

        log("Receipt templates fetched count ---> ${_templates.length}");
      } else {
        _errorMessage = "Failed to fetch templates";
        log("Receipt templates fetch error ---> $_errorMessage");
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Receipt templates fetch error ---> $_errorMessage");
      // Fall back to local templates if API fails (e.g. no internet)
      if (_templates.isEmpty) {
        await _fetchTemplatesFromLocalDb();
      }
    } finally {
      _isLoading = false;
      if (showLoader) {
        LoaderOverlay.hide();
      }
      notifyListeners();
    }
  }

  // ------------------- SELECT TEMPLATE -------------------

  void selectTemplate(ReceiptTemplateData template) {
    _selectedTemplate = template;
    notifyListeners();
  }

  // ------------------- APPLY TEMPLATE -------------------

  Future<bool> applyTemplate({
    required BuildContext context,
    required String templateId,
  }) async {
    if (OfflineManager.isOffline) {
      return _applyTemplateOffline(templateId);
    }
    _isLoading = true;
    LoaderOverlay.show(context);
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "${ApiEndpoint.receiptTemplates}/$templateId/apply",
        body: {},
        requiresAuth: true,
      );

      if (response != null) {
        // Update local state
        for (var template in _templates) {
          if (template.id == templateId) {
            _appliedTemplate = template;
          }
        }

        // Refresh templates to get updated isApplied status
        await fetchReceiptTemplates(context: context, showLoader: false);

        log("Template applied successfully: $templateId");
        return true;
      } else {
        _errorMessage = "Failed to apply template";
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Apply template error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ------------------- UPDATE RECEIPT SETTINGS -------------------

  Future<bool> updateReceiptSettings({
    required BuildContext context,
    required UpdateReceiptSettingsRequestModel settings,
  }) async {
    if (OfflineManager.isOffline) {
      return _updateReceiptSettingsOffline(settings);
    }
    _isLoading = true;
    LoaderOverlay.show(context);
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        ApiEndpoint.receiptSettings,
        body: settings.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        // Refresh templates to get updated settings
        await fetchReceiptTemplates(context: context, showLoader: false);

        log("Receipt settings updated successfully");
        return true;
      } else {
        _errorMessage = "Failed to update settings";
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Update settings error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ------------------- FILTER BY PAPER SIZE -------------------

  void setFilterPaperSize(String? paperSize) {
    _filterPaperSize = paperSize;
    notifyListeners();
  }

  void clearFilter() {
    _filterPaperSize = null;
    notifyListeners();
  }

  // ------------------- GET SELECTED TEMPLATE SETTINGS -------------------

  /// Fetch the currently applied template settings from GET /api/receipt-settings
  /// This returns the full settings for the selected template including customizations
  Future<SelectedTemplateData?> fetchSelectedTemplateSettings({
    required BuildContext context,
    bool showLoader = false,
  }) async {
    if (OfflineManager.isOffline) {
      return _fetchSelectedTemplateSettingsFromLocalDb();
    }
    _isLoading = true;
    if (showLoader) {
      LoaderOverlay.show(context);
    }
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.receiptSettings,
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      final parsed = SelectedTemplateResponse.fromJson(jsonDecode(jsonString));

      if (parsed.success == true && parsed.data != null) {
        _selectedTemplateSettings = parsed.data;
        log("Selected template settings fetched: ${_selectedTemplateSettings?.templateId}");
        return _selectedTemplateSettings;
      } else {
        _errorMessage = "Failed to fetch selected template settings";
        log("Selected template settings fetch error ---> $_errorMessage");
        return null;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Selected template settings fetch error ---> $_errorMessage");
      // Fall back to local DB if API fails (e.g. no internet)
      return _fetchSelectedTemplateSettingsFromLocalDb();
    } finally {
      _isLoading = false;
      if (showLoader) {
        LoaderOverlay.hide();
      }
      notifyListeners();
    }
  }

  // ------------------- RESET -------------------

  void reset() {
    _templates = [];
    _appliedTemplate = null;
    _selectedTemplate = null;
    _selectedTemplateSettings = null;
    _filterPaperSize = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  // ------------------- OFFLINE HELPERS -------------------

  /// Build ReceiptTemplateData list from local pre-defined templates + DB settings
  Future<void> _fetchTemplatesFromLocalDb() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final db = AppDatabase.instance;
      final storeDao = StoreDataDao(db);
      final dbSettings = await storeDao.getReceiptSettings();
      final savedTemplateId = dbSettings?.templateId ?? 'standard_80mm';

      // Convert local pre-defined templates to ReceiptTemplateData
      _templates = ReceiptTemplates.allTemplates.map((local) {
        final isApplied = local.id == savedTemplateId;
        return _localTemplateToApiData(local, isApplied: isApplied, dbSettings: isApplied ? dbSettings : null);
      }).toList();

      _appliedTemplate = _templates.firstWhere(
        (t) => t.isApplied == true,
        orElse: () => _templates.isNotEmpty ? _templates.first : ReceiptTemplateData(),
      );

      _selectedTemplate = _appliedTemplate;
      log("Receipt templates loaded from local DB: ${_templates.length}, applied=$savedTemplateId");
    } catch (e) {
      _errorMessage = e.toString();
      log("Offline fetch templates error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Apply a template offline by saving the templateId to the local DB
  Future<bool> _applyTemplateOffline(String templateId) async {
    try {
      final db = AppDatabase.instance;
      final storeDao = StoreDataDao(db);
      await storeDao.upsertReceiptSettings(
        ReceiptSettingsTableCompanion(
          templateId: Value(templateId),
          updatedAt: Value(DateTime.now()),
        ),
      );

      // Refresh local state
      await _fetchTemplatesFromLocalDb();
      log("Template applied offline: $templateId");
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Offline apply template error: $e");
      return false;
    }
  }

  /// Save receipt settings to local DB when offline
  Future<bool> _updateReceiptSettingsOffline(UpdateReceiptSettingsRequestModel settings) async {
    try {
      final db = AppDatabase.instance;
      final storeDao = StoreDataDao(db);
      final ds = settings.defaultSettings;
      final header = ds?.header;
      final footer = ds?.footer;
      final itemCols = ds?.itemColumns;

      await storeDao.upsertReceiptSettings(
        ReceiptSettingsTableCompanion(
          templateId: Value(settings.templateId ?? 'standard_80mm'),
          paperSize: Value(settings.paperSize ?? '80mm'),
          showLogo: Value(ds?.showLogo ?? true),
          showQrCode: Value(ds?.showQrCode ?? false),
          showBarcode: Value(ds?.showBarcode ?? true),
          showMrp: Value(ds?.showMrp ?? true),
          showSavings: Value(ds?.showSavings ?? true),
          showTaxBreakdown: Value(ds?.showTaxBreakdown ?? true),
          showAmountInWords: Value(ds?.showAmountInWords ?? false),
          showCashReceived: Value(ds?.showCashReceived ?? false),
          showBalanceGiven: Value(ds?.showBalanceGiven ?? false),
          showItemHsn: Value(itemCols?.showHsn ?? false),
          showItemMrp: Value(itemCols?.showMrp ?? true),
          showItemRate: Value(itemCols?.showRate ?? true),
          showStoreName: Value(header?.showStoreName ?? true),
          showStoreAddress: Value(header?.showStoreAddress ?? true),
          showStorePhone: Value(header?.showStorePhone ?? true),
          showGstNumber: Value(header?.showGstNumber ?? true),
          showCustomerName: Value(header?.showCustomerName ?? true),
          showThankYouMessage: const Value(true),
          thankYouMessage: Value(footer?.thankYouMessage ?? 'Thank you for shopping!'),
          showReturnPolicy: Value(footer?.showReturnPolicy ?? false),
          returnPolicyText: Value(footer?.returnPolicyText),
          customFooterText: Value(footer?.customMessage),
          updatedAt: Value(DateTime.now()),
        ),
      );

      // Refresh local state
      await _fetchTemplatesFromLocalDb();
      log("Receipt settings saved offline");
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Offline update settings error: $e");
      return false;
    }
  }

  /// Load selected template settings from local DB
  Future<SelectedTemplateData?> _fetchSelectedTemplateSettingsFromLocalDb() async {
    try {
      final db = AppDatabase.instance;
      final storeDao = StoreDataDao(db);
      final dbSettings = await storeDao.getReceiptSettings();
      if (dbSettings == null) return null;

      _selectedTemplateSettings = SelectedTemplateData(
        templateId: dbSettings.templateId,
        paperSize: dbSettings.paperSize,
        defaultSettings: SelectedTemplateSettings(
          showLogo: dbSettings.showLogo,
          showQrCode: dbSettings.showQrCode,
          showBarcode: dbSettings.showBarcode,
          showMrp: dbSettings.showMrp,
          showSavings: dbSettings.showSavings,
          showTaxBreakdown: dbSettings.showTaxBreakdown,
          showAmountInWords: dbSettings.showAmountInWords,
          showCashReceived: dbSettings.showCashReceived,
          showBalanceGiven: dbSettings.showBalanceGiven,
          header: SelectedTemplateHeader(
            showStoreName: dbSettings.showStoreName,
            showStoreAddress: dbSettings.showStoreAddress,
            showStorePhone: dbSettings.showStorePhone,
            showGstNumber: dbSettings.showGstNumber,
            showCustomerName: dbSettings.showCustomerName,
          ),
          footer: SelectedTemplateFooter(
            showThankYouMessage: dbSettings.showThankYouMessage,
            thankYouMessage: dbSettings.thankYouMessage,
            showReturnPolicy: dbSettings.showReturnPolicy,
            returnPolicyText: dbSettings.returnPolicyText,
            customMessage: dbSettings.customFooterText,
          ),
          itemColumns: SelectedTemplateItemColumns(
            showHsn: dbSettings.showItemHsn,
            showMrp: dbSettings.showItemMrp,
            showRate: dbSettings.showItemRate,
          ),
        ),
      );
      notifyListeners();
      log("Selected template settings loaded from local DB: ${dbSettings.templateId}");
      return _selectedTemplateSettings;
    } catch (e) {
      log("Offline fetch selected settings error: $e");
      return null;
    }
  }

  /// Convert a local ReceiptTemplateModel to ReceiptTemplateData (API model)
  ReceiptTemplateData _localTemplateToApiData(
    ReceiptTemplateModel local, {
    bool isApplied = false,
    ReceiptSettingsTableData? dbSettings,
  }) {
    return ReceiptTemplateData(
      id: local.id,
      name: local.name,
      description: local.description,
      paperSize: local.paperSize == ReceiptPaperSize.mm58 ? '58mm' : '80mm',
      isPremium: false,
      isApplied: isApplied,
      defaultSettings: dbSettings != null
          ? TemplateDefaultSettings(
              showLogo: dbSettings.showLogo,
              showQrCode: dbSettings.showQrCode,
              showBarcode: dbSettings.showBarcode,
              showMrp: dbSettings.showMrp,
              showSavings: dbSettings.showSavings,
              showTaxBreakdown: dbSettings.showTaxBreakdown,
              showAmountInWords: dbSettings.showAmountInWords,
              showCashReceived: dbSettings.showCashReceived,
              showBalanceGiven: dbSettings.showBalanceGiven,
              header: TemplateHeaderSettings(
                showStoreName: dbSettings.showStoreName,
                showStoreAddress: dbSettings.showStoreAddress,
                showStorePhone: dbSettings.showStorePhone,
                showGstNumber: dbSettings.showGstNumber,
                showCustomerName: dbSettings.showCustomerName,
              ),
              footer: TemplateFooterSettings(
                showThankYouMessage: dbSettings.showThankYouMessage,
                thankYouMessage: dbSettings.thankYouMessage,
                showReturnPolicy: dbSettings.showReturnPolicy,
                returnPolicyText: dbSettings.returnPolicyText,
                customMessage: dbSettings.customFooterText,
              ),
              itemColumns: TemplateItemColumns(
                showHsn: dbSettings.showItemHsn,
                showMrp: dbSettings.showItemMrp,
                showRate: dbSettings.showItemRate,
              ),
            )
          : null,
    );
  }
}
