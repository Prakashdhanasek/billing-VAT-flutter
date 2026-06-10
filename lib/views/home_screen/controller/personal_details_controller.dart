import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/home_screen/model/GetPersonalDetails_model.dart';
import 'package:accounting_flutter/views/home_screen/model/GetReferralAndEarn_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class PersonalDetailsController  extends ChangeNotifier{

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _referralErrorMessage;
  String? get referralErrorMessage => _referralErrorMessage;

  String? _supportPhone;
  String? get supportPhone => _supportPhone;

  String? _supportEmail;
  String? get supportEmail => _supportEmail;

    //FETCH PersonalDetails


  List<GetPersonalDetails> _getPersonalDetails = [];
  List<GetPersonalDetails> get getPersonalDetails => _getPersonalDetails;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getPersonalDetails = [];
    notifyListeners();
  }

  Future<void> fetchPersonalDetails({required BuildContext context,}) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _getPersonalDetails = [];
      notifyListeners();
      try {
        final name = await SecureStorage.getUserName() ?? '';
        final role = await SecureStorage.getUserRole() ?? '';
        final branchName = await SecureStorage.getBranchName() ?? '';
        final email = await SecureStorage.getUserEmail() ?? '';
        final phone = await SecureStorage.getUserPhone() ?? '';
        final storeName = await SecureStorage.getStoreName() ?? '';
        final modules = await SecureStorage.getUserModules();
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '0');
        _getPersonalDetails = [
          GetPersonalDetails(
            fullName: name,
            role: role,
            email: email.isNotEmpty ? email : null,
            phone: phone.isNotEmpty ? phone : null,
            storeName: storeName.isNotEmpty ? storeName : null,
            storeId: storeId,
            modules: modules.isNotEmpty ? modules : null,
            branches: branchName.isNotEmpty ? [Branch(name: branchName)] : [],
          ),
        ];
      } catch (e) {
        _errorMessage = e.toString();
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getPersonalDetails = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Account/me", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getPersonalDetails = [getPersonalDetailsFromJson(jsonString)];

      // Cache email & phone for offline use
      final details = _getPersonalDetails.first;
      if (details.email != null && details.email!.isNotEmpty) {
        await SecureStorage.storeUserEmail(details.email!);
      }
      if (details.phone != null && details.phone!.isNotEmpty) {
        await SecureStorage.storeUserPhone(details.phone!);
      }

      log("_getPersonalDetails count ---> ${_getPersonalDetails.length}");
    } catch (e) {
      log("_getPersonalDetails error ---> $e");
      // Network error in online module — fall back to cached data from SecureStorage
      try {
        final name = await SecureStorage.getUserName() ?? '';
        final role = await SecureStorage.getUserRole() ?? '';
        final branchName = await SecureStorage.getBranchName() ?? '';
        final email = await SecureStorage.getUserEmail() ?? '';
        final phone = await SecureStorage.getUserPhone() ?? '';
        final storeName = await SecureStorage.getStoreName() ?? '';
        final modules = await SecureStorage.getUserModules();
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '0');
        _getPersonalDetails = [
          GetPersonalDetails(
            fullName: name,
            role: role,
            email: email.isNotEmpty ? email : null,
            phone: phone.isNotEmpty ? phone : null,
            storeName: storeName.isNotEmpty ? storeName : null,
            storeId: storeId,
            modules: modules.isNotEmpty ? modules : null,
            branches: branchName.isNotEmpty ? [Branch(name: branchName)] : [],
          ),
        ];
        _errorMessage = null;
      } catch (fallbackError) {
        _errorMessage = e.toString();
        log("_getPersonalDetails fallback error ---> $fallbackError");
      }
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // CHANGE PASSWORD

  Future<bool> changePassword({
    required BuildContext context,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    LoaderOverlay.show(context);

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        ApiEndpoint.changePassword,
        body: {
          "currentPassword": currentPassword,
          "newPassword": newPassword,
          "confirmPassword": confirmPassword,
        },
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response['errors'] == null) {
        NotifySnackBar.show("Password updated successfully", SnackBarType.Success);
        return true;
      } else {
        final errorMsg = response?['message'] ?? response?['errors']?.toString() ?? 'Failed to update password';
        NotifySnackBar.show(errorMsg, SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      LoaderOverlay.hide();
      log("changePassword DioException ---> ${e.response?.data}");
      final data = e.response?.data;
      String errorMsg = 'Failed to update password';
      if (data is Map) {
        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          errorMsg = errors.map((e) => e.toString()).join(', ');
        } else if (errors is Map) {
          errorMsg = errors.values
              .expand((v) => v is List ? v : [v])
              .map((e) => e.toString())
              .join(', ');
        } else { 
          errorMsg = data['message']?.toString() ??
              data['title']?.toString() ??
              errorMsg;
        }
      } else if (data is String && data.isNotEmpty) {
        errorMsg = data;
      }
      NotifySnackBar.show(errorMsg, SnackBarType.Fail);
      return false;
    } catch (e) {
      LoaderOverlay.hide();
      log("changePassword error ---> $e");
      NotifySnackBar.show("Failed to update password", SnackBarType.Fail);
      return false;
    }
  }

  // FETCH REFERRAL AND EARN

  List<GetReferralAndEarn> _getReferralAndEarn = [];
  List<GetReferralAndEarn> get getReferralAndEarn => _getReferralAndEarn;

  Future<void> fetchReferralAndEarn({required BuildContext context}) async {
    _isLoading = true;
    _referralErrorMessage = null;
    _getReferralAndEarn = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.storeOwnerInviteCode,
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getReferralAndEarn = [getReferralAndEarnFromJson(jsonString)];

      log("_getReferralAndEarn count ---> ${_getReferralAndEarn.length}");
    } catch (e) {
      _referralErrorMessage = e.toString();
      log("_getReferralAndEarn error ---> $_referralErrorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // UPDATE PROFILE

  Future<bool> updateProfile({
    required BuildContext context,
    required String fullName,
    required String phone,
  }) async {
    LoaderOverlay.show(context);

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        ApiEndpoint.updateProfile,
        body: {
          "fullName": fullName,
          "phone": phone,
        },
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response['errors'] == null) {
        NotifySnackBar.show("Profile updated successfully", SnackBarType.Success);
        return true;
      } else {
        final errorMsg = response?['message'] ?? response?['errors']?.toString() ?? 'Failed to update profile';
        NotifySnackBar.show(errorMsg, SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      LoaderOverlay.hide();
      log("updateProfile DioException ---> ${e.response?.data}");
      final data = e.response?.data;
      String errorMsg = 'Failed to update profile';
      if (data is Map) {
        final errors = data['errors'];
        if (errors is List && errors.isNotEmpty) {
          errorMsg = errors.map((e) => e.toString()).join(', ');
        } else if (errors is Map) {
          errorMsg = errors.values
              .expand((v) => v is List ? v : [v])
              .map((e) => e.toString())
              .join(', ');
        } else { 
          errorMsg = data['message']?.toString() ??
              data['title']?.toString() ??
              errorMsg;
        }
      } else if (data is String && data.isNotEmpty) {
        errorMsg = data;
      }
      NotifySnackBar.show(errorMsg, SnackBarType.Fail);
      return false;
    } catch (e) {
      LoaderOverlay.hide();
      log("updateProfile error ---> $e");
      NotifySnackBar.show("Failed to update profile", SnackBarType.Fail);
      return false;
    }
  }

  // FETCH SUPPORT CONTACT

  Future<void> fetchSupportContact() async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.supportContact,
        requiresAuth: true,
      );

      if (response is Map<String, dynamic>) {
        _supportPhone = response['supportPhone'] as String?;
        _supportEmail = response['supportEmail'] as String?;
        notifyListeners();
      }

      log("Support contact ---> phone: $_supportPhone, email: $_supportEmail");
    } catch (e) {
      log("fetchSupportContact error ---> $e");
    }
  }
}