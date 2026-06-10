import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/model/response_model/delivery_area_model.dart';
import 'package:accounting_flutter/model/response_model/online_store_settings_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class OnlineStoreSettingsController extends ChangeNotifier {
  OnlineStoreSettingsModel? _settings;
  List<DeliveryAreaModel> _deliveryAreas = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Map screen state
  bool _isMapLoading = false;
  Map<String, dynamic>? _branchInfo;
  List<DeliveryAreaModel> _mapAreas = [];
  int _totalAreas = 0;
  int _activeAreas = 0;
  int _areasWithGps = 0;

  OnlineStoreSettingsModel? get settings => _settings;
  List<DeliveryAreaModel> get deliveryAreas => _deliveryAreas;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isMapLoading => _isMapLoading;
  Map<String, dynamic>? get branchInfo => _branchInfo;
  List<DeliveryAreaModel> get mapAreas => _mapAreas;
  int get totalAreas => _totalAreas;
  int get activeAreas => _activeAreas;
  int get areasWithGps => _areasWithGps;

  Future<void> fetchSettings({
    required BuildContext context,
    required int branchId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.onlineStoreSettings}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _settings = OnlineStoreSettingsModel.fromJson(response);
      } else {
        _settings = OnlineStoreSettingsModel();
      }
    } catch (e) {
      log("Fetch online store settings error: $e");
      _errorMessage = "Failed to load settings";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateSettings({
    required BuildContext context,
    required int branchId,
    required OnlineStoreSettingsModel updatedSettings,
    File? bannerImage,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();
      final endpoint = '${ApiEndpoint.onlineStoreSettings}$branchId';

      final body = updatedSettings.toJson();
      body.remove('bannerImageUrl');

      final response = await apiProvider.put(
        endpoint,
        body: body,
        requiresAuth: true,
      );

      if (response != null) {
        if (response is Map && response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        _settings = updatedSettings;
        notifyListeners();

        // Upload banner separately if provided
        if (bannerImage != null && context.mounted) {
          LoaderOverlay.hide();
          await uploadBanner(
            context: context,
            branchId: branchId,
            bannerImage: bannerImage,
          );
        }

        NotifySnackBar.show(
          "Online store settings updated successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to update settings", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Update online store settings error: $e");
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> uploadBanner({
    required BuildContext context,
    required int branchId,
    required File bannerImage,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();
      final fileName = bannerImage.path.split(Platform.pathSeparator).last;

      final formData = FormData.fromMap({
        'banner': await MultipartFile.fromFile(
          bannerImage.path,
          filename: fileName,
        ),
      });

      final response = await apiProvider.postFormData(
        '${ApiEndpoint.onlineStoreBanner}$branchId/banner',
        formData: formData,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        // Update local settings with new banner URL
        if (response['bannerImageUrl'] != null && _settings != null) {
          _settings = _settings!.copyWith(
            bannerImageUrl: response['bannerImageUrl'],
          );
          notifyListeners();
        }
        return true;
      } else {
        NotifySnackBar.show("Failed to upload banner", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Upload banner error: $e");
      NotifySnackBar.show("Failed to upload banner", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<void> fetchDeliveryAreas({
    required int branchId,
  }) async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.onlineStoreDeliveryAreas}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _deliveryAreas = response
            .map((e) => DeliveryAreaModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        _deliveryAreas = [];
      }
    } catch (e) {
      log("Fetch delivery areas error: $e");
      _deliveryAreas = [];
    }
    notifyListeners();
  }

  Future<bool> addDeliveryArea({
    required BuildContext context,
    required int branchId,
    required DeliveryAreaModel area,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.post(
        '${ApiEndpoint.onlineStoreDeliveryAreas}$branchId',
        body: area.toJson(),
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        final newArea = DeliveryAreaModel.fromJson(response);
        _deliveryAreas.add(newArea);
        notifyListeners();
        NotifySnackBar.show(
          "Delivery area added successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to add delivery area", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Add delivery area error: $e");
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> updateDeliveryArea({
    required BuildContext context,
    required int areaId,
    required DeliveryAreaModel updatedArea,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.onlineStoreDeliveryAreas}$areaId',
        body: updatedArea.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        if (response is Map && response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        // Update local list
        final index = _deliveryAreas.indexWhere((a) => a.id == areaId);
        if (index != -1) {
          _deliveryAreas[index] = updatedArea..id = areaId;
        }
        notifyListeners();
        NotifySnackBar.show(
          "Delivery area updated successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to update delivery area", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Update delivery area error: $e");
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> deleteDeliveryArea({
    required BuildContext context,
    required int areaId,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        '${ApiEndpoint.onlineStoreDeliveryAreas}$areaId',
        requiresAuth: true,
      );

      if (response != null) {
        if (response is Map && response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        _deliveryAreas.removeWhere((a) => a.id == areaId);
        notifyListeners();
        NotifySnackBar.show(
          "Delivery area deleted successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to delete delivery area", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Delete delivery area error: $e");
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<void> fetchDeliveryAreasMap({
    required int branchId,
  }) async {
    _isMapLoading = true;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.onlineStoreDeliveryAreasMap}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _branchInfo = response['branch'] as Map<String, dynamic>?;
        final areasJson = response['deliveryAreas'] as List? ?? [];
        _mapAreas = areasJson
            .map((e) => DeliveryAreaModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _totalAreas = response['totalAreas'] ?? _mapAreas.length;
        _activeAreas = response['activeAreas'] ?? 0;
        _areasWithGps = response['areasWithGps'] ??
            _mapAreas
                .where((a) => a.latitude != null && a.longitude != null)
                .length;
      } else {
        _branchInfo = null;
        _mapAreas = [];
        _totalAreas = 0;
        _activeAreas = 0;
        _areasWithGps = 0;
      }
    } catch (e) {
      log("Fetch delivery areas map error: $e");
      _mapAreas = [];
      _totalAreas = 0;
      _activeAreas = 0;
      _areasWithGps = 0;
    } finally {
      _isMapLoading = false;
      notifyListeners();
    }
  }
}
