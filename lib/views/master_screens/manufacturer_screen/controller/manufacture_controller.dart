import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:accounting_flutter/network/api_provider.dart' show ApiProvider;
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class ManufactureController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  //get all Manufacture
  List<GetAllManufacture> _getAllManufacture = [];
  List<GetAllManufacture> get getAllManufacture => _getAllManufacture;

  // ✅ master list for search
  List<GetAllManufacture> _allManufacture = [];

  // ✅ store search text (optional)
  String _searchQuery = "";
  String get searchQuery => _searchQuery;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllManufacture = [];
    _allManufacture = [];
    _searchQuery = "";
    notifyListeners();
  }

  Future<void> fetchAllManufacturer({required BuildContext context}) async {
    _isLoading = true;
    if (!OfflineManager.isOffline) LoaderOverlay.show(context);
    _errorMessage = null;
    _getAllManufacture = [];
    _allManufacture = [];
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.manufacturers).get();
        _getAllManufacture = rows.map((r) => GetAllManufacture(
          id: r.id,
          code: r.code,
          name: r.name,
          email: r.email,
          phone: r.phone,
        )).toList();
        _allManufacture = List.from(_getAllManufacture);
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/Manufacturer",
          requiresAuth: true,
        );
        final jsonString = jsonEncode(response);

        _getAllManufacture = getAllManufactureFromJson(jsonString);

        // ✅ keep a master copy
        _allManufacture = List.from(_getAllManufacture);
      }

      // ✅ if search already typed, keep filtering after refresh
      if (_searchQuery.isNotEmpty) {
        searchManufacturer(_searchQuery);
      }

      log("fetchAllManufacturercount ---> ${_getAllManufacture.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchAllManufacturer get error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      if (!OfflineManager.isOffline) LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // 🔍 SEARCH FUNCTION
  void searchManufacturer(String query) {
    _searchQuery = query.trim();

    if (_searchQuery.isEmpty) {
      _getAllManufacture = List.from(_allManufacture);
    } else {
      final q = _searchQuery.toLowerCase();

      _getAllManufacture = _allManufacture.where((m) {
        final name = (m.name ?? "").toLowerCase();
        final code = (m.code ?? "").toLowerCase();
        final email = (m.email ?? "").toLowerCase();
        final phone = (m.phone ?? "").toLowerCase();

        return name.contains(q) ||
            code.contains(q) ||
            email.contains(q) ||
            phone.contains(q);
      }).toList();
    }

    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = "";
    _getAllManufacture = List.from(_allManufacture);
    notifyListeners();
  }

  /// Silent reset for use in dispose() — does NOT call notifyListeners()
  void resetSearchOnDispose() {
    _searchQuery = "";
    _getAllManufacture = List.from(_allManufacture);
  }

  // add Manufacture
  Future<void> addManufacture({
    required BuildContext context,
    required String name,
    String? email,
    String? phone,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        notifyListeners();
        final db = AppDatabase.instance;
        final existing = await db.select(db.manufacturers).get();
        final nextNum = existing.length + 1;
        final code = 'MAN${nextNum.toString().padLeft(3, '0')}';
        await db.into(db.manufacturers).insert(ManufacturersCompanion(
          code: Value(code),
          name: Value(name),
          email: Value(email),
          phone: Value(phone),
        ));
        _errorMessage = null;
      } catch (e) {
        _errorMessage = e.toString();
      } finally {
        _isLoading = false;
        notifyListeners();
        await fetchAllManufacturer(context: context);
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final body = <String, dynamic>{"name": name};
      if (email != null && email.isNotEmpty) body["email"] = email;
      if (phone != null && phone.isNotEmpty) body["phone"] = phone;
      final response = await apiProvider.post(
        "/api/Manufacturer",
        body: body,
        requiresAuth: true,
      );

      if (response == null) {
        _errorMessage = 'Failed to add manufacturer';
        return;
      }

      if (response is Map && response['success'] == false) {
        _errorMessage = response['message'] ?? 'Failed to add manufacturer';
        return;
      }

      log("Manufacture created response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllManufacturer(context: context);
    } catch (e) {
      _errorMessage = _extractErrorMessage(e, 'Error adding manufacturer');
      log("Manufacture add error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------- DELETE -------------------
  Future<bool> deleteManufacture({
    required BuildContext context,
    required int id,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        LoaderOverlay.show(context);
        notifyListeners();
        final db = AppDatabase.instance;
        await (db.delete(db.manufacturers)
              ..where((t) => t.id.equals(id)))
            .go();
        _errorMessage = null;
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        return false;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        await fetchAllManufacturer(context: context);
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      await apiProvider.delete("/api/Manufacturer/$id", requiresAuth: true);

      // ignore: use_build_context_synchronously
      await fetchAllManufacturer(context: context);
      return true;
    } catch (e) {
      _errorMessage = _extractErrorMessage(e, 'Error deleting manufacturer');
      log("Manufacture delete error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // update
  Future<void> updateManufacture({
    required BuildContext context,
    required int id,
    required String name,
    String? email,
    String? phone,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        _errorMessage = null;
        LoaderOverlay.show(context);
        notifyListeners();
        final db = AppDatabase.instance;
        await (db.update(db.manufacturers)
              ..where((t) => t.id.equals(id)))
            .write(ManufacturersCompanion(
          name: Value(name),
          email: Value(email),
          phone: Value(phone),
        ));
        _errorMessage = null;
      } catch (e) {
        _errorMessage = e.toString();
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        await fetchAllManufacturer(context: context);
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        "/api/Manufacturer/$id",
        body: {
          "name": name,
          "email": email ?? "",
          "phone": phone ?? "",
        },
        requiresAuth: true,
      );

      if (response is Map && response['success'] == false) {
        _errorMessage = response['message'] ?? 'Failed to update manufacturer';
        return;
      }

      log("Manufacturer Update response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllManufacturer(context: context);
    } catch (e) {
      _errorMessage = _extractErrorMessage(e, 'Error updating manufacturer');
      log("Manufacturer Update error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  String _extractErrorMessage(dynamic e, String fallback) {
    if (e is DioException && e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic> && data.containsKey('message')) {
        return data['message'];
      }
      if (data is String && data.isNotEmpty) {
        return data;
      }
    }
    return fallback;
  }
}
