import 'dart:developer';
import 'package:accounting_flutter/model/request_model/create_user_permission_model.dart' as request;
import 'package:accounting_flutter/model/response_model/users_model/get_users_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class PermissionController extends ChangeNotifier {
  final ApiProvider apiProvider = ApiProvider();

  UserPermissionResponseModel? _userPermission;
  UserPermissionResponseModel? get userPermission => _userPermission;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Track modified permissions
  Map<int, bool> _modifiedPermissions = {};
  Map<int, bool> get modifiedPermissions => _modifiedPermissions;

  bool get hasModifications => _modifiedPermissions.isNotEmpty;

  void resetData() {
    _userPermission = null;
    _isLoading = false;
    _modifiedPermissions = {};
    notifyListeners();
  }

  /// Get user permissions
  Future<void> getUserPermission({
    required BuildContext context,
    required String userId,
  }) async {
    if (OfflineManager.isOffline) return;
    try {
      _userPermission = null;
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.get(
        "${ApiEndpoint.getUserPermissionById}$userId",
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        _userPermission = UserPermissionResponseModel.fromJson(response);
        _modifiedPermissions.clear();
        log("User permissions fetched successfully");
        notifyListeners();
      } else {
        NotifySnackBar.show(
          "Failed to load user permissions",
          SnackBarType.Fail,
        );
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error fetching user permissions: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show(
        "Error loading user permissions",
        SnackBarType.Fail,
      );
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  /// Toggle permission status
  void togglePermission(int permissionId, bool currentValue) {
    _modifiedPermissions[permissionId] = !currentValue;
    notifyListeners();
  }

  /// Get permission value (modified or original)
  bool getPermissionValue(int permissionId, bool originalValue) {
    return _modifiedPermissions.containsKey(permissionId)
        ? _modifiedPermissions[permissionId]!
        : originalValue;
  }

  /// Clear all modifications
  void clearModifications() {
    _modifiedPermissions.clear();
    notifyListeners();
  }

  /// Update user permissions (API call)
  Future<bool> updateUserPermissions({
    required BuildContext context,
    required String userId,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      // Build the list of permissions to update
      final List<request.Permissions> permissionsToUpdate = [];
      
      // Get all permissions from the current user permission data
      final allPermissions = _userPermission?.permissions ?? [];
      
      for (var permission in allPermissions) {
        final permissionId = permission.id;
        final originalValue = permission.isGranted ?? false;
        
        if (permissionId != null) {
          // Get the final value (modified or original)
          final finalValue = getPermissionValue(permissionId, originalValue);
          
          permissionsToUpdate.add(
            request.Permissions(
              permissionId: permissionId,
              isGranted: finalValue,
            ),
          );
        }
      }

      // Create request model
      final requestModel = request.CreateUserPermissionRequestModel(
        branchId: null,
        permissions: permissionsToUpdate,
      );

      // Make API call
      final response = await apiProvider.post(
        "${ApiEndpoint.updateUserPermission}$userId",
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        NotifySnackBar.show(
          "${_modifiedPermissions.length} permissions updated successfully",
          SnackBarType.Success,
        );

        // Refresh permissions to get updated data
        await getUserPermission(context: context, userId: userId);
        
        return true;
      } else {
        NotifySnackBar.show(
          "Failed to update permissions",
          SnackBarType.Fail,
        );
        return false;
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error updating permissions: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show(
        "Error updating permissions",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}