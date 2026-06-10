import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/ui/payment_voucher_screen.dart';
import 'package:accounting_flutter/views/accounts_screens/receipt_voucher_screen/ui/receipt_voucher_screen.dart';
import 'package:accounting_flutter/views/home_screen/controller/home_screen_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/invoice_list_screen.dart';
import 'package:accounting_flutter/views/home_screen/widgets/quick_add_item_dialog.dart';
import 'package:accounting_flutter/views/home_screen/ui/held_cart_list_screen.dart';
import 'package:accounting_flutter/views/generate_bill_screen/table_bill_generate_screen.dart';
import 'package:accounting_flutter/views/running_kot_screens/running_kot_screen.dart' as running_kot;
import 'package:accounting_flutter/views/takeaway_screens/takeaway_orders_screen.dart';
import 'package:accounting_flutter/views/delivery_screens/delivery_orders_screen.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/ui/add_purchase_pos_screen.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/personal_details_screen.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/ui/company_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/pending_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/rental_invoice_list_screen.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _userModuleName;
  bool _isTakeawayActive = false;
  bool _isDeliveryActive = false;
  String _storedUserName = '';
  String _storedBranchName = '';

  @override
  void initState() {
    super.initState();
    _loadUserModule();
    _loadStoredUserInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Reset stale data from previous session
      context.read<HomeScreenController>().resetData();
      // Always load permissions (handles offline via cache)
      context.read<ItemsController>().fetchAllPermissions(
        context: context,
        showLoader: false,
      );
      if (!OfflineManager.isOffline) {
        _loadBranches();
        context.read<HomeScreenController>().fetchStoreCompletion(context: context);
        _checkTakeawayOrderType();
      } else {
        _loadBranches();
      }
    });
  }

  Future<void> _onRefresh() async {
    // Always reload permissions (handles offline via cache)
    await context.read<ItemsController>().fetchAllPermissions(
      context: context,
      showLoader: false,
    );
    if (OfflineManager.isOffline) {
      _fetchDailySummary();
      return;
    }
    await _loadBranches();
    _fetchDailySummary();
    context.read<HomeScreenController>().fetchStoreCompletion(context: context);
    _checkTakeawayOrderType();
  }

  Future<void> _loadBranches() async {
    final branchController = Provider.of<BranchController>(context, listen: false);
    final homeController = Provider.of<HomeScreenController>(context, listen: false);
    // Always re-fetch branches to ensure fresh data after login
    await branchController.getBranches(context: context);
    if (branchController.branches.isNotEmpty && homeController.selectedBranchId == null) {
      homeController.setSelectedBranchId(branchController.branches.first.id);
      _fetchDailySummary();
    }
  }

  void _fetchDailySummary() {
    final homeController = Provider.of<HomeScreenController>(context, listen: false);
    if (homeController.selectedBranchId != null) {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      homeController.fetchDailySummary(
        context: context,
        branchId: homeController.selectedBranchId!,
        date: today,
      );
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    setState(() {
      _userModuleName = moduleName;
    });
  }

  Future<void> _loadStoredUserInfo() async {
    final name = await SecureStorage.getUserName();
    final branch = await SecureStorage.getBranchName();
    if (mounted) {
      setState(() {
        _storedUserName = name ?? '';
        _storedBranchName = branch ?? '';
      });
    }
  }

  Future<void> _checkTakeawayOrderType() async {
    final kotController = Provider.of<KotController>(context, listen: false);
    final generalSettingsController = Provider.of<GeneralSettingsController>(context, listen: false);
    await kotController.fetchOrderTypes();
    if (generalSettingsController.getGeneralSettings.isEmpty) {
      await generalSettingsController.fetchGeneralSettings(context: context);
    }
    if (mounted) {
      final hasTakeaway = kotController.orderTypes.any(
        (ot) => (ot.name ?? '').toLowerCase().contains('takeaway') && ot.isActive == true,
      );
      final hasDelivery = kotController.orderTypes.any(
        (ot) => (ot.name ?? '').toLowerCase().contains('delivery') && ot.isActive == true,
      );
      // Check enableTakeawayUpdate from GeneralSettings
      final enableTakeaway = generalSettingsController.getGeneralSettings.any(
        (s) => s.enableTakeawayUpdate == true,
      );
      setState(() {
        _isTakeawayActive = hasTakeaway && enableTakeaway;
        _isDeliveryActive = hasDelivery;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final isTablet = size.shortestSide > 600;
    final contentPadding = isTablet ? 16.0 : width * 0.05;
    final maxContentWidth = isTablet ? width : double.infinity;

    if (isTablet) {
      return _buildTabletLayout(width, height, contentPadding, maxContentWidth);
    }
    return _buildPhoneLayout(width, height);
  }

  // ====================== TABLET LAYOUT ======================
  Widget _buildTabletLayout(double width, double height, double contentPadding, double maxContentWidth) {
    return Container(
      color: const Color(0xFFF8F9FC),
      child: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primaryBlueColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxContentWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Top Bar ──
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 4),
                        child: Row(
                          children: [
                            Builder(
                              builder: (context) => GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => Scaffold.of(context).openDrawer(),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primaryBlueColor,
                                  ),
                                  child: const Icon(Icons.menu, color: Colors.white, size: 22),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Consumer2<ItemsController, BranchController>(
                              builder: (context, ctrl, branchCtrl, _) {
                                final branchName = branchCtrl.branches.isNotEmpty
                                    ? branchCtrl.branches.first.branchName ?? _storedBranchName
                                    : _storedBranchName;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      text: 'Interface 360°',
                                      style: appTextStyle(20, FontWeight.w700, AppColors.primaryTextColor),
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          width: 8, height: 8,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.green,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        AppText(
                                          text: 'Store Active • $branchName',
                                          style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                            const Spacer(),
                            Consumer<ItemsController>(
                              builder: (context, ctrl, _) {
                                final userName = ctrl.getAllPermissions.isNotEmpty
                                    ? ctrl.getAllPermissions[0].userName ?? _storedUserName
                                    : _storedUserName;
                                return Row(
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        AppText(
                                          text: userName.capitalizeFirst(),
                                          style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                                        ),
                                        AppText(
                                          text: 'Administrator',
                                          style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 10),
                                    GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const PersonalDetailsScreen()),
                                      ).then((_) => _onRefresh()),
                                      child: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.grey.shade100,
                                        ),
                                        child: Image.asset(AppAssets.profile, width: 22, height: 22),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: 16),

                    // ── Welcome Card ──
                    Consumer<ItemsController>(
                      builder: (context, ctrl, _) {
                        return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFFE8F0FE),
                                  const Color(0xFFD6E4FD),
                                  const Color(0xFFE8F0FE).withOpacity(0.5),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: 'WELCOME BACK',
                                  style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                                ),
                                const SizedBox(height: 6),
                                AppText(
                                  text: '${_getGreeting()}! 👋',
                                  style: appTextStyle(26, FontWeight.w800, AppColors.primaryTextColor),
                                ),
                                const SizedBox(height: 6),
                                AppText(
                                  text: 'Your store overview for today is looking great.',
                                  style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
                                ),
                              ],
                            ),
                          );
                      },
                    ),

                    const SizedBox(height: 20),

                    // ── Quick Access Cards ──
                    Row(
                      children: [
                        _tabletQuickAccessCard(
                          icon: Icons.edit_outlined,
                          label: 'Purchase Entry',
                          color: AppColors.primaryBlueColor,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const AddPurchasePosScreen())),
                        ),
                        const SizedBox(width: 12),
                        _tabletQuickAccessCard(
                          icon: Icons.add_circle_outline,
                          label: 'Quick Add',
                          color: AppColors.primaryBlueColor,
                          onTap: () => showDialog(context: context, builder: (_) => const QuickAddItemDialog()),
                        ),
                        const SizedBox(width: 12),
                        _tabletQuickAccessCard(
                          icon: Icons.payment_outlined,
                          label: 'Payment Voucher',
                          color: Colors.deepPurple,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const PaymentVoucherScreen())),
                        ),
                        const SizedBox(width: 12),
                        _tabletQuickAccessCard(
                          icon: Icons.receipt_outlined,
                          label: 'Receipt Voucher',
                          color: Colors.deepPurple,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ReceiptVoucherScreen())),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── Store Completion (if needed) ──
                    Consumer<HomeScreenController>(
                      builder: (context, homeCtrl, _) {
                        final completion = homeCtrl.storeCompletion;
                        if (completion == null) return const SizedBox.shrink();
                        final percent = completion.percentage ?? 0;
                        if (percent >= 100) return const SizedBox.shrink();
                        final completedCount = completion.completedFields ?? 0;
                        final totalCount = completion.totalFields ?? (completion.fields ?? []).length;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: GestureDetector(
                            onTap: () async {
                              await Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => const CompanySettingScreen()));
                              if (mounted) _onRefresh();
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primaryBlueColor.withOpacity(0.08),
                                    Colors.orange.withOpacity(0.06),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.15)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryBlueColor.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(Icons.storefront_outlined, color: AppColors.primaryBlueColor, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            AppText(text: 'Complete Your Store Setup',
                                                style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor)),
                                            const SizedBox(height: 2),
                                            AppText(text: '$completedCount of $totalCount fields completed',
                                                style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey)),
                                          ],
                                        ),
                                      ),
                                      AppText(text: '$percent%',
                                          style: appTextStyle(20, FontWeight.w700, AppColors.primaryBlueColor)),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: percent / 100,
                                      minHeight: 8,
                                      backgroundColor: Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        percent >= 70 ? AppColors.green : percent >= 40 ? Colors.orange : AppColors.redColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // ── Store Intelligence Header ──
                    Row(
                      children: [
                        AppText(
                          text: 'Store Intelligence',
                          style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
                        ),
                        const Spacer(),
                        Consumer2<BranchController, HomeScreenController>(
                          builder: (context, branchController, homeCtrl, child) {
                            if (branchController.branches.length <= 1) {
                              final branchName = branchController.branches.isNotEmpty
                                  ? branchController.branches.first.branchName ?? ''
                                  : '';
                              if (branchName.isEmpty) return const SizedBox.shrink();
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.location_on_outlined, size: 14, color: AppColors.mediumGrey),
                                    const SizedBox(width: 4),
                                    Text(branchName,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryTextColor)),
                                    const SizedBox(width: 4),
                                    Icon(Icons.chevron_right, size: 16, color: AppColors.mediumGrey),
                                  ],
                                ),
                              );
                            }
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: homeCtrl.selectedBranchId,
                                  isDense: true,
                                  dropdownColor: AppColors.whiteColor,
                                  icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primaryBlueColor, size: 18),
                                  selectedItemBuilder: (context) {
                                    return branchController.branches.map((branch) {
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.location_on_outlined, size: 14, color: AppColors.primaryBlueColor),
                                          const SizedBox(width: 4),
                                          Text(branch.branchName ?? 'Branch',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primaryBlueColor)),
                                        ],
                                      );
                                    }).toList();
                                  },
                                  items: branchController.branches.map((branch) {
                                    return DropdownMenuItem<int>(
                                      value: branch.id,
                                      child: Text(branch.branchName ?? 'Branch',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    homeCtrl.setSelectedBranchId(value);
                                    _fetchDailySummary();
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Daily Income & Expense + Nav Cards ──
                    _buildIncomeExpenseCards(),
                    const SizedBox(height: 20),
                    _buildTabletNavCards(height),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Extracted Income/Expense cards widget ──
  Widget _buildIncomeExpenseCards() {
    return Consumer<HomeScreenController>(
      builder: (context, homeController, _) {
        final summary = homeController.getdailySummary.isNotEmpty
            ? homeController.getdailySummary.first
            : null;
        final incomeAmount = summary?.income?.amount ?? 0;
        final incomePercent = summary?.income?.percentage ?? 0;
        final incomeUptrend = summary?.income?.uptrend ?? true;
        final expenseAmount = summary?.expense?.amount ?? 0;
        final expensePercent = summary?.expense?.percentage ?? 0;
        final expenseUptrend = summary?.expense?.uptrend ?? true;

        return Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.trending_up, color: AppColors.green, size: 20),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (incomeUptrend ? AppColors.green : AppColors.redColor).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${incomeUptrend ? '+' : '-'}${incomePercent.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: incomeUptrend ? AppColors.green : AppColors.redColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppText(text: 'Daily Income',
                        style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey)),
                    const SizedBox(height: 2),
                    AppText(
                      text: '\u20B9${NumberFormat('#,##,###').format(incomeAmount)}',
                      style: appTextStyle(22, FontWeight.w800, AppColors.primaryTextColor),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.redColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.trending_down, color: AppColors.redColor, size: 20),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (expenseUptrend ? AppColors.redColor : AppColors.green).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${expenseUptrend ? '-' : '+'}${expensePercent.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: expenseUptrend ? AppColors.redColor : AppColors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppText(text: 'Daily Expense',
                        style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey)),
                    const SizedBox(height: 2),
                    AppText(
                      text: '\u20B9${NumberFormat('#,##,###').format(expenseAmount)}',
                      style: appTextStyle(22, FontWeight.w800, AppColors.primaryTextColor),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tabletQuickAccessCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 10),
              AppText(
                text: label,
                style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ====================== PHONE LAYOUT ======================
  Widget _buildPhoneLayout(double width, double height) {
    final contentPadding = width * 0.05;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.whiteColor,
            Colors.grey.shade100,
            AppColors.whiteColor,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppColors.primaryBlueColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          children: [
            // ── Sync Status Banner (online module only, not for KOT) ──
            if (!OfflineManager.isOffline && _userModuleName != 'kitchen_order_ticket')
              Consumer<ConnectivityService>(
                builder: (context, connectivity, _) {
                  if (!connectivity.isConnected || connectivity.isSyncing || connectivity.pendingSyncCount > 0) {
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PendingSalesScreen(),
                        ),
                      ),
                      child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: !connectivity.isConnected
                          ? Colors.orange.shade700
                          : connectivity.isSyncing
                              ? Colors.blue.shade600
                              : Colors.amber.shade700,
                      child: SafeArea(
                        bottom: false,
                        child: Row(
                          children: [
                            Icon(
                              !connectivity.isConnected
                                  ? Icons.cloud_off
                                  : connectivity.isSyncing
                                      ? Icons.sync
                                      : Icons.cloud_upload_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                !connectivity.isConnected
                                    ? 'Offline mode — sales will sync when online'
                                    : connectivity.isSyncing
                                        ? 'Syncing pending data...'
                                        : '${connectivity.pendingSyncCount} pending sync',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (connectivity.isConnected && connectivity.pendingSyncCount > 0 && !connectivity.isSyncing)
                              GestureDetector(
                                onTap: () => connectivity.triggerSync(),
                                child: const Text(
                                  'SYNC NOW',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right, color: Colors.white70, size: 18),
                          ],
                        ),
                      ),
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            // ── Blue gradient header + overlapping quick access card ──
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Blue header background
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.only(bottom: height * 0.10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.primaryBlueColor,
                        AppColors.primaryBlueColor.withOpacity(0.85),
                        AppColors.primaryBlueColor.withOpacity(0.6),
                        Colors.white.withOpacity(0.3),
                      ],
                      stops: const [0.0, 0.4, 0.75, 1.0],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: contentPadding),
                      child: Column(
                        children: [
                          SizedBox(height: height * 0.015),
                          // Top bar: menu, title, notification
                          Row(
                            children: [
                              Builder(
                                builder: (context) => GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => Scaffold.of(context).openDrawer(),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    child: Icon(
                                      Icons.menu,
                                      color: AppColors.whiteColor,
                                      size: width * 0.055,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              AppText(
                                text: 'Interface 360°',
                                style: appTextStyle(
                                  22,
                                  FontWeight.w700,
                                  AppColors.whiteColor,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PersonalDetailsScreen(),
                                  ),
                                ).then( (_) => _onRefresh()),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white.withOpacity(0.2),
                                  ),
                                  child: Image.asset(
                                    AppAssets.profile,
                                    color: AppColors.whiteColor,
                                    width: width * 0.055,
                                    height: width * 0.055,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.025),

                          // Greeting + User name + Branch name
                          Consumer2<ItemsController, BranchController>(
                            builder: (context, controller, branchController, _) {
                              final userName =
                                  controller.getAllPermissions.isNotEmpty
                                      ? controller
                                              .getAllPermissions[0]
                                              .userName ??
                                          _storedUserName
                                      : _storedUserName;
                              final branchName = branchController.branches.isNotEmpty
                                  ? branchController.branches.first.branchName ?? _storedBranchName
                                  : _storedBranchName;
                              return Column(
                                children: [
                                  AppText(
                                    text: 'Hi, ${_getGreeting()}',
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w400,
                                      Colors.white.withOpacity(0.85),
                                    ),
                                  ),
                                  SizedBox(height: height * 0.005),
                                  AppText(
                                    text:
                                        '${userName.capitalizeFirst()} 👋',
                                    style: appTextStyle(
                                      22,
                                      FontWeight.w700,
                                      AppColors.whiteColor,
                                    ),
                                  ),
                                  if (branchName.isNotEmpty) ...[
                                    SizedBox(height: height * 0.005),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.store_rounded,
                                          size: 14,
                                          color: Colors.white.withOpacity(0.7),
                                        ),
                                        SizedBox(width: 4),
                                        AppText(
                                          text: branchName,
                                          style: appTextStyle(
                                            13,
                                            FontWeight.w500,
                                            Colors.white.withOpacity(0.8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                          SizedBox(height: height * 0.025),
                        ],
                      ),
                    ),
                    ),
                  ),
                ),

                // Quick access card (overlapping bottom of header)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -height * 0.04,
                  child: Center(
                    child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: contentPadding),
                    child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      vertical: height * 0.02,
                      horizontal: width * 0.04,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _quickAccessItem(
                          icon: Icons.edit_outlined,
                          label: 'Purchase\nEntry',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AddPurchasePosScreen(),
                              ),
                            );
                          },
                        ),
                        _quickAccessItem(
                          icon: Icons.add_circle_outline,
                          label: 'Quick\nAdd',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => const QuickAddItemDialog(),
                            );
                          },
                        ),
                        _quickAccessItem(
                          icon: Icons.payment_outlined,
                          label: 'Payment\nVoucher',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PaymentVoucherScreen(),
                              ),
                            );
                          },
                        ),
                        _quickAccessItem(
                          icon: Icons.receipt_outlined,
                          label: 'Receipt\nVoucher',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const ReceiptVoucherScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                    ),
                  ),
                ),
              ],
            ),

            // Spacing to account for the overlapping card
            SizedBox(height: height * 0.055),

            // ── Store Completion Card ──
            Center(
            child: Column(
            children: [
            Consumer<HomeScreenController>(
              builder: (context, homeCtrl, _) {
                final completion = homeCtrl.storeCompletion;
                if (completion == null) return const SizedBox.shrink();
                final percent = completion.percentage ?? 0;
                if (percent >= 100) return const SizedBox.shrink();
                final fields = completion.fields ?? [];
                final completedCount = completion.completedFields ?? 0;
                final totalCount = completion.totalFields ?? fields.length;

                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: contentPadding),
                  child: GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CompanySettingScreen(),
                        ),
                      );
                      // Refresh home data after returning from Company Settings
                      if (mounted) _onRefresh();
                    },
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(width * 0.04),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryBlueColor.withOpacity(0.08),
                            Colors.orange.withOpacity(0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primaryBlueColor.withOpacity(0.15),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.storefront_outlined,
                                  color: AppColors.primaryBlueColor,
                                  size: 20,
                                ),
                              ),
                              SizedBox(width: width * 0.03),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(
                                      text: 'Complete Your Store Setup',
                                      style: appTextStyle(
                                        14,
                                        FontWeight.w700,
                                        AppColors.primaryTextColor,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    AppText(
                                      text: '$completedCount of $totalCount fields completed',
                                      style: appTextStyle(
                                        12,
                                        FontWeight.w400,
                                        AppColors.mediumGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              AppText(
                                text: '$percent%',
                                style: appTextStyle(
                                  20,
                                  FontWeight.w700,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.015),
                          // Progress bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: percent / 100,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                percent >= 70
                                    ? AppColors.green
                                    : percent >= 40
                                        ? Colors.orange
                                        : AppColors.redColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: height * 0.005),

            // ── Reports section ──
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: contentPadding,
                vertical: height * 0.012,
              ),
              child: Column(
                children: [
                  // Title row
                  Row(
                    children: [
                      AppText(
                        text: 'Reports',
                        style: appTextStyle(
                          16,
                          FontWeight.w700,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      const Spacer(),
                      // Branch Selector Dropdown (only show if more than 1 branch)
                      Consumer2<BranchController, HomeScreenController>(
                        builder: (context, branchController, homeCtrl, child) {
                          if (branchController.branches.length <= 1) {
                            return const SizedBox.shrink();
                          }
                          return Container(
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: homeCtrl.selectedBranchId,
                                isDense: true,
                                dropdownColor: AppColors.whiteColor,
                                hint: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.store_rounded,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                    SizedBox(width: 4),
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
                                  color: AppColors.primaryBlueColor,
                                  size: 18,
                                ),
                                selectedItemBuilder: (context) {
                                  return branchController.branches.map((branch) {
                                    return Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.store_rounded,
                                          size: 16,
                                          color: AppColors.primaryBlueColor,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          branch.branchName ?? 'Branch',
                                          style: TextStyle(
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
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  homeCtrl.setSelectedBranchId(value);
                                  _fetchDailySummary();
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.01),

                  // Income & Expense cards
                  Consumer<HomeScreenController>(
                    builder: (context, homeController, _) {
                      final summary = homeController.getdailySummary.isNotEmpty
                          ? homeController.getdailySummary.first
                          : null;
                      final incomeAmount = summary?.income?.amount ?? 0;
                      final incomePercent = summary?.income?.percentage ?? 0;
                      final incomeUptrend = summary?.income?.uptrend ?? true;
                      final expenseAmount = summary?.expense?.amount ?? 0;
                      final expensePercent = summary?.expense?.percentage ?? 0;
                      final expenseUptrend = summary?.expense?.uptrend ?? true;

                      return Row(
                        children: [
                          // Income card
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(width * 0.03),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.shade200,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColors.green.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.arrow_downward,
                                          color: AppColors.green,
                                          size: 16,
                                        ),
                                      ),
                                      AppText(
                                        text: '${incomePercent.toStringAsFixed(1)}%${incomeUptrend ? '\u2191' : '\u2193'}',
                                        style: appTextStyle(
                                          11,
                                          FontWeight.w600,
                                          incomeUptrend ? AppColors.green : AppColors.redColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: height * 0.008),
                                  AppText(
                                    text: 'Income',
                                    style: appTextStyle(
                                      12,
                                      FontWeight.w500,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                  SizedBox(height: height * 0.003),
                                  AppText(
                                    text: '\u20B9${NumberFormat('#,##,###').format(incomeAmount)}',
                                    style: appTextStyle(
                                      18,
                                      FontWeight.w700,
                                      AppColors.primaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.03),
                          // Expense card
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(width * 0.03),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.shade200,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColors.redColor.withOpacity(0.1),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.arrow_upward,
                                          color: AppColors.redColor,
                                          size: 16,
                                        ),
                                      ),
                                      AppText(
                                        text: '${expensePercent.toStringAsFixed(1)}%${expenseUptrend ? '\u2191' : '\u2193'}',
                                        style: appTextStyle(
                                          11,
                                          FontWeight.w600,
                                          expenseUptrend ? AppColors.green : AppColors.redColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: height * 0.008),
                                  AppText(
                                    text: 'Expense',
                                    style: appTextStyle(
                                      12,
                                      FontWeight.w500,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                  SizedBox(height: height * 0.003),
                                  AppText(
                                    text: '\u20B9${NumberFormat('#,##,###').format(expenseAmount)}',
                                    style: appTextStyle(
                                      18,
                                      FontWeight.w700,
                                      AppColors.primaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  SizedBox(height: height * 0.015),
                ],
              ),
            ),

            // ── Navigation Cards ──
            Padding(
              padding: EdgeInsets.symmetric(horizontal: contentPadding),
              child: _buildPhoneNavCards(width, height),
            ),
            SizedBox(height: height * 0.02),
            ],
            ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // ── Phone: single-column nav cards ──
  Widget _buildPhoneNavCards(double width, double height) {
    final cards = _getNavCards();
    return Column(
      children: cards.map((card) {
        return Padding(
          padding: EdgeInsets.only(bottom: height * 0.01),
          child: _buildNavCard(
            icon: card['icon'] as IconData,
            iconColor: card['color'] as Color,
            title: card['title'] as String,
            subtitle: card['subtitle'] as String,
            onTap: card['onTap'] as VoidCallback,
          ),
        );
      }).toList(),
    );
  }

  // ── Tablet: 2-column grid nav cards ──
  Widget _buildTabletNavCards(double availableHeight) {
    final cards = _getNavCards();

    final List<Widget> rows = [];
    for (int i = 0; i < cards.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _buildNavCard(
                    icon: cards[i]['icon'] as IconData,
                    iconColor: cards[i]['color'] as Color,
                    title: cards[i]['title'] as String,
                    subtitle: cards[i]['subtitle'] as String,
                    onTap: cards[i]['onTap'] as VoidCallback,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < cards.length
                      ? _buildNavCard(
                          icon: cards[i + 1]['icon'] as IconData,
                          iconColor: cards[i + 1]['color'] as Color,
                          title: cards[i + 1]['title'] as String,
                          subtitle: cards[i + 1]['subtitle'] as String,
                          onTap: cards[i + 1]['onTap'] as VoidCallback,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  List<Map<String, dynamic>> _getNavCards() {
    final cards = <Map<String, dynamic>>[];

    cards.add({
      'icon': Icons.receipt_long_outlined,
      'color': AppColors.primaryBlueColor,
      'title': 'Invoices',
      'subtitle': 'View all invoices branch wise',
      'onTap': () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const InvoiceListScreen())),
    });

    if (_userModuleName == 'kitchen_order_ticket') {
      cards.add({
        'icon': Icons.restaurant_menu_rounded,
        'color': Colors.orange,
        'title': 'Generated Bills',
        'subtitle': 'View and manage KOT generated bills',
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TableBillGenerateScreen())),
      });
      cards.add({
        'icon': Icons.table_bar_rounded,
        'color': Colors.blue,
        'title': 'KOTs',
        'subtitle': 'View all KOTs',
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const running_kot.RunningKotScreen())),
      });
      if (_isTakeawayActive) {
        cards.add({
          'icon': Icons.takeout_dining_rounded,
          'color': Colors.green,
          'title': 'Takeaway',
          'subtitle': 'View all takeaway orders',
          'onTap': () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TakeawayOrdersScreen())),
        });
      }
      if (_isDeliveryActive) {
        cards.add({
          'icon': Icons.delivery_dining_rounded,
          'color': Colors.deepPurple,
          'title': 'Delivery',
          'subtitle': 'View all delivery orders',
          'onTap': () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DeliveryOrdersScreen())),
        });
      }
    } else {
      cards.add({
        'icon': Icons.pause_circle_outline_rounded,
        'color': AppColors.primaryBlueColor,
        'title': 'Held Carts',
        'subtitle': 'View and resume held sales',
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const HeldCartListScreen())),
      });
      cards.add({
        'icon': Icons.assignment_outlined,
        'color': Colors.teal,
        'title': 'Rental Invoices',
        'subtitle': 'View all rental invoices branch wise',
        'onTap': () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RentalInvoiceListScreen())),
      });
    }
    return cards;
  }

  Widget _buildNavCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(
                    text: title,
                    style: appTextStyle(
                      14, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 2),
                  AppText(
                    text: subtitle,
                    style: appTextStyle(
                      11, FontWeight.w400, AppColors.mediumGrey),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: AppColors.mediumGrey,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAccessItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors.primaryBlueColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          AppText(
            text: label,
            style: appTextStyle(
              11,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

}
