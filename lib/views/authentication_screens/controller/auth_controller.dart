import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/model/request_model/signin_request_model.dart';
import 'package:accounting_flutter/model/request_model/signup_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/initial_sync_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/order_hub_service.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/authentication_screens/login_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';
import 'package:accounting_flutter/views/module_screen/controller/module_controller.dart';
import 'package:accounting_flutter/views/module_screen/ui/module_set_screen.dart';
import 'package:accounting_flutter/views/Store_creation/ui/store_setup_screen.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AuthController extends ChangeNotifier {
  loginAccount({
    required String phoneNumber,
    required String password,
    required bool rememberMe,
    required BuildContext context,
  }) async {
    try {
      LoaderOverlay.show(context);
      SignInRequestModel signInRequestModel = SignInRequestModel(
        phoneNumber: phoneNumber,
        password: password,
      );
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.signIn,
        body: signInRequestModel.toJson(),
      );

      if (response != null) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          notifyListeners();
          return;
        } else if (response['message'] == "Login successful" &&
            response['accessToken'] != null) {
          // Save access token and refresh token
          await SecureStorage.storeAccessToken(response['accessToken']);
          if (response['refreshToken'] != null) {
            await SecureStorage.storeRefreshToken(response['refreshToken']);
          }
          // Save user role
          if (response['role'] != null) {
            await SecureStorage.storeUserRole(response['role']);
          }
          // Save store id
          if (response['storeId'] != null) {
            await SecureStorage.storeStoreId(response['storeId'].toString());
          }

          // Detect Offline plan branches
          final branchSubscriptions = response['branchSubscriptions'] as List?;
          bool isOfflinePlan = false;
          int? offlineBranchId;
          String? subscriptionDeviceId;

          if (branchSubscriptions != null) {
            for (final branch in branchSubscriptions) {
              final activeSub = branch['activeSubscription'];
              // Extract branchId for ALL plan types
              final bId = branch['branchId'] is int
                  ? branch['branchId'] as int
                  : int.tryParse(branch['branchId']?.toString() ?? '');
              // Store first valid branchId so offline/queued sales use the server ID
              if (bId != null && bId > 0) {
                await SecureStorage.storeBranchId(bId.toString());
              }
              if (activeSub != null &&
                  activeSub['planType']?.toString().toLowerCase() == 'offline') {
                isOfflinePlan = true;
                offlineBranchId = bId;
                subscriptionDeviceId = activeSub['deviceId']?.toString();
                // Save branch name for offline display
                final branchName = branch['branchName']?.toString() ?? '';
                if (branchName.isNotEmpty) {
                  await SecureStorage.storeBranchName(branchName);
                }
              }
            }
          }

          // Device lock check for offline plan
          if (isOfflinePlan && subscriptionDeviceId != null && subscriptionDeviceId.isNotEmpty) {
            final localDeviceId = await SecureStorage.getDeviceId();
            await SecureStorage.storeSubscriptionDeviceId(subscriptionDeviceId);
            log('Device check: local=$localDeviceId, subscription=$subscriptionDeviceId');
            if (localDeviceId != subscriptionDeviceId) {
              LoaderOverlay.hide();
              if (context.mounted) {
                _showDeviceBlockedDialog(context);
              }
              return;
            }
          }

          // Fetch full profile from /api/Account/me and cache for offline use
          try {
            final profileResponse = await apiProvider.get('/api/Account/me', requiresAuth: true);
            if (profileResponse != null && profileResponse is Map<String, dynamic>) {
              final fullName = profileResponse['fullName']?.toString() ?? '';
              final email = profileResponse['email']?.toString() ?? '';
              final phone = profileResponse['phone']?.toString() ?? '';
              final storeName = profileResponse['storeName']?.toString() ?? '';
              final role = profileResponse['role']?.toString() ?? '';
              if (fullName.isNotEmpty) await SecureStorage.storeUserName(fullName);
              if (email.isNotEmpty) await SecureStorage.storeUserEmail(email);
              if (phone.isNotEmpty) await SecureStorage.storeUserPhone(phone);
              if (role.isNotEmpty) await SecureStorage.storeUserRole(role);
              // Cache store name
              if (storeName.isNotEmpty) await SecureStorage.storeStoreName(storeName);
              // Cache modules list
              final modulesList = profileResponse['modules'];
              if (modulesList is List && modulesList.isNotEmpty) {
                await SecureStorage.storeUserModules(modulesList.map((m) => m.toString()).toList());
              }
              // Cache branch id and name from profile branches list
              final branches = profileResponse['branches'] as List?;
              if (branches != null && branches.isNotEmpty) {
                final firstBranch = branches.first;
                final profileBranchId = firstBranch['id'];
                if (profileBranchId != null) {
                  await SecureStorage.storeBranchId(profileBranchId.toString());
                }
                final branchName = firstBranch['name']?.toString() ?? '';
                if (branchName.isNotEmpty) await SecureStorage.storeBranchName(branchName);
              }
              log('Profile cached: fullName=$fullName, email=$email, phone=$phone, role=$role');
            }
          } catch (e) {
            log('Failed to fetch /api/Account/me at login: $e');
            // Fallback: save fullName from login response or JWT
            if (response['fullName'] != null) {
              await SecureStorage.storeUserName(response['fullName'].toString());
            } else {
              final token = response['accessToken']?.toString() ?? '';
              final parts = token.split('.');
              if (parts.length == 3) {
                try {
                  final payload = parts[1];
                  final normalized = base64Url.normalize(payload);
                  final decoded = utf8.decode(base64Url.decode(normalized));
                  final Map<String, dynamic> claims = Map<String, dynamic>.from(
                    const JsonDecoder().convert(decoded) as Map,
                  );
                  final fullName = claims['FullName']?.toString() ?? '';
                  if (fullName.isNotEmpty) await SecureStorage.storeUserName(fullName);
                } catch (_) {}
              }
            }
          }

          // Store offline plan info and trigger initial sync
          if (isOfflinePlan) {
            await OfflineManager.setOffline(true);
            if (offlineBranchId != null) {
              await SecureStorage.storeBranchId(offlineBranchId.toString());
            }
            // Download master data only if local DB is empty (first-time setup)
            final syncService = InitialSyncService();
            final localItems = await AppDatabase.instance
                .select(AppDatabase.instance.items)
                .get();
            if (localItems.isEmpty) {
              await syncService.syncAll();
            } else {
              // Items already synced — re-sync store details & logo, then ensure
              // images are cached and default ledgers exist
              await syncService.syncStoreDetails();
              await syncService.preCacheStoreLogo();
              await syncService.preCacheItemImages();
              await syncService.seedDefaultLedgers();
            }
          } else {
            await OfflineManager.setOffline(false);
            // Cache master data locally for offline sales capability in online module
            _cacheMasterDataInBackground();
          }

          // Check if storeId is null - user needs to create a store
          if (response['storeId'] == null) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => StoreSetupScreen(adminId: response['userId']),
              ),
              (route) => false,
            );
          } else {
            // Check if user has any assigned modules
            final moduleController = context.read<ModuleController>();
            final userModules = await moduleController.fetchUserModules(context: context);

            if (userModules.isEmpty) {
              // No modules assigned, navigate to Module Set Screen
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const ModuleSetScreen(),
                ),
                (route) => false,
              );
            } else {
              // Connect order hub for real-time new-order notifications
              final branchIdStr = await SecureStorage.getBranchId();
              final branchId = int.tryParse(branchIdStr ?? '');
              debugPrint('OrderHub: branchIdStr=$branchIdStr branchId=$branchId mounted=${context.mounted}');
              if (context.mounted && branchId != null) {
                context.read<OrderHubService>().connect(branchId);
              }

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const BottomNavigationScreen(),
                ),
                (route) => false,
              );
            }
          }
        } else if (response['errors'] != null) {
          NotifySnackBar.show(
            response['errors'].first.toString(),
            SnackBarType.Fail,
          );
        } else {
          NotifySnackBar.show(
            "Login failed. Please check your credentials.",
            SnackBarType.Fail,
          );
        }

        notifyListeners();
      } else {
        NotifySnackBar.show(
          "No internet connection. Please check your network and try again.",
          SnackBarType.Fail,
        );
        notifyListeners();
      }
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 401) {
        final data = e.response?.data;
        final message = data is Map ? data['message'] : null;
        NotifySnackBar.show(
          message ?? "Invalid credentials",
          SnackBarType.Fail,
        );
      } else if (e is DioException &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.sendTimeout ||
              e.type == DioExceptionType.receiveTimeout) ||
          e is SocketException) {
        NotifySnackBar.show(
          "No internet connection. Please check your network and try again.",
          SnackBarType.Fail,
        );
      } else {
        NotifySnackBar.show(
          "An error occurred: ${e.toString()}",
          SnackBarType.Fail,
        );
      }
      notifyListeners();
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Check if a phone number is already registered (iOS unified login flow)
  /// Returns a map with 'success' (bool) and 'message' (String) from the API.
  Future<Map<String, dynamic>?> checkPhoneExists({
    required BuildContext context,
    required String phone,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.iosLoginCheck,
        body: {"number": phone},
      );
      if (response != null && response is Map) {
        return {
          'success': response['success'] == true,
          'message': response['message']?.toString() ?? '',
        };
      }
      return null;
    } on DioException catch (e) {
      log('iosLoginCheck error: ${e.response?.statusCode}');
      return null;
    } catch (e) {
      log('iosLoginCheck error: $e');
      return null;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Verify OTP for iOS login (new user OTP flow)
  /// Returns a map with 'success' (bool) and 'message' (String).
  Future<Map<String, dynamic>?> verifyIosLoginOtp({
    required BuildContext context,
    required String phone,
    required String otp,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.iosLoginOtpVerify,
        body: {"number": phone, "otp": otp},
      );
      if (response != null && response is Map) {
        return {
          'success': response['success'] == true,
          'message': response['message']?.toString() ?? '',
        };
      }
      return null;
    } on DioException catch (e) {
      log('iosLoginOtpVerify error: ${e.response?.statusCode}');
      final data = e.response?.data;
      if (data is Map) {
        return {
          'success': false,
          'message': data['message']?.toString() ?? 'OTP verification failed',
        };
      }
      return null;
    } catch (e) {
      log('iosLoginOtpVerify error: $e');
      return null;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Send OTP for buyer registration
  Future<bool> sendBuyerOtp({
    required BuildContext context,
    required String mobileNumber,
    required String fullName,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.buyerSendOtp,
        body: {
          "mobileNumber": mobileNumber,
          "fullName": fullName,
        },
      );

      if (response != null) {
        final message = response is Map
            ? (response['message'] ?? '').toString()
            : '';

        if (message.toLowerCase().contains('otp sent')) {
          NotifySnackBar.show(message, SnackBarType.Success);
          return true;
        } else if (message.isNotEmpty) {
          NotifySnackBar.show(message, SnackBarType.Fail);
          return false;
        } else {
          NotifySnackBar.show("OTP sent successfully", SnackBarType.Success);
          return true;
        }
      } else {
        NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['error'] ?? data['title'];
        if (message != null) {
          NotifySnackBar.show(message.toString(), SnackBarType.Fail);
        } else {
          NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
        }
      } else {
        NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      NotifySnackBar.show("An error occurred: ${e.toString()}", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Register a new buyer account
  Future<bool> registerBuyer({
    required String fullName,
    required String mobileNumber,
    required String email,
    required String password,
    required String otp,
    required String location,
    required BuildContext context,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final body = {
        "fullName": fullName,
        "mobileNumber": mobileNumber,
        "email": email,
        "password": password,
        "otp": otp,
        "location": location,
      };

      final response = await apiProvider.post(
        ApiEndpoint.buyerRegister,
        body: body,
      );

      if (response != null) {
        if (response is Map && response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }

        if (response is Map && response['errors'] != null) {
          final errors = response['errors'];
          NotifySnackBar.show(
            errors is List ? errors.first.toString() : errors.toString(),
            SnackBarType.Fail,
          );
          return false;
        }

        NotifySnackBar.show(
          response is Map && response['message'] != null
              ? response['message']
              : "Buyer registered successfully!",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to register buyer", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['error'] ?? data['title'];
        if (message != null) {
          NotifySnackBar.show(message.toString(), SnackBarType.Fail);
        } else {
          NotifySnackBar.show("Failed to register buyer", SnackBarType.Fail);
        }
      } else {
        NotifySnackBar.show("Failed to register buyer", SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  createAccount({
    required String fullName,
    required String phone,
    required String email,
    required String role,
    String? state,
    String? referralCode,
    required BuildContext context,
  }) async {
    try {
      LoaderOverlay.show(context);
      SignUpRequestModel signUpRequestModel = SignUpRequestModel(
        fullName: fullName,
        phone: phone,
        email: email,
        role: role,
        state: state,
        referralCode: referralCode,
      );
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.signUp,
        body: signUpRequestModel.toJson(),
      );

      if (response != null) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          notifyListeners();
          return null;
        } else if (response['message'] != null &&
            (response['message'].toString().toLowerCase().contains('registered successfully') ||
             response['message'].toString().toLowerCase().contains('created successfully'))) {
          NotifySnackBar.show(
            response['message'],
            SnackBarType.Success,
          );
          // Return adminId from response
          final adminId = response['adminId'];
          notifyListeners();
          return adminId;
        } else if (response['errors'] != null) {
          NotifySnackBar.show(
            response['errors'] is List
                ? response['errors'].first.toString()
                : response['errors'].toString(),
            SnackBarType.Fail,
          );
          notifyListeners();
          return null;
        } else if (response['message'] != null) {
          // Handle error messages (e.g., 409 conflict)
          NotifySnackBar.show(response['message'], SnackBarType.Fail);
          notifyListeners();
          return null;
        }

        notifyListeners();
        return null;
      } else {
        NotifySnackBar.show("Failed to create account", SnackBarType.Fail);
        notifyListeners();
        return null;
      }
    } catch (e) {
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      notifyListeners();
      return null;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Send OTP to the given email for onboarding verification
  Future<bool> sendOtp({
    required BuildContext context,
    required String email,
    required String phone,
    required String fullName,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      log("Sending OTP to email ---> $email");

      final response = await apiProvider.post(
        ApiEndpoint.sendOtp,
        body: {
          "email": email,
          "phone": phone,
          "fullName": fullName,
        },
      );

      if (response != null) {
        final message = response is Map
            ? (response['message'] ?? '').toString()
            : '';
        log("Send OTP response ---> $response");

        // Check if response indicates success (API returns 400 error data as normal response)
        if (message.toLowerCase().contains('success') || message.toLowerCase().contains('otp sent')) {
          NotifySnackBar.show(message, SnackBarType.Success);
          return true;
        } else if (message.isNotEmpty) {
          // Error response (e.g., "This email is already registered.")
          NotifySnackBar.show(message, SnackBarType.Fail);
          return false;
        } else {
          NotifySnackBar.show("OTP sent successfully", SnackBarType.Success);
          return true;
        }
      } else {
        NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      log("Send OTP DioException ---> ${e.response?.data}");
      final data = e.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['error'] ?? data['title'];
        if (message != null) {
          NotifySnackBar.show(message.toString(), SnackBarType.Fail);
        } else {
          NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
        }
      } else {
        NotifySnackBar.show("Failed to send OTP", SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      log("Send OTP error ---> $e");
      NotifySnackBar.show("An error occurred: ${e.toString()}", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Create user and store in a single onboarding API call
  Future<bool> createUserAndStore({
    required BuildContext context,
    required String fullName,
    required String phone,
    required String email,
    required String state,
    required String storeLocation,
    required String otp,
    required String password,
    required String confirmPassword,
    required String storeName,
    String? referralCode,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      // Build FormData - branches hardcoded with branchName = storeName
      final formData = FormData.fromMap({
        "FullName": fullName,
        "Phone": phone,
        "Email": email,
        "City": storeLocation,
        "State": state,
        "Otp": otp,
        "Password": password,
        "ConfirmPassword": confirmPassword,
        "Role": "Administrator",
        if (referralCode != null && referralCode.isNotEmpty)
          "ReferralCode": referralCode,
        "StoreName": storeName,
        "Branches[0].BranchName": storeLocation,
        "Branches[0].State": state,
      });

      log("Creating user and store ---> FullName: $fullName, Email: $email, StoreName: $storeName");

      final response = await apiProvider.postFormData(
        ApiEndpoint.createUserAndStore,
        formData: formData,
      );

      if (response != null) {
        if (response is Map && response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }

        log("User and store created successfully ---> $response");
        NotifySnackBar.show(
          "Account created successfully! Please login.",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show("Failed to create account", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      log("Onboarding DioException ---> ${e.response?.data}");
      final data = e.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['error'] ?? data['title'];
        if (data['errors'] != null) {
          final errors = data['errors'];
          if (errors is Map) {
            final firstError = errors.values.first;
            NotifySnackBar.show(
              firstError is List ? firstError.first.toString() : firstError.toString(),
              SnackBarType.Fail,
            );
          } else {
            NotifySnackBar.show(errors.toString(), SnackBarType.Fail);
          }
        } else if (message != null) {
          NotifySnackBar.show(message.toString(), SnackBarType.Fail);
        } else {
          NotifySnackBar.show("Failed to create account", SnackBarType.Fail);
        }
      } else {
        NotifySnackBar.show("Failed to create account", SnackBarType.Fail);
      }
      return false;
    } catch (e) {
      log("Onboarding error ---> $e");
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  forgotPassword({
    required String phoneNumber,
    required BuildContext context,
  }) async {
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.forgotPassword,
        body: {"phoneNumber": phoneNumber},
      );

      if (response != null) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
        } else if (response['errors'] != null) {
          NotifySnackBar.show(
            response['errors'] is List
                ? response['errors'].first.toString()
                : response['errors'].toString(),
            SnackBarType.Fail,
          );
        } else if (response['message'] != null) {
          NotifySnackBar.show(response['message'], SnackBarType.Success);
          Navigator.pop(context);
        } else {
          NotifySnackBar.show(
            "Password reset link sent successfully",
            SnackBarType.Success,
          );
          Navigator.pop(context);
        }
      } else {
        NotifySnackBar.show("Failed to send reset link", SnackBarType.Fail);
      }
      notifyListeners();
    } catch (e) {
      NotifySnackBar.show(
        "An error occurred: ${e.toString()}",
        SnackBarType.Fail,
      );
      notifyListeners();
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Cache master data in background for online module offline sales support
  void _cacheMasterDataInBackground() {
    Future(() async {
      try {
        log('AuthController: Caching master data for online module...');
        final syncService = InitialSyncService();
        await syncService.syncCategories();
        await syncService.syncItems();
        await syncService.syncCustomers();
        await syncService.syncVendors();
        await syncService.syncBranches();
        await syncService.syncOrderTypes();
        await syncService.syncPermissions();
        await syncService.syncQuotations();
        await syncService.syncUserModules();
        log('AuthController: Master data cached successfully');
      } catch (e) {
        log('AuthController: Background cache error — $e');
      }
    });
  }

  /// Show device-blocked dialog from login flow
  void _showDeviceBlockedDialog(BuildContext context) {
    showDeviceBlockedDialog(context);
  }

  /// Static method to show device-blocked dialog (used by splash screen)
  static void showDeviceBlockedDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.devices_other, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Device Not Authorized',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: const Text(
            'This offline subscription is registered to a different device. '
            'You can only use the offline module on the device where the subscription was activated.\n\n'
            'Please contact support if you need to transfer your subscription to this device.',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await SecureStorage.deleteAllTokens();
                OfflineManager.reset();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => LoginScreen()),
                    (route) => false,
                  );
                }
              },
              child: const Text('Go to Login'),
            ),
          ],
        ),
      ),
    );
  }
}
