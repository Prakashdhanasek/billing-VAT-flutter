import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/model/response_model/plan_response_model.dart';
import 'package:accounting_flutter/model/response_model/subscription_check_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:flutter/material.dart';

class PlanController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<Plan> _plans = [];
  List<Plan> get plans => _plans;

  String? _supportPhone;
  String? get supportPhone => _supportPhone;

  String? _supportEmail;
  String? get supportEmail => _supportEmail;

  // Subscription check state
  SubscriptionCheck? _subscriptionCheck;
  SubscriptionCheck? get subscriptionCheck => _subscriptionCheck;

  /// Returns true if there is an active subscription.
  /// For per-branch API: uses top-level field.
  /// For check API (branchSubscriptions only): true if ANY branch is active.
  /// Offline plans are always considered active (no server check needed).
  bool get hasActiveSubscription {
    if (OfflineManager.isOffline) return true;
    if (_subscriptionCheck?.hasActiveSubscription != null) {
      return _subscriptionCheck!.hasActiveSubscription!;
    }
    return _subscriptionCheck?.branchSubscriptions?.any(
          (b) => b.hasActiveSubscription == true,
        ) ??
        false;
  }

  /// Returns true if subscription is expiring soon.
  /// Falls back to branchSubscriptions if top-level field is null.
  bool get isExpiringSoon {
    if (_subscriptionCheck?.isExpiringSoon != null) {
      return _subscriptionCheck!.isExpiringSoon!;
    }
    return _subscriptionCheck?.branchSubscriptions?.any(
          (b) =>
              b.hasActiveSubscription == true && b.isExpiringSoon == true,
        ) ??
        false;
  }

  /// Returns days until expiry.
  /// Falls back to minimum across active branches if top-level is null.
  int get daysUntilExpiry {
    if (_subscriptionCheck?.daysUntilExpiry != null) {
      return _subscriptionCheck!.daysUntilExpiry!;
    }
    final activeBranches = _subscriptionCheck?.branchSubscriptions
        ?.where((b) =>
            b.hasActiveSubscription == true && b.daysUntilExpiry != null);
    if (activeBranches != null && activeBranches.isNotEmpty) {
      return activeBranches
          .map((b) => b.daysUntilExpiry!)
          .reduce((a, b) => a < b ? a : b);
    }
    return 0;
  }

  /// Returns the active subscription from top-level or first active branch.
  ActiveSubscription? get activeSubscription {
    if (_subscriptionCheck?.activeSubscription != null) {
      return _subscriptionCheck!.activeSubscription;
    }
    return _subscriptionCheck?.branchSubscriptions
        ?.where((b) => b.hasActiveSubscription == true)
        .map((b) => b.activeSubscription)
        .firstOrNull;
  }

  /// Returns the queued subscription from top-level or first branch with one.
  ActiveSubscription? get queuedSubscription {
    if (_subscriptionCheck?.queuedSubscription != null) {
      return _subscriptionCheck!.queuedSubscription;
    }
    return _subscriptionCheck?.branchSubscriptions
        ?.where((b) => b.queuedSubscription != null)
        .map((b) => b.queuedSubscription)
        .firstOrNull;
  }

  Future<void> fetchPlans({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.plan,
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);

      if (response is Map<String, dynamic> && response.containsKey('plans')) {
        final planResponse = planResponseFromJson(jsonString);
        _plans = planResponse.plans;
        _supportPhone = planResponse.supportPhone;
        _supportEmail = planResponse.supportEmail;
      } else {
        _plans = planFromJson(jsonString);
      }

      log("Plans count ---> ${_plans.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("Plans fetch error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get the discounted price for a plan
  double getDiscountedPrice(Plan plan) {
    if (plan.saleRate == null) return 0;
    if (plan.discountRate == null || plan.discountRate == 0) {
      return plan.saleRate!;
    }
    return plan.saleRate! - (plan.saleRate! * plan.discountRate! / 100);
  }

  /// Get full image URL from relative path
  String getFullImageUrl(String relativePath) {
    final fullUrl = '${ApiEndpoint.baseUrl}$relativePath';
    return Uri.encodeFull(fullUrl);
  }

  /// Create a Razorpay subscription order via backend
  Future<Map<String, dynamic>?> createSubscriptionOrder({
    required BuildContext context,
    required double amount,
    required String receipt,
    required int planId,
    required int branchId,
    required String deviceId,
  }) async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.createSubscriptionOrder,
        body: {
          "amount": amount.toInt(),
          "receipt": receipt,
          "planId": planId,
          "branchId": branchId,
          "deviceId": deviceId,
        },
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        log("Subscription order created ---> $response");
        return response;
      } else {
        log("Failed to create subscription order");
        return null;
      }
    } catch (e) {
      log("Create subscription order error ---> $e");
      return null;
    }
  }

  /// Verify Razorpay subscription payment via backend
  Future<Map<String, dynamic>?> verifySubscriptionPayment({
    required BuildContext context,
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.verifySubscriptionPayment,
        body: {
          "orderId": orderId,
          "paymentId": paymentId,
          "signature": signature,
        },
        requiresAuth: true,
        receiveTimeout: const Duration(seconds: 30),
      );

      if (response != null && response is Map<String, dynamic>) {
        log("Payment verification response ---> $response");
        return response;
      } else if (response != null) {
        log("Payment verification non-map response ---> $response");
        return {"status": "success", "data": response};
      } else {
        log("Failed to verify payment - null response");
        return null;
      }
    } catch (e) {
      log("Verify payment error ---> $e");
      return null;
    }
  }

  /// Check subscription status from backend (generic)
  Future<SubscriptionCheck?> checkSubscription({
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) return null;
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.checkSubscription,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _subscriptionCheck = SubscriptionCheck.fromJson(response);
        log("Subscription check ---> hasActive: ${_subscriptionCheck?.hasActiveSubscription}, expiringSoon: ${_subscriptionCheck?.isExpiringSoon}, daysLeft: ${_subscriptionCheck?.daysUntilExpiry}");
        notifyListeners();
        return _subscriptionCheck;
      } else {
        log("Failed to check subscription status");
        return null;
      }
    } catch (e) {
      log("Check subscription error ---> $e");
      return null;
    }
  }

  /// Check subscription status for a specific branch
  Future<SubscriptionCheck?> checkSubscriptionByBranch({
    required BuildContext context,
    required int branchId,
  }) async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.subscriptionStatusByBranch}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _subscriptionCheck = SubscriptionCheck.fromJson(response);
        log("Subscription check by branch ($branchId) ---> hasActive: ${_subscriptionCheck?.hasActiveSubscription}, expiringSoon: ${_subscriptionCheck?.isExpiringSoon}, daysLeft: ${_subscriptionCheck?.daysUntilExpiry}");
        notifyListeners();
        return _subscriptionCheck;
      } else {
        log("Failed to check subscription status for branch $branchId");
        return null;
      }
    } catch (e) {
      log("Check subscription by branch error ---> $e");
      return null;
    }
  }

  void resetData() {
    _plans = [];
    _subscriptionCheck = null;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}
