import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/response_model/module_response_model.dart';
import 'package:accounting_flutter/model/response_model/user_module_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class ModuleController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<ModuleResponseModel> _modules = [];
  List<ModuleResponseModel> get modules => _modules;

  List<UserModuleResponseModel> _userModules = [];
  List<UserModuleResponseModel> get userModules => _userModules;

  // ------------------- GET ALL MODULES -------------------

  Future<void> fetchAllModules({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        // In offline mode, modules are the same as user modules
        final db = AppDatabase.instance;
        final rows = await db.select(db.userModules).get();
        _modules = rows.map((r) => ModuleResponseModel(
          id: r.moduleId,
          moduleName: r.moduleName,
        )).toList();
        log("Modules fetched from local DB ---> ${_modules.length}");
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          ApiEndpoint.getModules,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _modules = response
              .map((e) => ModuleResponseModel.fromJson(e))
              .toList();
          log("Modules fetched successfully ---> ${_modules.length}");
        } else {
          // API returned null (e.g. no internet), try local DB fallback
          final db = AppDatabase.instance;
          final rows = await db.select(db.userModules).get();
          if (rows.isNotEmpty) {
            _modules = rows.map((r) => ModuleResponseModel(
              id: r.moduleId,
              moduleName: r.moduleName,
            )).toList();
            log("Modules fallback from local DB ---> ${_modules.length}");
          } else {
            _modules = [];
            log("No modules found");
          }
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Fetch modules error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------- GET USER MODULES -------------------

  Future<List<UserModuleResponseModel>> fetchUserModules({
    required BuildContext context,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.userModules).get();
        _userModules = rows.map((r) => UserModuleResponseModel(
          id: r.id,
          userId: r.userId,
          storeId: r.storeId,
          moduleId: r.moduleId,
          moduleName: r.moduleName,
          isActive: r.isActive,
          assignedDate: r.assignedDate.toIso8601String(),
        )).toList();
        log("User modules fetched from local DB ---> ${_userModules.length}");

        if (_userModules.isNotEmpty && _userModules.first.moduleName != null) {
          await SecureStorage.storeUserModuleName(_userModules.first.moduleName!);
        }
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          ApiEndpoint.getUserModules,
          requiresAuth: true,
        );

        if (response != null && response is List) {
          _userModules = response
              .map((e) => UserModuleResponseModel.fromJson(e))
              .toList();
          log("User modules fetched successfully ---> ${_userModules.length}");

          // Store the first active module name locally
          if (_userModules.isNotEmpty && _userModules.first.moduleName != null) {
            await SecureStorage.storeUserModuleName(_userModules.first.moduleName!);
          }
        } else {
          // API returned null (e.g. no internet), try local DB fallback
          final db = AppDatabase.instance;
          final rows = await db.select(db.userModules).get();
          if (rows.isNotEmpty) {
            _userModules = rows.map((r) => UserModuleResponseModel(
              id: r.id,
              userId: r.userId,
              storeId: r.storeId,
              moduleId: r.moduleId,
              moduleName: r.moduleName,
              isActive: r.isActive,
              assignedDate: r.assignedDate.toIso8601String(),
            )).toList();
            log("User modules fallback from local DB ---> ${_userModules.length}");
            if (_userModules.isNotEmpty && _userModules.first.moduleName != null) {
              await SecureStorage.storeUserModuleName(_userModules.first.moduleName!);
            }
          } else {
            _userModules = [];
            log("No user modules found");
          }
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
      log("Fetch user modules error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _userModules;
  }

  // ------------------- ASSIGN USER MODULE (POST) -------------------

  Future<bool> assignUserModule({
    required BuildContext context,
    required int moduleId,
    String? moduleName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.assignUserModule,
        body: {"moduleId": moduleId},
        requiresAuth: true,
      );

      if (response != null && response is Map && response.containsKey('error')) {
        _errorMessage = response['error'];
        log("Assign module error ---> $_errorMessage");
        NotifySnackBar.show(
          _errorMessage ?? "Failed to assign module",
          SnackBarType.Fail,
        );
        return false;
      }

      log("Module assigned successfully ---> $response");

      // Store the module name locally
      if (moduleName != null && moduleName.isNotEmpty) {
        await SecureStorage.storeUserModuleName(moduleName);
      }

      NotifySnackBar.show(
        "Module assigned successfully",
        SnackBarType.Success,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Assign module error ---> $_errorMessage");
      NotifySnackBar.show(
        "Failed to assign module",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
