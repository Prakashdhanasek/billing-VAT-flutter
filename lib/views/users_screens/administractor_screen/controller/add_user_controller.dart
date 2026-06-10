import 'dart:developer';
import 'package:accounting_flutter/model/request_model/master_request_model/create_admin_request_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/create_user_request_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/create_waiter_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_all_users_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class AddUserController extends ChangeNotifier {
  final ApiProvider apiProvider = ApiProvider();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _lastErrorMessage;
  String? get lastErrorMessage => _lastErrorMessage;

  List<GetAllUsersResponseModel> _users = [];
  List<GetAllUsersResponseModel> get users => _users;

  void resetData() {
    _isLoading = false;
    _lastErrorMessage = null;
    _users = [];
    notifyListeners();
  }

  /// Create a new user (Staff or Manager)
  Future<bool> createUser({
    required BuildContext context,
    required CreateStaffOrManagerRequestModel userData,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.post(
        ApiEndpoint.createStaffOrManager,
        body: userData.toJson(),
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        // Check for success message or status
        if (response['message'] != null && 
            response['message'].toString().toLowerCase().contains('success')) {
          log("User created successfully: ${response['message']}");
          _lastErrorMessage = null;
          NotifySnackBar.show(
            response['message'] ?? "User created successfully",
            SnackBarType.Success,
          );
          _isLoading = false;
          notifyListeners();
          return true;
        } else if (response['errors'] != null) {
          // Handle validation errors
          final errors = response['errors'];
          String errorMessage = "Failed to create user";
          
          if (errors is List && errors.isNotEmpty) {
            // errors is a list of strings
            errorMessage = errors[0].toString();
          } else if (errors is Map) {
            // errors is a map of field errors
            final firstError = errors.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              errorMessage = firstError[0].toString();
            } else {
              errorMessage = firstError.toString();
            }
          }
          
          log("Failed to create user: $errorMessage");
          _lastErrorMessage = errorMessage;
          NotifySnackBar.show(errorMessage, SnackBarType.Fail);
        } else {
          log("Failed to create user: ${response['message'] ?? 'Unknown error'}");
          _lastErrorMessage = response['message'] ?? "Failed to create user";
          NotifySnackBar.show(
            response['message'] ?? "Failed to create user",
            SnackBarType.Fail,
          );
        }
      } else {
        _lastErrorMessage = "Failed to create user";
        NotifySnackBar.show(
          "Failed to create user",
          SnackBarType.Fail,
        );
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error creating user: $e');
      log('Stacktrace: $stacktrace');
      _lastErrorMessage = "Error creating user";
      NotifySnackBar.show(
        "Error creating user",
        SnackBarType.Fail,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    
    return false;
  }

  /// Create a new waiter
  Future<bool> createWaiter({
    required BuildContext context,
    required CreateWaiterRequestModel waiterData,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.post(
        ApiEndpoint.createWaiter,
        body: waiterData.toJson(),
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response is Map) {
        if (response['message'] != null &&
            response['message'].toString().toLowerCase().contains('success')) {
          log("Waiter created successfully: ${response['message']}");
          NotifySnackBar.show(
            response['message'] ?? "Waiter created successfully",
            SnackBarType.Success,
          );
          _isLoading = false;
          notifyListeners();
          return true;
        } else if (response['errors'] != null) {
          final errors = response['errors'];
          String errorMessage = "Failed to create waiter";

          if (errors is List && errors.isNotEmpty) {
            errorMessage = errors[0].toString();
          } else if (errors is Map) {
            final firstError = errors.values.first;
            if (firstError is List && firstError.isNotEmpty) {
              errorMessage = firstError[0].toString();
            }
          }

          log("Failed to create waiter: $errorMessage");
          NotifySnackBar.show(errorMessage, SnackBarType.Fail);
        } else {
          log("Failed to create waiter: ${response['message'] ?? 'Unknown error'}");
          NotifySnackBar.show(
            response['message'] ?? "Failed to create waiter",
            SnackBarType.Fail,
          );
        }
      } else {
        NotifySnackBar.show(
          "Failed to create waiter",
          SnackBarType.Fail,
        );
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error creating waiter: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show(
        "Error creating waiter",
        SnackBarType.Fail,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return false;
  }

  /// Toggle waiter active status
  Future<bool> toggleWaiterStatus({
    required BuildContext context,
    required String userId,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      LoaderOverlay.show(context);

      final response = await apiProvider.put(
        "${ApiEndpoint.toggleWaiter}$userId/toggle",
        body: {},
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response is Map) {
        if (response['message'] != null &&
            response['message'].toString().toLowerCase().contains('success')) {
          NotifySnackBar.show(
            response['message'] ?? "Waiter status updated successfully",
            SnackBarType.Success,
          );
          // Update local user list
          final index = _users.indexWhere((u) => u.id == userId);
          if (index != -1) {
            _users[index].isActive = !(_users[index].isActive ?? true);
            notifyListeners();
          }
          return true;
        } else {
          NotifySnackBar.show(
            response['message'] ?? "Failed to update waiter status",
            SnackBarType.Fail,
          );
        }
      } else {
        NotifySnackBar.show(
          "Failed to update waiter status",
          SnackBarType.Fail,
        );
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error toggling waiter status: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show(
        "Error updating waiter status",
        SnackBarType.Fail,
      );
    }
    return false;
  }

  /// Get all users (Admin, Manager, Staff)
  Future<void> getAllUsers({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.get(
        ApiEndpoint.getAllUsers,
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null && response is List) {
        _users = response
            .map((user) => GetAllUsersResponseModel.fromJson(user))
            .toList();
        log("Fetched ${_users.length} users successfully");
        notifyListeners();
      } else {
        log("Failed to fetch users: Invalid response format");
        NotifySnackBar.show(
          "Failed to fetch users",
          SnackBarType.Fail,
        );
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error fetching users: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show(
        "Error fetching users",
        SnackBarType.Fail,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Delete a user by userId
  Future<bool> deleteUser({
    required BuildContext context,
    required String userId,
  }) async {
    if (OfflineManager.isOffline) return false;
    try {
      _isLoading = true;
      notifyListeners();

      LoaderOverlay.show(context);

      final response = await apiProvider.delete(
        "${ApiEndpoint.deleteUser}$userId",
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        final message = response is Map ? response['message']?.toString() : null;
        if (message != null && message.toLowerCase().contains('success')) {
          log("User deleted successfully: $message");
          _users.removeWhere((u) => u.id == userId);
          notifyListeners();
          NotifySnackBar.show(message, SnackBarType.Success);
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          final errorMsg = (response is Map ? response['message']?.toString() : null) ?? "Failed to delete user";
          log("Failed to delete user: $errorMsg");
          NotifySnackBar.show(errorMsg, SnackBarType.Fail);
        }
      } else {
        // 204 No Content or empty response treated as success
        _users.removeWhere((u) => u.id == userId);
        notifyListeners();
        NotifySnackBar.show("User deleted successfully", SnackBarType.Success);
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e, stacktrace) {
      LoaderOverlay.hide();
      log('Error deleting user: $e');
      log('Stacktrace: $stacktrace');
      NotifySnackBar.show("Error deleting user", SnackBarType.Fail);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }
}