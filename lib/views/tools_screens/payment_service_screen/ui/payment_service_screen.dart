import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/BranchPaymentSettings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/model/GetAllBranchPaymentSettings_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class BillSettingsScreen extends StatefulWidget {
  const BillSettingsScreen({super.key});

  @override
  State<BillSettingsScreen> createState() => _BillSettingsScreenState();
}

class _BillSettingsScreenState extends State<BillSettingsScreen>
    with SingleTickerProviderStateMixin {
  String? _userRole;
  bool _isAdmin = false;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeScreen();
    });
  }

  void _onTabChanged() {
    if (!mounted) return;
    setState(() {});

    // Refresh data based on selected tab
    if (_tabController.index == 0) {
      // Payment Methods tab - refresh payment services
      if (_isAdmin) {
        _fetchAllBranchesPaymentServices();
      } else {
        _fetchPaymentServices();
      }
    } else if (_tabController.index == 1) {
      // Payment Setup tab - refresh branch payment settings
      context
          .read<BranchpaymentsettingsController>()
          .fetchBranchPaymentSettings(context: context);
    }
  }

  Future<void> _initializeScreen() async {
    // Get user role
    _userRole = await SecureStorage.getUserRole();
    if (!mounted) return;
    _isAdmin =
        _userRole?.toLowerCase() == 'admin' ||
        _userRole?.toLowerCase() == 'administrator';
    setState(() {});

    // Fetch Payment Methods data on initial load (tab 0)
    if (_isAdmin) {
      await _fetchAllBranchesPaymentServices();
    } else {
      await _fetchPaymentServices();
    }
  }

  Future<void> _fetchPaymentServices() async {
    if (!mounted) return;
    final controller = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );
    await controller.fetchPaymentServices(context: context);
  }

  Future<void> _fetchAllBranchesPaymentServices() async {
    if (!mounted) return;
    final controller = Provider.of<PaymentServicesController>(
      context,
      listen: false,
    );
    await controller.fetchAllBranchesPaymentServices(context: context);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  // ── Responsive helpers ─────────────────────────────────────────────────────
  bool _isTablet(BuildContext context) =>
      MediaQuery.of(context).size.shortestSide >= 600;

  bool _isLandscape(BuildContext context) =>
      MediaQuery.of(context).orientation == Orientation.landscape;

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    final bool isTablet = _isTablet(context);
    final bool isLandscape = _isLandscape(context);

    return Consumer<PaymentServicesController>(
      builder: (context, controller, child) {
        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            backgroundColor: const Color(0xFFF5F5F5),
            resizeToAvoidBottomInset: true,
            appBar: CustomAppBar(
              centerTitle: true,
              title: "Payment Services",
              showBackButton: true,
              bottom: TabBar(
                controller: _tabController,
                labelColor: AppColors.primaryBlueColor,
                unselectedLabelColor: Colors.grey.shade600,
                indicatorColor: AppColors.primaryBlueColor,
                indicatorWeight: 3,
                labelStyle: appTextStyle(
                  isTablet ? 15 : 13,
                  FontWeight.w600,
                  AppColors.primaryBlueColor,
                ),
                unselectedLabelStyle: appTextStyle(
                  isTablet ? 15 : 13,
                  FontWeight.w500,
                  Colors.grey.shade600,
                ),
                tabs: const [
                  Tab(text: "Payment Methods"),
                  Tab(text: "Payment Setup"),
                ],
              ),
            ),
            body: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Payment Modes
                _buildPaymentModesTab(
                    controller, height, width, isTablet, isLandscape),
                // Tab 2: Payment Setup
                _buildPaymentSetupTab(
                    height, width, isTablet, isLandscape),
              ],
            ),
          ),
        );
      },
    );
  }

  // Tab 1: Payment Modes Content
  Widget _buildPaymentModesTab(
    PaymentServicesController controller,
    double height,
    double width,
    bool isTablet,
    bool isLandscape,
  ) {
    // Only apply tablet landscape 2-column layout; portrait uses the original design unchanged
    if (isTablet && isLandscape) {
      return SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 48),
          child: _buildPaymentModesLandscapeLayout(
              controller, height, width, 56, 16),
        ),
      );
    }

    // Portrait (mobile & tablet): original design
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.02,
          horizontal: width * 0.04,
        ),
        child: _buildPaymentModesPortraitLayout(
            controller, height, width, height * 0.055, 14),
      ),
    );
  }

  Widget _buildPaymentModesPortraitLayout(
    PaymentServicesController controller,
    double height,
    double width,
    double btnHeight,
    double btnFontSize,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isAdmin && controller.allBranchPaymentServices != null) ...[
          _buildBranchSelector(controller, height, width),
          SizedBox(height: height * 0.02),
        ],
        _buildSectionCard(
          title: "Payment Methods",
          icon: Icons.payment,
          child: _buildPaymentToggles(controller),
        ),
        SizedBox(height: height * 0.02),
        if (controller.selectedPosTerminal.isNotEmpty) ...[
          _buildSectionCard(
            title: "Point of Sale (POS) Terminal",
            icon: Icons.point_of_sale,
            child: _buildReadOnlyInfoItem(
              icon: Icons.tap_and_play,
              label: "POS Terminal",
              value: controller.selectedPosTerminal,
            ),
          ),
          SizedBox(height: height * 0.02),
        ],
        if (controller.selectedUPI.isNotEmpty) ...[
          _buildSectionCard(
            title: "UPI Details",
            icon: Icons.qr_code,
            child: _buildReadOnlyInfoItem(
              icon: Icons.alternate_email,
              label: "UPI ID",
              value: controller.selectedUPI,
            ),
          ),
          SizedBox(height: height * 0.02),
        ],
        SizedBox(height: height * 0.01),
        _buildSaveButton(controller, btnHeight, btnFontSize),
        SizedBox(height: height * 0.03),
      ],
    );
  }

  Widget _buildPaymentModesLandscapeLayout(
    PaymentServicesController controller,
    double height,
    double width,
    double btnHeight,
    double btnFontSize,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 50:50 row — Left: Select Branch, Right: Payment Methods
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left half: Branch Selector (admin) or empty placeholder
            Expanded(
              child: _isAdmin && controller.allBranchPaymentServices != null
                  ? _buildBranchSelector(controller, height, width)
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 20),
            // Right half: Payment Methods
            Expanded(
              child: _buildSectionCard(
                title: "Payment Methods",
                icon: Icons.payment,
                child: _buildPaymentToggles(controller),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _buildSaveButton(controller, btnHeight, btnFontSize),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPaymentToggles(PaymentServicesController controller) {
    return Column(
      children: [
        _buildPaymentToggleItem(
          icon: AppAssets.cashIcon,
          title: "Cash",
          subtitle: "Accept cash payments",
          value: controller.cash,
          onChanged: (value) => controller.setCash(value),
        ),
        _buildDivider(),
        _buildPaymentToggleItem(
          icon: AppAssets.cardIcon,
          title: "Card",
          subtitle: "Accept debit/credit card payments",
          value: controller.card,
          onChanged: (value) => controller.setCard(value),
        ),
        _buildDivider(),
        _buildPaymentToggleItem(
          icon: AppAssets.upiIcon,
          title: "UPI",
          subtitle: "Accept UPI payments",
          value: controller.upi,
          onChanged: (value) => controller.setUpi(value),
        ),
        _buildDivider(),
        _buildPaymentToggleItem(
          iconData: Icons.credit_score,
          title: "Credit",
          subtitle: "Allow credit payments",
          value: controller.credit,
          onChanged: (value) => controller.setCredit(value),
        ),
        _buildDivider(),
        _buildPaymentToggleItem(
          iconData: Icons.call_split,
          title: "Split Payment",
          subtitle: "Allow splitting bill across methods",
          value: controller.split,
          onChanged: (value) => controller.setSplit(value),
        ),
      ],
    );
  }

  Widget _buildSaveButton(
    PaymentServicesController controller,
    double btnHeight,
    double btnFontSize,
  ) {
    return SizedBox(
      width: double.infinity,
      height: btnHeight,
      child: ElevatedButton(
        onPressed: () async {
          if (_isAdmin) {
            final branches = controller.allBranchPaymentServices?.branches;
            if (branches != null &&
                controller.selectedBranchIndex >= 0 &&
                controller.selectedBranchIndex < branches.length) {
              final branchId =
                  branches[controller.selectedBranchIndex].branchId;
              if (branchId != null) {
                await controller.updateBranchPaymentServices(
                  context: context,
                  branchId: branchId,
                );
              }
            }
          } else {
            await controller.updatePaymentServices(context: context);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryBlueColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: AppText(
          text: "Save Changes",
          style: appTextStyle(btnFontSize, FontWeight.w600, Colors.white),
        ),
      ),
    );
  }

  // Read-only info item widget
  Widget _buildReadOnlyInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: AppColors.primaryBlueColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: label,
                  style: appTextStyle(
                    12,
                    FontWeight.w500,
                    Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                AppText(
                  text: value,
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Tab 2: Payment Setup Content
  Widget _buildPaymentSetupTab(
      double height, double width, bool isTablet, bool isLandscape) {
    return Consumer<BranchpaymentsettingsController>(
      builder: (context, controller, child) {
        if (controller.isLoading) {
          return const Center(child: SizedBox.shrink());
        }

        if (controller.errorMessage != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppColors.mediumGrey,
                ),
                SizedBox(height: height * 0.02),
                AppText(
                  text: 'Failed to load settings',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                SizedBox(height: height * 0.02),
                ElevatedButton(
                  onPressed: () =>
                      controller.fetchBranchPaymentSettings(context: context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                  ),
                  child: const Text(
                    'Retry',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }

        if (controller.getBranchPaymentSettings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.settings_outlined,
                  size: 64,
                  color: AppColors.mediumGrey,
                ),
                SizedBox(height: height * 0.02),
                AppText(
                  text: 'No branches found',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
              ],
            ),
          );
        }

        final double hPad = isTablet ? (isLandscape ? 48 : 32) : width * 0.04;
        final double vPad = isTablet ? 24 : height * 0.02;

        if (isTablet && isLandscape) {
          // Tablet landscape: 2-column grid
          return RefreshIndicator(
            onRefresh: () =>
                controller.fetchBranchPaymentSettings(context: context),
            color: AppColors.primaryBlueColor,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
              child: _buildTabletLandscapeGrid(
                  controller, height, width, isTablet),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () =>
              controller.fetchBranchPaymentSettings(context: context),
          color: AppColors.primaryBlueColor,
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            itemCount: controller.getBranchPaymentSettings.length,
            itemBuilder: (context, index) {
              final branchSettings =
                  controller.getBranchPaymentSettings[index];
              return _buildBranchPaymentCard(
                context: context,
                controller: controller,
                branchSettings: branchSettings,
                index: index,
                width: width,
                height: height,
                isTablet: isTablet,
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTabletLandscapeGrid(
    BranchpaymentsettingsController controller,
    double height,
    double width,
    bool isTablet,
  ) {
    final items = controller.getBranchPaymentSettings;
    final List<Widget> rows = [];
    for (int i = 0; i < items.length; i += 2) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildBranchPaymentCard(
                context: context,
                controller: controller,
                branchSettings: items[i],
                index: i,
                width: width / 2,
                height: height,
                isTablet: isTablet,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: i + 1 < items.length
                  ? _buildBranchPaymentCard(
                      context: context,
                      controller: controller,
                      branchSettings: items[i + 1],
                      index: i + 1,
                      width: width / 2,
                      height: height,
                      isTablet: isTablet,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      rows.add(const SizedBox(height: 20));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    );
  }

  Widget _buildBranchPaymentCard({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required GetBranchPaymentSettings branchSettings,
    required int index,
    required double width,
    required double height,
    bool isTablet = false,
  }) {
    final double hPad = isTablet ? 20 : width * 0.04;
    final double vPad = isTablet ? 14 : height * 0.01;
    final double avatarSize = isTablet ? 44 : 36;
    final double avatarFontSize = isTablet ? 20 : 16;
    final double titleFontSize = isTablet ? 16 : 14;

    return Container(
      margin: EdgeInsets.only(bottom: height * 0.015),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branch Name Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isTablet ? 16 : height * 0.015,
            ),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlueColor,
                        AppColors.primaryBlueColor.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: AppText(
                      text: (branchSettings.branchName ?? 'B')[0].toUpperCase(),
                      style: appTextStyle(
                          avatarFontSize, FontWeight.w700, Colors.white),
                    ),
                  ),
                ),
                SizedBox(width: isTablet ? 14 : width * 0.03),
                Expanded(
                  child: AppText(
                    text: branchSettings.branchName ?? 'Unknown Branch',
                    style: appTextStyle(
                      titleFontSize,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // POS Terminals Section
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // POS Terminals Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.point_of_sale,
                          size: isTablet ? 22 : 18,
                          color: AppColors.primaryBlueColor,
                        ),
                        SizedBox(width: isTablet ? 10 : width * 0.02),
                        AppText(
                          text: 'POS Terminals',
                          style: appTextStyle(
                            isTablet ? 15 : 13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => _showAddPosTerminal(
                        context: context,
                        controller: controller,
                        branchId: branchSettings.branchId ?? 0,
                        branchIndex: index,
                        isTablet: isTablet,
                      ),
                      icon: Icon(
                        Icons.add_circle,
                        color: AppColors.primaryBlueColor,
                        size: isTablet ? 28 : 24,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),

                // POS Terminals List
                if (branchSettings.posTerminals != null &&
                    branchSettings.posTerminals!.isNotEmpty)
                  ...branchSettings.posTerminals!.map((terminal) {
                    return _buildTerminalToggleRow(
                      title: terminal.terminalName ?? 'Unknown Terminal',
                      isDefault: terminal.isDefault ?? false,
                      onChanged: (value) async {
                        if (value && terminal.id != null) {
                          controller.updatePosTerminalDefault(
                            branchIndex: index,
                            terminalId: terminal.id!,
                          );
                          await controller.setPosTerminalDefault(
                            branchId: branchSettings.branchId ?? 0,
                            posTerminalId: terminal.id!,
                          );
                        }
                      },
                      onDelete: () => _showDeleteConfirmation(
                        context: context,
                        title: 'Delete POS Terminal',
                        message: 'Are you sure you want to delete ?',
                        onConfirm: () async {
                          if (terminal.id != null) {
                            final success = await controller.deletePosTerminal(
                              terminalId: terminal.id!,
                            );
                            if (success) {
                              controller.removePosTerminalFromLocal(
                                branchIndex: index,
                                terminalId: terminal.id!,
                              );
                            }
                          }
                        },
                      ),
                    );
                  }).toList()
                else
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: height * 0.01),
                    child: AppText(
                      text: 'No POS terminals added',
                      style: appTextStyle(
                        isTablet ? 13 : 12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ),

                Divider(
                  color: Colors.grey.withOpacity(0.2),
                  height: height * 0.02,
                ),

                // UPI Accounts Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.qr_code,
                          size: isTablet ? 22 : 18,
                          color: AppColors.primaryBlueColor,
                        ),
                        SizedBox(width: isTablet ? 10 : width * 0.02),
                        AppText(
                          text: 'UPI Accounts',
                          style: appTextStyle(
                            isTablet ? 15 : 13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => _showAddUpiAccount(
                        context: context,
                        controller: controller,
                        branchId: branchSettings.branchId ?? 0,
                        branchIndex: index,
                        isTablet: isTablet,
                      ),
                      icon: Icon(
                        Icons.add_circle,
                        color: AppColors.primaryBlueColor,
                        size: isTablet ? 28 : 24,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.01),

                // UPI Accounts List
                if (branchSettings.upiAccounts != null &&
                    branchSettings.upiAccounts!.isNotEmpty)
                  ...branchSettings.upiAccounts!.map((upiAccount) {
                    return _buildUpiToggleRow(
                      upiId: upiAccount.upiId ?? 'Unknown UPI',
                      accountName: upiAccount.accountName ?? '',
                      isDefault: upiAccount.isDefault ?? false,
                      onChanged: (value) async {
                        if (value && upiAccount.id != null) {
                          controller.updateUpiAccountDefault(
                            branchIndex: index,
                            upiAccountId: upiAccount.id!,
                          );
                          await controller.setUpiAccountDefault(
                            branchId: branchSettings.branchId ?? 0,
                            upiAccountId: upiAccount.id!,
                          );
                        }
                      },
                      onDelete: () => _showDeleteConfirmation(
                        context: context,
                        title: 'Delete UPI Account',
                        message: 'Are you sure you want to delete ?',
                        onConfirm: () async {
                          if (upiAccount.id != null) {
                            final success = await controller.deleteUpiAccount(
                              upiAccountId: upiAccount.id!,
                            );
                            if (success) {
                              controller.removeUpiAccountFromLocal(
                                branchIndex: index,
                                upiAccountId: upiAccount.id!,
                              );
                            }
                          }
                        },
                      ),
                    );
                  }).toList()
                else
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: height * 0.01),
                    child: AppText(
                      text: 'No UPI accounts added',
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalToggleRow({
    required String title,
    required bool isDefault,
    required ValueChanged<bool> onChanged,
    VoidCallback? onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDefault
                  ? AppColors.primaryBlueColor.withOpacity(0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.tap_and_play,
              size: 18,
              color: isDefault
                  ? AppColors.primaryBlueColor
                  : Colors.grey.shade500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: isDefault ? 'Default' : 'Tap to set as default',
                  style: appTextStyle(
                    11,
                    FontWeight.w400,
                    isDefault
                        ? AppColors.primaryBlueColor
                        : AppColors.mediumGrey,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 45,
            child: Transform.scale(
              scale: 0.85,
              child: Switch(
                value: isDefault,
                onChanged: onChanged,
                activeColor: AppColors.primaryBlueColor,
                activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.3),
                inactiveThumbColor: Colors.grey.shade400,
                inactiveTrackColor: Colors.grey.shade300,
              ),
            ),
          ),
          if (onDelete != null)
            GestureDetector(
              onTap: onDelete,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.delete_outline,
                  color: Colors.red.shade400,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUpiToggleRow({
    required String upiId,
    required String accountName,
    required bool isDefault,
    required ValueChanged<bool> onChanged,
    VoidCallback? onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isDefault
                  ? AppColors.primaryBlueColor.withOpacity(0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.alternate_email,
              size: 18,
              color: isDefault
                  ? AppColors.primaryBlueColor
                  : Colors.grey.shade500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: upiId,
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: accountName.isNotEmpty
                      ? accountName
                      : (isDefault ? 'Default' : 'Tap to set as default'),
                  style: appTextStyle(
                    11,
                    FontWeight.w400,
                    isDefault
                        ? AppColors.primaryBlueColor
                        : AppColors.mediumGrey,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 45,
            child: Transform.scale(
              scale: 0.85,
              child: Switch(
                value: isDefault,
                onChanged: onChanged,
                activeColor: AppColors.primaryBlueColor,
                activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.3),
                inactiveThumbColor: Colors.grey.shade400,
                inactiveTrackColor: Colors.grey.shade300,
              ),
            ),
          ),
          if (onDelete != null)
            GestureDetector(
              onTap: onDelete,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.delete_outline,
                  color: Colors.red.shade400,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showAddPosTerminal({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
    bool isTablet = false,
  }) {
    if (isTablet) {
      _showAddPosTerminalDialog(
        context: context,
        controller: controller,
        branchId: branchId,
        branchIndex: branchIndex,
      );
    } else {
      _showAddPosTerminalBottomSheet(
        context: context,
        controller: controller,
        branchId: branchId,
        branchIndex: branchIndex,
      );
    }
  }

  void _showAddPosTerminalDialog({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
  }) {
    final terminalNameController = TextEditingController();
    bool isDefault = false;
    final parentContext = this.context;
    final bool isLandscape = _isLandscape(context);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.symmetric(
                horizontal: isLandscape ? 80 : 48,
                vertical: isLandscape ? 24 : 48,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isLandscape ? 520 : 460,
                  maxHeight: isLandscape
                      ? MediaQuery.of(builderContext).size.height * 0.88
                      : MediaQuery.of(builderContext).size.height * 0.75,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 30,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(24, 20, 12, 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20)),
                          border: Border(
                              bottom: BorderSide(
                                  color: Colors.grey.shade100)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.point_of_sale,
                                  color: AppColors.primaryBlueColor,
                                  size: 20),
                            ),
                            const SizedBox(width: 12),
                            AppText(
                              text: 'Add POS Terminal',
                              style: appTextStyle(17, FontWeight.w700,
                                  AppColors.primaryTextColor),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext),
                              icon: Icon(Icons.close_rounded,
                                  color: Colors.grey.shade500, size: 22),
                              splashRadius: 20,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                      // Body
                      Flexible(
                        child: SingleChildScrollView(
                          padding:
                              const EdgeInsets.fromLTRB(24, 20, 24, 8),
                          child: isLandscape
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: _buildDialogTextField(
                                        label: 'Terminal Name',
                                        hint: 'Enter terminal name',
                                        controller: terminalNameController,
                                        prefixIcon: Icons.tap_and_play,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildDialogToggleRow(
                                        label: 'Set as Default',
                                        value: isDefault,
                                        onChanged: (v) => setModalState(
                                            () => isDefault = v),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildDialogTextField(
                                      label: 'Terminal Name',
                                      hint: 'Enter terminal name',
                                      controller: terminalNameController,
                                      prefixIcon: Icons.tap_and_play,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildDialogToggleRow(
                                      label: 'Set as Default',
                                      value: isDefault,
                                      onChanged: (v) =>
                                          setModalState(() => isDefault = v),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      // Footer
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(20)),
                          border: Border(
                              top: BorderSide(color: Colors.grey.shade100)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    Navigator.pop(dialogContext),
                                icon: const Icon(Icons.close, size: 16),
                                label: const Text('Cancel'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryBlueColor,
                                  side: BorderSide(
                                      color: AppColors.primaryBlueColor
                                          .withOpacity(0.6)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 13),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  if (terminalNameController.text
                                      .trim()
                                      .isEmpty) {
                                    _showValidationError(
                                        'Please enter terminal name');
                                    return;
                                  }
                                  Navigator.pop(dialogContext);
                                  final success =
                                      await controller.addPosTerminal(
                                    branchId: branchId,
                                    terminalName: terminalNameController.text
                                        .trim(),
                                    isDefault: isDefault,
                                  );
                                  if (success && mounted) {
                                    await controller
                                        .fetchBranchPaymentSettings(
                                            context: parentContext);
                                  }
                                },
                                icon: const Icon(Icons.check_rounded,
                                    size: 16, color: Colors.white),
                                label: const Text('Add Terminal'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppColors.primaryBlueColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 13),
                                  textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddPosTerminalBottomSheet({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
  }) {
    final terminalNameController = TextEditingController();
    bool isDefault = false;
    // Capture the parent context before showing bottom sheet
    final parentContext = this.context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(builderContext).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: 'Add POS Terminal',
                          style: appTextStyle(
                            18,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(builderContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Terminal Name Field
                    AppText(
                      text: 'Terminal Name',
                      style: appTextStyle(
                        13,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: terminalNameController,
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter terminal name',
                        hintStyle: appTextStyle(
                          12,
                          FontWeight.w400,
                          Colors.grey.shade400,
                        ),
                        prefixIcon: Icon(
                          Icons.tap_and_play,
                          color: AppColors.primaryBlueColor,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Is Default Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: 'Set as Default',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        Transform.scale(
                          scale: 0.85,
                          child: Switch(
                            value: isDefault,
                            onChanged: (value) {
                              setModalState(() {
                                isDefault = value;
                              });
                            },
                            activeColor: AppColors.primaryBlueColor,
                            activeTrackColor: AppColors.primaryBlueColor
                                .withOpacity(0.3),
                            inactiveThumbColor: Colors.grey.shade400,
                            inactiveTrackColor: Colors.grey.shade300,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Add Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (terminalNameController.text.trim().isEmpty) {
                            _showValidationError('Please enter terminal name');
                            return;
                          }

                          Navigator.pop(builderContext);

                          final success = await controller.addPosTerminal(
                            branchId: branchId,
                            terminalName: terminalNameController.text.trim(),
                            isDefault: isDefault,
                          );

                          if (success && mounted) {
                            await controller.fetchBranchPaymentSettings(
                              context: parentContext,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: AppText(
                          text: 'Add Terminal',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddUpiAccount({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
    bool isTablet = false,
  }) {
    if (isTablet) {
      _showAddUpiAccountDialog(
        context: context,
        controller: controller,
        branchId: branchId,
        branchIndex: branchIndex,
      );
    } else {
      _showAddUpiAccountBottomSheet(
        context: context,
        controller: controller,
        branchId: branchId,
        branchIndex: branchIndex,
      );
    }
  }

  void _showAddUpiAccountDialog({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
  }) {
    final upiIdController = TextEditingController();
    final accountNameController = TextEditingController();
    bool isDefault = false;
    final parentContext = this.context;
    final bool isLandscape = _isLandscape(context);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.symmetric(
                horizontal: isLandscape ? 80 : 48,
                vertical: isLandscape ? 24 : 48,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isLandscape ? 560 : 460,
                  maxHeight: isLandscape
                      ? MediaQuery.of(builderContext).size.height * 0.90
                      : MediaQuery.of(builderContext).size.height * 0.82,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 30,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(24, 20, 12, 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(20)),
                          border: Border(
                              bottom: BorderSide(
                                  color: Colors.grey.shade100)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.qr_code,
                                  color: AppColors.primaryBlueColor,
                                  size: 20),
                            ),
                            const SizedBox(width: 12),
                            AppText(
                              text: 'Add UPI Account',
                              style: appTextStyle(17, FontWeight.w700,
                                  AppColors.primaryTextColor),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext),
                              icon: Icon(Icons.close_rounded,
                                  color: Colors.grey.shade500, size: 22),
                              splashRadius: 20,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                      // Body
                      Flexible(
                        child: SingleChildScrollView(
                          padding:
                              const EdgeInsets.fromLTRB(24, 20, 24, 8),
                          child: isLandscape
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _buildDialogTextField(
                                            label: 'UPI ID',
                                            hint:
                                                'e.g. example@upi',
                                            controller: upiIdController,
                                            prefixIcon:
                                                Icons.alternate_email,
                                          ),
                                          const SizedBox(height: 16),
                                          _buildDialogTextField(
                                            label: 'Account Name',
                                            hint: 'Enter account name',
                                            controller:
                                                accountNameController,
                                            prefixIcon: Icons.person,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildDialogToggleRow(
                                        label: 'Set as Default',
                                        value: isDefault,
                                        onChanged: (v) => setModalState(
                                            () => isDefault = v),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildDialogTextField(
                                      label: 'UPI ID',
                                      hint: 'e.g. example@upi',
                                      controller: upiIdController,
                                      prefixIcon: Icons.alternate_email,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildDialogTextField(
                                      label: 'Account Name',
                                      hint: 'Enter account name',
                                      controller: accountNameController,
                                      prefixIcon: Icons.person,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildDialogToggleRow(
                                      label: 'Set as Default',
                                      value: isDefault,
                                      onChanged: (v) => setModalState(
                                          () => isDefault = v),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      // Footer
                      Container(
                        padding:
                            const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(20)),
                          border: Border(
                              top: BorderSide(color: Colors.grey.shade100)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    Navigator.pop(dialogContext),
                                icon: const Icon(Icons.close, size: 16),
                                label: const Text('Cancel'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryBlueColor,
                                  side: BorderSide(
                                      color: AppColors.primaryBlueColor
                                          .withOpacity(0.6)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 13),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  if (upiIdController.text.trim().isEmpty) {
                                    _showValidationError(
                                        'Please enter UPI ID');
                                    return;
                                  }
                                  if (accountNameController.text
                                      .trim()
                                      .isEmpty) {
                                    _showValidationError(
                                        'Please enter account name');
                                    return;
                                  }
                                  Navigator.pop(dialogContext);
                                  final success =
                                      await controller.addUpiAccount(
                                    branchId: branchId,
                                    upiId: upiIdController.text.trim(),
                                    accountName:
                                        accountNameController.text.trim(),
                                    isDefault: isDefault,
                                  );
                                  if (success && mounted) {
                                    await controller
                                        .fetchBranchPaymentSettings(
                                            context: parentContext);
                                  }
                                },
                                icon: const Icon(Icons.check_rounded,
                                    size: 16, color: Colors.white),
                                label: const Text('Add UPI Account'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppColors.primaryBlueColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 13),
                                  textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddUpiAccountBottomSheet({
    required BuildContext context,
    required BranchpaymentsettingsController controller,
    required int branchId,
    required int branchIndex,
  }) {
    final upiIdController = TextEditingController();
    final accountNameController = TextEditingController();
    bool isDefault = false;
    // Capture the parent context before showing bottom sheet
    final parentContext = this.context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (builderContext, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(builderContext).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: 'Add UPI Account',
                          style: appTextStyle(
                            18,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(builderContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // UPI ID Field
                    AppText(
                      text: 'UPI ID',
                      style: appTextStyle(
                        13,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: upiIdController,
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter UPI ID (e.g., example@upi)',
                        hintStyle: appTextStyle(
                          12,
                          FontWeight.w400,
                          Colors.grey.shade400,
                        ),
                        prefixIcon: Icon(
                          Icons.alternate_email,
                          color: AppColors.primaryBlueColor,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Account Name Field
                    AppText(
                      text: 'Account Name',
                      style: appTextStyle(
                        13,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: accountNameController,
                      style: appTextStyle(
                        13,
                        FontWeight.w500,
                        AppColors.primaryTextColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter account name',
                        hintStyle: appTextStyle(
                          12,
                          FontWeight.w400,
                          Colors.grey.shade400,
                        ),
                        prefixIcon: Icon(
                          Icons.person,
                          color: AppColors.primaryBlueColor,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade200),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Is Default Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          text: 'Set as Default',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        Transform.scale(
                          scale: 0.85,
                          child: Switch(
                            value: isDefault,
                            onChanged: (value) {
                              setModalState(() {
                                isDefault = value;
                              });
                            },
                            activeColor: AppColors.primaryBlueColor,
                            activeTrackColor: AppColors.primaryBlueColor
                                .withOpacity(0.3),
                            inactiveThumbColor: Colors.grey.shade400,
                            inactiveTrackColor: Colors.grey.shade300,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Add Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (upiIdController.text.trim().isEmpty) {
                            _showValidationError('Please enter UPI ID');
                            return;
                          }
                          if (accountNameController.text.trim().isEmpty) {
                            _showValidationError('Please enter account name');
                            return;
                          }

                          Navigator.pop(builderContext);

                          final success = await controller.addUpiAccount(
                            branchId: branchId,
                            upiId: upiIdController.text.trim(),
                            accountName: accountNameController.text.trim(),
                            isDefault: isDefault,
                          );

                          if (success && mounted) {
                            await controller.fetchBranchPaymentSettings(
                              context: parentContext,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: AppText(
                          text: 'Add UPI Account',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── Shared dialog field helpers ────────────────────────────────────────────
  Widget _buildDialogTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                appTextStyle(12, FontWeight.w400, Colors.grey.shade400),
            prefixIcon:
                Icon(prefixIcon, color: AppColors.primaryBlueColor, size: 20),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDialogToggleRow({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            text: label,
            style: appTextStyle(
                13, FontWeight.w600, AppColors.primaryTextColor),
          ),
          Transform.scale(
            scale: 0.9,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AppColors.primaryBlueColor,
              activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.3),
              inactiveThumbColor: Colors.grey.shade400,
              inactiveTrackColor: Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }

  // Branch Selector Widget for Admin
  Widget _buildBranchSelector(
    PaymentServicesController controller,
    double height,
    double width,
  ) {
    final allBranches = controller.allBranchPaymentServices;
    if (allBranches == null) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.store,
                    color: AppColors.primaryBlueColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                AppText(
                  text: "Select Branch",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade200),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                if (allBranches.branches != null &&
                    allBranches.branches!.isNotEmpty) ...[
                  // Branch List
                  ...allBranches.branches!.asMap().entries.map((entry) {
                    final index = entry.key;
                    final branch = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildBranchItem(
                        title: branch.branchName ?? "Branch ${branch.branchId}",
                        subtitle: branch.branchCode ?? "",
                        isSelected: controller.selectedBranchIndex == index,
                        hasOwnSettings: branch.hasOwnSettings ?? false,
                        onTap: () {
                          controller.setSelectedBranchIndex(index);
                        },
                        icon: Icons.storefront,
                      ),
                    );
                  }).toList(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchItem({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    required IconData icon,
    bool hasOwnSettings = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryBlueColor
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.white : Colors.grey.shade600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppText(
                          text: title,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            isSelected
                                ? AppColors.primaryBlueColor
                                : AppColors.primaryTextColor,
                          ),
                        ),
                      ),
                      if (hasOwnSettings)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: AppText(
                            text: "Custom",
                            style: appTextStyle(
                              9,
                              FontWeight.w600,
                              Colors.orange.shade700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    AppText(
                      text: subtitle,
                      style: appTextStyle(
                        11,
                        FontWeight.w400,
                        Colors.grey.shade600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: AppColors.primaryBlueColor,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.primaryBlueColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                AppText(
                  text: title,
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade200),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget _buildPaymentToggleItem({
    String? icon,
    IconData? iconData,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: value
                  ? AppColors.primaryBlueColor.withOpacity(0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: icon != null
                  ? Image.asset(
                      icon,
                      width: 24,
                      height: 24,
                      color: value
                          ? AppColors.primaryBlueColor
                          : Colors.grey.shade500,
                    )
                  : Icon(
                      iconData,
                      size: 24,
                      color: value
                          ? AppColors.primaryBlueColor
                          : Colors.grey.shade500,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style: appTextStyle(
                    11,
                    FontWeight.w400,
                    Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AppColors.primaryBlueColor,
              activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.3),
              inactiveThumbColor: Colors.grey.shade400,
              inactiveTrackColor: Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.grey.shade200);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: label,
          style: appTextStyle(12, FontWeight.w500, Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: appTextStyle(12, FontWeight.w400, Colors.grey.shade400),
            prefixIcon: Icon(icon, color: AppColors.primaryBlueColor, size: 20),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColors.primaryBlueColor,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showDeleteConfirmation({
    required BuildContext context,
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.whiteColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red.shade400,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppText(
                text: title,
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          ],
        ),
        content: AppText(
          text: message,
          style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              text: 'Cancel',
              style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade500,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: AppText(
              text: 'Delete',
              style: appTextStyle(14, FontWeight.w600, Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
