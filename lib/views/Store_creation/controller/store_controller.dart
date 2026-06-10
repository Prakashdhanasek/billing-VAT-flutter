import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/model/request_model/store_setup_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/Store_creation/model/GetRegionalLanguage_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class StoreController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, dynamic>? _storeResponse;
  Map<String, dynamic>? get storeResponse => _storeResponse;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _storeResponse = null;
    _getAllRegionalLanguage = [];
    _states = [];
    _districts = [];
    _isLoadingDistricts = false;
    notifyListeners();
  }

  // Create store with branches in a single API call (multipart/form-data)
  Future<bool> createStoreWithBranches({
    required BuildContext context,
    required String adminId,
    required String storeName,
    required List<Map<String, dynamic>> branches,
  }) async {
    if (OfflineManager.isOffline) return false;
    _isLoading = true;
    _errorMessage = null;
    _storeResponse = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build FormData for multipart request
      final Map<String, dynamic> formDataMap = {
        "AdminId": adminId,
        "StoreName": storeName,
      };

      // Add branches array
      for (int i = 0; i < branches.length; i++) {
        final branch = branches[i];
        formDataMap["Branches[$i].BranchName"] = branch['branchName'] ?? '';
      }

      final formData = FormData.fromMap(formDataMap);

      log("Creating store with branches (FormData) ---> $formDataMap");

      final response = await apiProvider.postFormData(
        ApiEndpoint.storeSetupWithBranches,
        formData: formData,
      );

      log("Store with branches created successfully ---> ${jsonEncode(response)}");

      // Store the response
      _storeResponse = response;
      _errorMessage = null;

      // ignore: use_build_context_synchronously
      NotifySnackBar.show(
        "Store setup completed successfully",
        SnackBarType.Success,
      );

      return true; // Success
    } catch (e) {
      _errorMessage = e.toString();
      log("Store setup error ---> $_errorMessage");

      // ignore: use_build_context_synchronously
      NotifySnackBar.show(
        "Failed to setup store: $_errorMessage",
        SnackBarType.Fail,
      );

      return false; // Failure
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // Create store and return success/failure
  Future<bool> createStore({
    required BuildContext context,
    required String adminId,
    required String storeName,
    required String businessType,
    required String phone,
    required String email,
    required String address,
    required String city,
    String? gstin,
    File? logo,
  }) async {
    if (OfflineManager.isOffline) return false;
    _isLoading = true;
    _errorMessage = null;
    _storeResponse = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Build FormData for multipart request
      final formData = FormData.fromMap({
        "AdminId": adminId,
        "StoreName": storeName,
        "BusinessType": businessType,
        "Phone": phone,
        "Email": email,
        "Address": address,
        "City": city,
        if (gstin != null && gstin.isNotEmpty) "GSTIN": gstin,
        if (logo != null)
          "Logo": await MultipartFile.fromFile(
            logo.path,
            filename: logo.path.split('/').last,
          ),
      });


      final response = await apiProvider.postFormData(
        "/api/StoreSetup",
        formData: formData,
      );

      log("Store created successfully ---> ${jsonEncode(response)}");

      // Store the response
      _storeResponse = response;
      _errorMessage = null;

      return true; // Success
    } catch (e) {
      _errorMessage = e.toString();
      log("Store creation error ---> $_errorMessage");

      // ignore: use_build_context_synchronously
     
       NotifySnackBar.show(
           "Failed to create store: $_errorMessage",
            SnackBarType.Fail,
          );

      return false; // Failure
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Create branches (single or multiple)
  Future<bool> createBranches({
    required BuildContext context,
    required int storeId,
    required String adminId,
    required List<Map<String, dynamic>> branches,
  }) async {
    if (OfflineManager.isOffline) return false;
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final payload = {
        "storeId": storeId,
        "adminId": adminId,
        "branches": branches,
      };

      log("Creating branches with payload ---> ${jsonEncode(payload)}");

      final response = await apiProvider.post("/api/Branch/bulk",
        body: payload,
      );

      log("Branches created successfully ---> ${jsonEncode(response)}");

      // Store the response
      _storeResponse = response;
      _errorMessage = null;

      // ignore: use_build_context_synchronously
      NotifySnackBar.show(
        "Branches created successfully",
        SnackBarType.Success,
      );

      return true; // Success
    } catch (e) {
      _errorMessage = e.toString();
      log("Branch creation error ---> $_errorMessage");

      // ignore: use_build_context_synchronously
      NotifySnackBar.show(
        "Failed to create branches: $_errorMessage",
        SnackBarType.Fail,
      );

      return false; // Failure
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }





    //---------api GeRegionalLanguage-----------

  List<GetRegionalLanguage> _getAllRegionalLanguage = [];
  List<GetRegionalLanguage> get getAllRegionalLanguage => _getAllRegionalLanguage;

  Future<void> fetchRegionalLanguage({
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    _getAllRegionalLanguage = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/RegionalLanguage",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getAllRegionalLanguage = getRegionalLanguageFromJson(jsonString);

      log("_getAllRegionalLanguage count ---> ${_getAllRegionalLanguage.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllRegionalLanguage error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //---------api GetStates-----------

  List<String> _states = [];
  List<String> get states => _states;

  Future<void> fetchStates({
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) return;
    _errorMessage = null;
    _states = [];
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getStates,
        requiresAuth: true,
      );

      if (response is List) {
        _states = response.map((e) => e.toString()).toList();
      }

      log("_states count ---> ${_states.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_states error ---> $_errorMessage");
    } finally {
      notifyListeners();
    }
  }

  //---------api GetDistricts-----------

  List<String> _districts = [];
  List<String> get districts => _districts;
  bool _isLoadingDistricts = false;
  bool get isLoadingDistricts => _isLoadingDistricts;

  Future<void> fetchDistrictsByState({
    required BuildContext context,
    required String stateName,
  }) async {
    if (OfflineManager.isOffline) return;
    _errorMessage = null;
    _districts = [];
    _isLoadingDistricts = true;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final encodedStateName = Uri.encodeComponent(stateName);
      final response = await apiProvider.get(
        "${ApiEndpoint.getDistrictsByState}$encodedStateName",
        requiresAuth: true,
      );

      if (response is List) {
        _districts = response.map((e) => e.toString()).toList();
      }

      log("_districts count for $stateName ---> ${_districts.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_districts error ---> $_errorMessage");
    } finally {
      _isLoadingDistricts = false;
      notifyListeners();
    }
  }

  void clearDistricts() {
    _districts = [];
    notifyListeners();
  }
}

