import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/payment_services_model.dart';
import 'package:accounting_flutter/model/request_model/added_payment_services_update_req_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/all_branch_payment_service.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class PaymentServicesController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  PaymentServicesModel? _paymentServices;
  PaymentServicesModel? get paymentServices => _paymentServices;

  // All branches payment services (for admin)
  AllBranchPaymentServiceResponse? _allBranchPaymentServices;
  AllBranchPaymentServiceResponse? get allBranchPaymentServices =>
      _allBranchPaymentServices;

  // Selected branch index for editing (-1 means store defaults)
  int _selectedBranchIndex = -1;
  int get selectedBranchIndex => _selectedBranchIndex;

  // Local state for toggles
  bool _cash = false;
  bool _card = false;
  bool _upi = false;
  bool _credit = false;
  bool _split = false;

  // Read-only display fields (from API response)
  String _selectedPosTerminal = '';
  String _selectedUPI = '';

  bool get cash => _cash;
  bool get card => _card;
  bool get upi => _upi;
  bool get credit => _credit;
  bool get split => _split;
  String get selectedPosTerminal => _selectedPosTerminal;
  String get selectedUPI => _selectedUPI;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _paymentServices = null;
    _allBranchPaymentServices = null;
    _selectedBranchIndex = -1;
    _cash = false;
    _card = false;
    _upi = false;
    _credit = false;
    _split = false;
    _selectedPosTerminal = '';
    _selectedUPI = '';
    notifyListeners();
  }

  // Setters for local state
  void setCash(bool value) {
    _cash = value;
    notifyListeners();
  }

  void setCard(bool value) {
    _card = value;
    notifyListeners();
  }

  void setUpi(bool value) {
    _upi = value;
    notifyListeners();
  }

  void setCredit(bool value) {
    _credit = value;
    notifyListeners();
  }

  void setSplit(bool value) {
    _split = value;
    notifyListeners();
  }

  // Set selected branch index (-1 for store defaults)
  void setSelectedBranchIndex(int index) {
    _selectedBranchIndex = index;

    // Load the settings for the selected branch
    if (_allBranchPaymentServices != null) {
      PaymentSettings? settings;
      String? posTerminal;
      String? upiId;

      if (index == -1) {
        // Store defaults
        settings = _allBranchPaymentServices!.storeDefaults;
        posTerminal = '';
        upiId = '';
      } else if (_allBranchPaymentServices!.branches != null &&
          index < _allBranchPaymentServices!.branches!.length) {
        // Branch settings
        final branch = _allBranchPaymentServices!.branches![index];
        settings = branch.settings;
        posTerminal = branch.selectedPosTerminal;
        upiId = branch.selectedUPI;
      }

      if (settings != null) {
        _cash = settings.cash ?? false;
        _card = settings.card ?? false;
        _upi = settings.upi ?? false;
        _credit = settings.credit ?? false;
        _split = settings.split ?? false;
      }
      _selectedPosTerminal = posTerminal ?? '';
      _selectedUPI = upiId ?? '';
    }

    notifyListeners();
  }

  // Fetch payment services from API
  Future<void> fetchPaymentServices({
    required BuildContext context,
    int? branchId,
    bool showLoader = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    if (showLoader) LoaderOverlay.show(context);
    notifyListeners();

    try {
      // Silent connectivity check
      bool hasInternet = false;
      try {
        final result = await InternetAddress.lookup('www.google.com');
        hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {}

      if (hasInternet) {
        final apiProvider = ApiProvider();
        final endpoint = branchId != null
            ? '${ApiEndpoint.paymentServices}?branchId=$branchId'
            : ApiEndpoint.paymentServices;
        final response = await apiProvider.get(
          endpoint,
          requiresAuth: true,
        );

        if (response != null) {
          _paymentServices = PaymentServicesModel.fromJson(response);

          _cash = _paymentServices?.cash ?? false;
          _card = _paymentServices?.card ?? false;
          _upi = _paymentServices?.upi ?? false;
          _credit = _paymentServices?.credit ?? false;
          _split = _paymentServices?.split ?? false;
          _selectedPosTerminal = _paymentServices?.selectedPosTerminal ?? '';
          _selectedUPI = _paymentServices?.selectedUPI ?? '';

          // Save to local DB for offline use
          try {
            final dao = StoreDataDao(AppDatabase.instance);
            await dao.upsertPaymentServices(PaymentServicesTableCompanion(
              branchId: Value(branchId ?? 0),
              storeId: const Value(0),
              cash: Value(_cash),
              card: Value(_card),
              upi: Value(_upi),
              credit: Value(_credit),
              split: Value(_split),
              upiId: Value(_selectedUPI.isNotEmpty ? _selectedUPI : null),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ));
          } catch (e) {
            log('Error saving payment services to local DB: $e');
          }

          log("Payment services fetched successfully");
        }
      } else {
        // Offline: load from local DB
        final dao = StoreDataDao(AppDatabase.instance);
        final local = branchId != null
            ? await dao.getPaymentServices(branchId)
            : await dao.getFirstPaymentServices();

        if (local != null) {
          _cash = local.cash;
          _card = local.card;
          _upi = local.upi;
          _credit = local.credit;
          _split = local.split;
          _selectedUPI = local.upiId ?? '';
          // Reconstruct paymentServices with deeplink template for QR generation
          if (_selectedUPI.isNotEmpty) {
            _paymentServices = PaymentServicesModel(
              cash: _cash,
              card: _card,
              upi: _upi,
              credit: _credit,
              split: _split,
              selectedUPI: _selectedUPI,
              upiDeepLinkTemplate:
                  'upi://pay?pa=$_selectedUPI&am={amount}&tn={transactionNote}&cu=INR',
            );
          }
          log('Payment services loaded from local DB');
        } else {
          // Default: at least enable Cash
          _cash = true;
          _credit = true;
          _split = true;
          log('No local payment services found, using defaults');
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Fetch payment services error: $_errorMessage");
      // Try loading from local DB before falling back to defaults
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        final local = branchId != null
            ? await dao.getPaymentServices(branchId)
            : await dao.getFirstPaymentServices();
        if (local != null) {
          _cash = local.cash;
          _card = local.card;
          _upi = local.upi;
          _credit = local.credit;
          _split = local.split;
          _selectedUPI = local.upiId ?? '';
          if (_selectedUPI.isNotEmpty) {
            _paymentServices = PaymentServicesModel(
              cash: _cash,
              card: _card,
              upi: _upi,
              credit: _credit,
              split: _split,
              selectedUPI: _selectedUPI,
              upiDeepLinkTemplate:
                  'upi://pay?pa=$_selectedUPI&am={amount}&tn={transactionNote}&cu=INR',
            );
          }
          log('Payment services loaded from local DB in catch');
        } else {
          _cash = true;
          _credit = true;
          _split = true;
          log('No local payment services found, using defaults');
        }
      } catch (_) {
        _cash = true;
        _credit = true;
        _split = true;
      }
    } finally {
      _isLoading = false;
      if (showLoader) LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Fetch all branches payment services (for admin)
  Future<void> fetchAllBranchesPaymentServices({
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) {
      // Offline: load each branch's payment services from local DB
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        final branches = await dao.getAllBranches();
        if (branches.isNotEmpty) {
          final branchDataList = await Future.wait(
            branches.map((branch) async {
              final svc = await dao.getPaymentServices(branch.id);
              return BranchPaymentService(
                branchId: branch.id,
                branchName: branch.branchName,
                selectedPosTerminal: null,
                selectedUPI: null,
                settings: svc != null
                    ? PaymentSettings(
                        cash: svc.cash,
                        card: svc.card,
                        upi: svc.upi,
                        credit: svc.credit,
                        split: svc.split,
                      )
                    : null,
              );
            }),
          );
          _allBranchPaymentServices = AllBranchPaymentServiceResponse(
            storeDefaults: null,
            branches: branchDataList,
          );
          if (branchDataList.isNotEmpty) {
            _selectedBranchIndex = 0;
            final settings = branchDataList[0].settings;
            if (settings != null) {
              _cash = settings.cash ?? false;
              _card = settings.card ?? false;
              _upi = settings.upi ?? false;
              _credit = settings.credit ?? false;
              _split = settings.split ?? false;
            }
          }
          notifyListeners();
        }
      } catch (e) {
        log('fetchAllBranchesPaymentServices offline error: $e');
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.paymentServicesAllBranches,
        requiresAuth: true,
      );

      if (response != null) {
        _allBranchPaymentServices = AllBranchPaymentServiceResponse.fromJson(
          response,
        );

        // Set default selection to first branch (index 0)
        if (_allBranchPaymentServices?.branches != null &&
            _allBranchPaymentServices!.branches!.isNotEmpty) {
          _selectedBranchIndex = 0;

          // Update local state from first branch settings
          final firstBranch = _allBranchPaymentServices!.branches![0];
          if (firstBranch.settings != null) {
            final settings = firstBranch.settings!;
            _cash = settings.cash ?? false;
            _card = settings.card ?? false;
            _upi = settings.upi ?? false;
            _credit = settings.credit ?? false;
            _split = settings.split ?? false;
          }
          _selectedPosTerminal = firstBranch.selectedPosTerminal ?? '';
          _selectedUPI = firstBranch.selectedUPI ?? '';
        }

        log("All branches payment services fetched successfully");
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Fetch all branches payment services error: $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Update payment services via API
  Future<bool> updatePaymentServices({required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      // Offline: persist changes to local DB
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.upsertPaymentServices(PaymentServicesTableCompanion(
          branchId: const Value(0),
          storeId: const Value(0),
          cash: Value(_cash),
          card: Value(_card),
          upi: Value(_upi),
          credit: Value(_credit),
          split: Value(_split),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ));
        NotifySnackBar.show(
          "Payment services updated successfully",
          SnackBarType.Success,
        );
        log('Payment services saved to local DB (offline)');
        return true;
      } catch (e) {
        log('updatePaymentServices offline error: $e');
        NotifySnackBar.show("Failed to update payment services", SnackBarType.Fail);
        return false;
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      final payload = PaymentServicesUpdateReqModel(
        cash: _cash,
        card: _card,
        upi: _upi,
        credit: _credit,
        split: _split,
      ).toJson();

      log("Updating payment services with payload: $payload");

      final response = await apiProvider.put(
        ApiEndpoint.paymentServices,
        body: payload,
        requiresAuth: true,
      );

      if (response != null) {
        log("Payment services updated successfully");
        NotifySnackBar.show(
          "Payment services updated successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        _errorMessage = "Failed to update payment services";
        NotifySnackBar.show(
          "Failed to update payment services",
          SnackBarType.Fail,
        );
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Update payment services error: $_errorMessage");
      NotifySnackBar.show("Error updating payment services", SnackBarType.Fail);
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Update branch payment services via API (for admin)
  Future<bool> updateBranchPaymentServices({
    required BuildContext context,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) {
      // Offline: persist branch changes to local DB
      try {
        final dao = StoreDataDao(AppDatabase.instance);
        await dao.upsertPaymentServices(PaymentServicesTableCompanion(
          branchId: Value(branchId),
          storeId: const Value(0),
          cash: Value(_cash),
          card: Value(_card),
          upi: Value(_upi),
          credit: Value(_credit),
          split: Value(_split),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ));
        NotifySnackBar.show(
          "Payment services updated successfully",
          SnackBarType.Success,
        );
        log('Branch $branchId payment services saved to local DB (offline)');
        // Refresh local allBranchPaymentServices list
        await fetchAllBranchesPaymentServices(context: context);
        return true;
      } catch (e) {
        log('updateBranchPaymentServices offline error: $e');
        NotifySnackBar.show("Failed to update payment services", SnackBarType.Fail);
        return false;
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Use the request model for type safety
      final requestModel = PaymentServicesUpdateReqModel(
        cash: _cash,
        card: _card,
        upi: _upi,
        credit: _credit,
        split: _split,
      );

      log(
        "Updating branch $branchId payment services with payload: ${requestModel.toJson()}",
      );

      final response = await apiProvider.put(
        "${ApiEndpoint.paymentServices}?branchId=$branchId",
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        log("Branch payment services updated successfully");
        NotifySnackBar.show(
          "Payment services updated successfully",
          SnackBarType.Success,
        );

        // Preserve the currently selected branch index before refreshing
        final previousSelectedIndex = _selectedBranchIndex;

        // Refresh the data to sync UI with server
        await fetchAllBranchesPaymentServices(context: context);

        // Restore the previously selected branch so the user stays on the same branch
        if (_allBranchPaymentServices?.branches != null &&
            previousSelectedIndex >= 0 &&
            previousSelectedIndex <
                _allBranchPaymentServices!.branches!.length) {
          setSelectedBranchIndex(previousSelectedIndex);
        }

        return true;
      } else {
        _errorMessage = "Failed to update payment services";
        NotifySnackBar.show(
          "Failed to update payment services",
          SnackBarType.Fail,
        );
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Update branch payment services error: $_errorMessage");
      NotifySnackBar.show("Error updating payment services", SnackBarType.Fail);
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Reset local state
  void resetState() {
    _cash = false;
    _card = false;
    _upi = false;
    _credit = false;
    _split = false;
    _selectedPosTerminal = '';
    _selectedUPI = '';
    _paymentServices = null;
    _allBranchPaymentServices = null;
    _selectedBranchIndex = -1;
    _errorMessage = null;
    notifyListeners();
  }
}
