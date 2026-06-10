import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/customer_area_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_area_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

class AreaController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<CustomerAreaResponseModel> _areas = [];
  List<CustomerAreaResponseModel> get areas => _areas;

  List<CustomerAreaResponseModel> _filteredAreas = [];
  List<CustomerAreaResponseModel> get filteredAreas => _filteredAreas;

  String _searchQuery = '';

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _areas = [];
    _filteredAreas = [];
    _searchQuery = '';
    notifyListeners();
  }

  void searchAreas(String query) {
    _searchQuery = query;
    if (query.isEmpty) {
      _filteredAreas = List.from(_areas);
    } else {
      _filteredAreas = _areas
          .where((area) =>
              area.areaName?.toLowerCase().contains(query.toLowerCase()) ??
              false)
          .toList();
    }
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _filteredAreas = List.from(_areas);
    notifyListeners();
  }

  // ──────────────────────── GET ALL AREAS ────────────────────────────
  Future<void> fetchAreas({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        await _loadAreasFromLocalDb();
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getCustomerArea,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _areas = response
            .map((item) => CustomerAreaResponseModel.fromJson(item))
            .toList();
        _filteredAreas = List.from(_areas);
        log("Areas fetched: ${_areas.length}");
      } else {
        await _loadAreasFromLocalDb();
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Fetch areas error: $_errorMessage");
      await _loadAreasFromLocalDb();
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<void> _loadAreasFromLocalDb() async {
    final dao = AreaDao(AppDatabase.instance);
    final rows = await dao.getAll();
    _areas = rows
        .map((r) => CustomerAreaResponseModel(id: r.id, areaName: r.areaName))
        .toList();
    _filteredAreas = List.from(_areas);
    log("Areas loaded from local DB: ${_areas.length}");
  }

  // ──────────────────────── ADD AREA ─────────────────────────────────
  Future<void> addArea({
    required BuildContext context,
    required CustomerAreaRequestModel areaData,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = AreaDao(AppDatabase.instance);
        final existing = await dao.getAll();
        final newName = (areaData.areaName ?? '').trim().toLowerCase();
        final isDuplicate = existing.any(
          (a) => a.areaName.trim().toLowerCase() == newName,
        );
        if (isDuplicate) {
          NotifySnackBar.show('Area name already exists', SnackBarType.Fail);
          return;
        }
        await dao.insertArea(AreasCompanion(
          areaName: Value(areaData.areaName ?? ''),
        ));
        NotifySnackBar.show('Area added successfully', SnackBarType.Success);
        await fetchAreas(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to add area: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _isLoading = true;
      LoaderOverlay.show(context);
      notifyListeners();

      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.addCustomerArea,
        body: areaData.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        bool success = true;
        String? message;

        if (response is Map) {
          message = (response['message'] ?? response['error'])?.toString();
          final dynamic successValue = response['success'];
          if (successValue is bool) success = successValue;
          if (response.containsKey('error')) success = false;
        }

        if (!success) {
          NotifySnackBar.show(
            message ?? "Failed to add area",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Area added successfully",
            SnackBarType.Success,
          );
          await fetchAreas(context: context);
        }
      } else {
        NotifySnackBar.show("Failed to add area", SnackBarType.Fail);
      }
    } catch (e) {
      String errorMessage = "Error adding area";
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          errorMessage = data['message'];
        } else if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ──────────────────────── UPDATE AREA ──────────────────────────────
  Future<void> updateArea({
    required BuildContext context,
    required CustomerAreaRequestModel areaData,
    required int areaId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = AreaDao(AppDatabase.instance);
        final existing = await dao.getAll();
        final newName = (areaData.areaName ?? '').trim().toLowerCase();
        final isDuplicate = existing.any(
          (a) => a.areaName.trim().toLowerCase() == newName && a.id != areaId,
        );
        if (isDuplicate) {
          NotifySnackBar.show('Area name already exists', SnackBarType.Fail);
          return;
        }
        await dao.updateArea(AreasCompanion(
          id: Value(areaId),
          areaName: Value(areaData.areaName ?? ''),
        ));
        NotifySnackBar.show('Area updated successfully', SnackBarType.Success);
        await fetchAreas(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to update area: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _isLoading = true;
      LoaderOverlay.show(context);
      notifyListeners();

      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        ApiEndpoint.updateCustomerArea + areaId.toString(),
        body: areaData.toJson(),
        requiresAuth: true,
      );

      if (response != null) {
        bool success = true;
        String? message;

        if (response is Map) {
          message = (response['message'] ?? response['error'])?.toString();
          final dynamic successValue = response['success'];
          if (successValue is bool) success = successValue;
          if (response.containsKey('error')) success = false;
        }

        if (!success) {
          NotifySnackBar.show(
            message ?? "Failed to update area",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Area updated successfully",
            SnackBarType.Success,
          );
          await fetchAreas(context: context);
        }
      } else {
        NotifySnackBar.show("Failed to update area", SnackBarType.Fail);
      }
    } catch (e) {
      String errorMessage = "Error updating area";
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          errorMessage = data['message'];
        } else if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ──────────────────────── DELETE AREA ──────────────────────────────
  Future<void> deleteArea({
    required BuildContext context,
    required int areaId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final dao = AreaDao(AppDatabase.instance);
        await dao.deleteArea(areaId);
        NotifySnackBar.show('Area deleted successfully', SnackBarType.Success);
        await fetchAreas(context: context);
      } catch (e) {
        NotifySnackBar.show('Failed to delete area: ${e.toString()}', SnackBarType.Fail);
      }
      return;
    }
    try {
      _isLoading = true;
      LoaderOverlay.show(context);
      notifyListeners();

      final apiProvider = ApiProvider();
      final response = await apiProvider.delete(
        ApiEndpoint.deleteCustomerArea + areaId.toString(),
        requiresAuth: true,
      );

      if (response != null) {
        bool success = true;
        String? message;

        if (response is Map) {
          message = (response['message'] ?? response['error'])?.toString();
          final dynamic successValue = response['success'];
          if (successValue is bool) success = successValue;
          if (response.containsKey('error')) success = false;
        }

        if (!success) {
          NotifySnackBar.show(
            message ?? "Failed to delete area",
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            message ?? "Area deleted successfully",
            SnackBarType.Success,
          );
          await fetchAreas(context: context);
        }
      } else {
        // Treat null response as success (204 No Content)
        NotifySnackBar.show("Area deleted successfully", SnackBarType.Success);
        await fetchAreas(context: context);
      }
    } catch (e) {
      String errorMessage = "Error deleting area";
      if (e is DioException && e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('message')) {
          errorMessage = data['message'];
        } else if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
