import 'dart:developer';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/tools_screens/barcode_settings_screen/model/barcode_setting_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class BarcodeSettingsController extends ChangeNotifier {
  final ApiProvider _apiProvider = ApiProvider();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  BarcodeSetting? _barcodeSetting;
  BarcodeSetting? get barcodeSetting => _barcodeSetting;

  void resetData() {
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    _barcodeSetting = null;
    notifyListeners();
  }

  Future<void> fetchBarcodeSetting({
    required BuildContext context,
    required int branchId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiProvider.get(
        "${ApiEndpoint.branchBarcodeSetting}$branchId",
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _barcodeSetting = BarcodeSetting.fromJson(response);
        log("Barcode setting fetched for branch $branchId");
      } else {
        _barcodeSetting = null;
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Barcode setting fetch error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateBarcodeSetting({
    required BuildContext context,
    required int branchId,
    required String barcodePrefix,
    required int startingNumber,
  }) async {
    _isSaving = true;
    notifyListeners();

    try {
      final body = {
        "barcodePrefix": barcodePrefix,
        "startingNumber": startingNumber,
      };

      final response = await _apiProvider.put(
        "${ApiEndpoint.branchBarcodeSetting}$branchId",
        body: body,
        requiresAuth: true,
      );

      if (response != null) {
        if (response is Map<String, dynamic>) {
          _barcodeSetting = BarcodeSetting.fromJson(response);
        }
        NotifySnackBar.show("Barcode settings updated successfully", SnackBarType.Success);
        log("Barcode setting updated for branch $branchId");
      } else {
        NotifySnackBar.show("Failed to update barcode settings");
      }
    } catch (e) {
      log("Barcode setting update error ---> $e");
      NotifySnackBar.show("Error updating barcode settings");
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
