import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/model/response_model/plan_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/home_screen/controller/personal_details_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class PlansPricingScreen extends StatefulWidget {
  const PlansPricingScreen({super.key});

  @override
  State<PlansPricingScreen> createState() => _PlansPricingScreenState();
}

class _PlansPricingScreenState extends State<PlansPricingScreen> {
  Razorpay? _razorpay;
  int _selectedPlanIndex = 0;
  bool _isProcessingPayment = false;
  bool _isAdmin = false;
  int? _selectedBranchId;
  final ScrollController _planScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (!Platform.isIOS) {
      _razorpay = Razorpay();
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    }
    _loadUserRole();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Fetch branches and auto-select the first one
      final branchController = Provider.of<BranchController>(context, listen: false);
      await branchController.getBranches(context: context);

      if (!mounted) return;

      if (branchController.branches.isNotEmpty) {
        setState(() {
          _selectedBranchId = branchController.branches.first.id;
        });
        _loadDataForBranch(_selectedBranchId!);
      } else {
        // No branches, still fetch plans
        final planCtrl = Provider.of<PlanController>(context, listen: false);
        planCtrl.fetchPlans(context: context);
      }
    });
  }

  /// Load plans and subscription status for the selected branch
  Future<void> _loadDataForBranch(int branchId) async {
    final planCtrl = Provider.of<PlanController>(context, listen: false);
    final personalCtrl = Provider.of<PersonalDetailsController>(context, listen: false);

    planCtrl.fetchPlans(context: context);
    planCtrl.checkSubscriptionByBranch(context: context, branchId: branchId);

    // Log cached personal details for debugging
    if (personalCtrl.getPersonalDetails.isNotEmpty) {
      final details = personalCtrl.getPersonalDetails.first;
      log("Plans Page - Cached PersonalDetails: id=${details.id}, email=${details.email}, phone=${details.phone}");
    } else {
      log("Plans Page - PersonalDetails is EMPTY (not yet fetched)");
    }
  }

  void _onBranchSelected(int branchId) {
    setState(() {
      _selectedBranchId = branchId;
      _selectedPlanIndex = 0;
    });
    _loadDataForBranch(branchId);
  }

  @override
  void dispose() {
    _razorpay?.clear();
    _planScrollController.dispose();
    super.dispose();
  }

  void _scrollToSelectedPlan(int index) {
    const double cardWidth = 120;
    const double cardGap = 10;
    const double horizontalPadding = 20;
    final double targetOffset = (index * (cardWidth + cardGap));
    final double maxScroll = _planScrollController.position.maxScrollExtent;
    final double scrollTo = targetOffset.clamp(0.0, maxScroll);

    _planScrollController.animateTo(
      scrollTo,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    log('Payment Success: paymentId=${response.paymentId}, orderId=${response.orderId}, signature=${response.signature}');

    if (!mounted) return;

    final planController = Provider.of<PlanController>(context, listen: false);
    final verifyResponse = await planController.verifySubscriptionPayment(
      context: context,
      orderId: response.orderId ?? '',
      paymentId: response.paymentId ?? '',
      signature: response.signature ?? '',
    );

    if (!mounted) return;
    setState(() => _isProcessingPayment = false);

    // Always re-check subscription status after payment success
    if (_selectedBranchId != null) {
      final subCheck = await planController.checkSubscriptionByBranch(
        context: context,
        branchId: _selectedBranchId!,
      );

      // Update offline mode based on the new subscription's planType
      final planType = subCheck?.activeSubscription?.planType ??
          subCheck?.branchSubscriptions
              ?.where((b) => b.branchId == _selectedBranchId)
              .firstOrNull
              ?.activeSubscription
              ?.planType;
      if (planType != null) {
        final isOfflinePlan = planType.toLowerCase() == 'offline';
        await OfflineManager.setOffline(isOfflinePlan);
      }
    }

    if (!mounted) return;

    if (verifyResponse != null) {
      NotifySnackBar.show(
        'Payment Verified Successfully!',
        SnackBarType.Success,
      );
    } else {
      // Verify call failed but payment was debited - check if subscription got activated
      if (planController.hasActiveSubscription) {
        NotifySnackBar.show(
          'Payment Verified Successfully!',
          SnackBarType.Success,
        );
      } else {
        NotifySnackBar.show(
          'Payment received but verification is pending. Please restart the app or contact support.',
          SnackBarType.Fail,
        );
      }
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    log('Payment Error: ${response.code} - ${response.message}');
    if (mounted) setState(() => _isProcessingPayment = false);

    final userMessage = switch (response.code) {
      0 => 'Network error. Please check your internet connection and try again.',
      2 => 'Payment was cancelled.',
      _ => 'Payment failed. Please try again or use a different payment method.',
    };

    NotifySnackBar.show(userMessage, SnackBarType.Fail);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    log('External Wallet: ${response.walletName}');
    if (mounted) setState(() => _isProcessingPayment = false);
    NotifySnackBar.show(
      'External Wallet: ${response.walletName}',
      SnackBarType.Success,
    );
  }

  Future<void> _loadUserRole() async {
    final role = await SecureStorage.getUserRole();
    if (mounted) {
      setState(() {
        _isAdmin = role?.toLowerCase() == 'admin' ||
            role?.toLowerCase() == 'administrator';
      });
    }
  }

  Future<void> _startPayment(Plan plan) async {
    // Only admin can subscribe
    if (!_isAdmin) {
      _showAdminOnlyDialog();
      return;
    }
    if (_isProcessingPayment) return;
    setState(() => _isProcessingPayment = true);

    final planController = Provider.of<PlanController>(context, listen: false);
    final personalDetailsController = Provider.of<PersonalDetailsController>(context, listen: false);
    final discountedPrice = planController.getDiscountedPrice(plan);

    // Always fetch fresh personal details to avoid stale data from previous session
    await personalDetailsController.fetchPersonalDetails(context: context);

    // Get persistent device ID
    final deviceId = await SecureStorage.getDeviceId();

    // Generate receipt string
    final receipt = 'rcpt_${plan.planId ?? plan.id}_${DateTime.now().millisecondsSinceEpoch}';

    // Create subscription order via backend
    final orderResponse = await planController.createSubscriptionOrder(
      context: context,
      amount: discountedPrice,
      receipt: receipt,
      planId: plan.id ?? 0,
      branchId: _selectedBranchId ?? 0,
      deviceId: deviceId,
    );

    if (orderResponse == null) {
      setState(() => _isProcessingPayment = false);
      NotifySnackBar.show('Failed to create order. Please try again.', SnackBarType.Fail);
      return;
    }

    final orderId = orderResponse['id'];
    final orderAmount = orderResponse['amount'];
    final orderCurrency = orderResponse['currency'] ?? 'INR';

    log('Order Response: id=$orderId, amount=$orderAmount, currency=$orderCurrency');

    if (orderId == null) {
      setState(() => _isProcessingPayment = false);
      NotifySnackBar.show('Invalid order response. Please try again.', SnackBarType.Fail);
      return;
    }

    // Get user details for prefill
    final userEmail = personalDetailsController.getPersonalDetails.isNotEmpty
        ? personalDetailsController.getPersonalDetails.first.email ?? ''
        : '';
    final userPhone = personalDetailsController.getPersonalDetails.isNotEmpty
        ? personalDetailsController.getPersonalDetails.first.phone ?? ''
        : '';

    var options = {
      'key': 'rzp_live_SGIx7OWQgWLrn0',
      'amount': orderAmount,
      'currency': orderCurrency,
      'name': 'Interface 360',
      'description': '${plan.planName ?? 'Plan'} - ${plan.planId ?? ''}',
      'order_id': orderId,
      'prefill': {'contact': userPhone, 'email': userEmail},
      'theme': {'color': '#2563EB'},
    };

    log('Razorpay options: $options');

    try {
      _razorpay!.open(options);
    } catch (e) {
      log('Razorpay Error: $e');
      setState(() => _isProcessingPayment = false);
      NotifySnackBar.show('Could not open payment gateway', SnackBarType.Fail);
    }
  }

  void _showAdminOnlyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        icon: const Icon(
          Icons.lock_outline_rounded,
          color: Color(0xFFE65100),
          size: 40,
        ),
        title: const Text(
          'Admin Access Required',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        content: const Text(
          'Only the Admin can subscribe or renew plans. Please contact your administrator to manage the subscription.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Colors.black54,
            height: 1.5,
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text(
                'OK, Got it',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.shortestSide > 600;
    final isLandscape = size.width > size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        title: 'Plans & Pricing',
        centerTitle: true,
        actions: [
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              if (branchController.branches.length <= 1) {
                return const SizedBox.shrink();
              }
                return Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: _selectedBranchId,
                      isDense: true,
                      hint: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.store_rounded,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Branch",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.grey.shade600,
                        size: 18,
                      ),
                      selectedItemBuilder: (context) {
                        return branchController.branches.map((branch) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.store_rounded,
                                size: 16,
                                color: AppColors.primaryBlueColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                branch.branchName ?? 'Branch',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryBlueColor,
                                ),
                              ),
                            ],
                          );
                        }).toList();
                      },
                      items: branchController.branches.map((branch) {
                        return DropdownMenuItem<int>(
                          value: branch.id,
                          child: Text(
                            branch.branchName ?? 'Branch',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                        );
                      }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        _onBranchSelected(value);
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _buildPlansContent(isTablet: isTablet, isLandscape: isLandscape),
    );
  }

  /// Plans content
  Widget _buildPlansContent({bool isTablet = false, bool isLandscape = false}) {
    final horizontalPadding = isTablet ? 40.0 : 20.0;
    return Consumer<PlanController>(
      builder: (context, planController, child) {
        if (planController.isLoading) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryBlueColor,
              strokeWidth: 2.5,
            ),
          );
        }

        if (planController.errorMessage != null &&
            planController.plans.isEmpty) {
          return _buildErrorState(planController);
        }

        if (planController.plans.isEmpty) {
          return _buildEmptyState();
        }

        final selectedPlan = planController.plans[_selectedPlanIndex];

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator( 
                color: AppColors.primaryBlueColor,
                onRefresh: () async {
                  if (_selectedBranchId != null) {
                    await _loadDataForBranch(_selectedBranchId!);
                  } else {
                    await planController.fetchPlans(context: context);
                  }
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Active Plan Info
              if (planController.hasActiveSubscription &&
                  planController.activeSubscription != null)
                Container(
                  margin: EdgeInsets.fromLTRB(horizontalPadding, 16, horizontalPadding, 0),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF2E7D32).withOpacity(0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2E7D32).withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF2E7D32),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Current Active Plan',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF2E7D32),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  planController.activeSubscription!.planName ?? 'N/A',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A1D26),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (planController.activeSubscription!.amount != null)
                            Text(
                              '₹${planController.activeSubscription!.amount!.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1D26),
                              ),
                            )
                          else if (planController.activeSubscription!.status == 'trial')
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Free Trial',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFE65100),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (planController.activeSubscription!.endDate != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _buildPlanInfoChip(
                              Icons.calendar_today_rounded,
                              'Expires: ${_formatDate(planController.activeSubscription!.endDate!)}',
                            ),
                            const SizedBox(width: 8),
                            if (planController.isExpiringSoon)
                              _buildPlanInfoChip(
                                Icons.warning_amber_rounded,
                                '${planController.activeSubscription!.remainingDays ?? planController.daysUntilExpiry} days left',
                                isWarning: true,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

              // Heading
              Padding(
                padding: EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Choose the plan that\'s\nright for you',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blackColor,
                                height: 1.35,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Tablet landscape: plan cards and details side by side
              if (isTablet && isLandscape) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left: Plan selector cards as a vertical list
                      SizedBox(
                        width: 280,
                        child: Column(
                          children: List.generate(
                            planController.plans.length,
                            (index) => Padding(
                              padding: EdgeInsets.only(bottom: index < planController.plans.length - 1 ? 12 : 0),
                              child: _buildLandscapePlanCard(
                                planController.plans[index],
                                index,
                                planController,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 28),
                      // Right: Selected plan details
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 12,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: _buildPlanDetails(selectedPlan, planController, horizontalPadding: 0, isTablet: true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ] else ...[
                // Phone & tablet portrait: horizontal scroll + stacked details
                SizedBox(
                  height: isTablet ? 200 : 180,
                  child: ListView.separated(
                    controller: _planScrollController,
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    itemCount: planController.plans.length,
                    separatorBuilder: (_, __) =>
                        SizedBox(width: isTablet ? 14 : 10),
                    itemBuilder: (context, index) {
                      return _buildPlanTab(
                        planController.plans[index],
                        index,
                        planController,
                      );
                    },
                  ),
                ),

                // Dot indicators
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      planController.plans.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _selectedPlanIndex == index ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: _selectedPlanIndex == index
                              ? AppColors.primaryBlueColor
                              : Colors.grey.shade300,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                _buildPlanDetails(selectedPlan, planController, horizontalPadding: horizontalPadding, isTablet: isTablet),
              ],
                    ],
                  ),
                ),
              ),
              ),

              // Bottom Subscribe button
              if (Platform.isIOS)
                _buildIOSSubscribeSection()
              else
                _buildSubscribeButton(selectedPlan, isTablet: isTablet, horizontalPadding: horizontalPadding),
            ],
          );
        },
      );
  }

  Widget _buildPlanDetails(Plan selectedPlan, PlanController planController, {double horizontalPadding = 20, bool isTablet = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        children: [
          _buildDetailRow(
            'Plan Price',
            '₹${(selectedPlan.saleRate ?? 0).toStringAsFixed(0)}',
          ),
          if (selectedPlan.planType != null &&
              selectedPlan.planType!.isNotEmpty)
            _buildDetailRow('Plan Type', selectedPlan.planType!),
          if ((selectedPlan.discountRate ?? 0) > 0)
            _buildDetailRow(
              'Discount',
              '${selectedPlan.discountRate!.toStringAsFixed(0)}%',
            ),
          _buildDetailRow(
            'Final Price',
            '₹${planController.getDiscountedPrice(selectedPlan).toStringAsFixed(0)}',
          ),
          if (selectedPlan.planId != null)
            _buildDetailRow('Plan ID', selectedPlan.planId!),
          if (selectedPlan.description != null &&
              selectedPlan.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Description',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTextColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                selectedPlan.description!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: AppColors.darkGrey,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: Colors.grey.shade200),
          ],
          if (selectedPlan.images != null &&
              selectedPlan.images!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Plan Images',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primaryTextColor,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: selectedPlan.images!.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, imgIndex) {
                  final imageUrl = planController.getFullImageUrl(
                      selectedPlan.images![imgIndex]);
                  return GestureDetector(
                    onTap: () => _showFullImage(context, imageUrl),
                    child: Container(
                      width: 130,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE8ECF0)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Colors.grey.shade300,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildIOSSubscribeSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Subscription Management',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'To subscribe or manage your plan, please\ncontact our support team.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '360byinterface@gmail.com',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+91 75939 35000',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubscribeButton(Plan selectedPlan, {bool isTablet = false, double horizontalPadding = 20}) {
    return Container(
      padding: EdgeInsets.fromLTRB(isTablet ? horizontalPadding : 20, 12, isTablet ? horizontalPadding : 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isProcessingPayment
                ? null
                : () => _startPayment(selectedPlan),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.primaryBlueColor.withOpacity(0.6),
              disabledForegroundColor: Colors.white70,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isProcessingPayment
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!_isAdmin)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(Icons.lock_outline, size: 18),
                        ),
                      const Text(
                        'Subscribe',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanTab(Plan plan, int index, PlanController controller) {
    final bool isSelected = _selectedPlanIndex == index;
    final double discountedPrice = controller.getDiscountedPrice(plan);
    final bool hasDiscount = (plan.discountRate ?? 0) > 0;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedPlanIndex = index);
        _scrollToSelectedPlan(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 120,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : const Color(0xFFE5E7EB),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Most Popular badge (show for the one with highest discount)
            if (hasDiscount && _isHighestDiscount(plan, controller))
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withOpacity(0.25)
                      : const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Best Value',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : AppColors.primaryBlueColor,
                  ),
                ),
              )
            else
              const SizedBox(height: 18),

            // Plan name
            Text(
              _capitalize(plan.planName ?? 'Plan'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.blackColor,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 6),

            // Sale rate with strikethrough if discount
            if (hasDiscount)
              Text(
                '₹${(plan.saleRate ?? 0).toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? Colors.white.withOpacity(0.6)
                      : const Color(0xFFADB3C5),
                  decoration: TextDecoration.lineThrough,
                  decorationColor: isSelected
                      ? Colors.white.withOpacity(0.6)
                      : const Color(0xFFADB3C5),
                ),
              ),

            // Discounted price
            Text(
              '₹${discountedPrice.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : AppColors.blackColor,
              ),
            ),

            if (hasDiscount) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withOpacity(0.2)
                      : const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${(plan.discountRate ?? 0).toStringAsFixed(0)}% OFF',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isSelected
                        ? Colors.white
                        : const Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  /// Landscape tablet plan card — wider horizontal layout
  Widget _buildLandscapePlanCard(Plan plan, int index, PlanController controller) {
    final bool isSelected = _selectedPlanIndex == index;
    final double discountedPrice = controller.getDiscountedPrice(plan);
    final bool hasDiscount = (plan.discountRate ?? 0) > 0;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedPlanIndex = index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF6366F1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.transparent : const Color(0xFFE5E7EB),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasDiscount && _isHighestDiscount(plan, controller))
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white.withOpacity(0.25) : const Color(0xFFF0F4FF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Best Value',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                  Text(
                    _capitalize(plan.planName ?? 'Plan'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppColors.blackColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (hasDiscount)
                  Text(
                    '₹${(plan.saleRate ?? 0).toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? Colors.white.withOpacity(0.6) : const Color(0xFFADB3C5),
                      decoration: TextDecoration.lineThrough,
                      decorationColor: isSelected ? Colors.white.withOpacity(0.6) : const Color(0xFFADB3C5),
                    ),
                  ),
                Text(
                  '₹${discountedPrice.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : AppColors.blackColor,
                  ),
                ),
                if (hasDiscount)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white.withOpacity(0.2) : const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${(plan.discountRate ?? 0).toStringAsFixed(0)}% OFF',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : const Color(0xFF2E7D32),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _isHighestDiscount(Plan plan, PlanController controller) {
    double maxDiscount = 0;
    for (var p in controller.plans) {
      if ((p.discountRate ?? 0) > maxDiscount) {
        maxDiscount = p.discountRate ?? 0;
      }
    }
    return (plan.discountRate ?? 0) == maxDiscount && maxDiscount > 0;
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primaryTextColor,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1D26),
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: Colors.grey.shade200),
      ],
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Plan Image',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1D26),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22),
                    onPressed: () => Navigator.pop(ctx),
                    color: Colors.grey.shade500,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.grey.shade300,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F6FA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.broken_image_outlined,
                                size: 40, color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            Text(
                              'Unable to load image',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(PlanController planController) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            const Text(
              'Unable to load plans',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1D26),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please check your connection\nand try again',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () =>
                    planController.fetchPlans(context: context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            const Text(
              'No plans available',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1D26),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Plans will appear here once\nthey are published',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildPlanInfoChip(IconData icon, String label, {bool isWarning = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isWarning
            ? Colors.orange.withOpacity(0.1)
            : const Color(0xFFF5F6FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: isWarning ? Colors.orange : Colors.grey.shade600,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isWarning ? Colors.orange.shade700 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
