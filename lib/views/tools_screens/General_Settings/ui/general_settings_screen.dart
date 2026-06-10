import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/ui/backup_settings_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class GeneralSettingsScreen extends StatefulWidget {
  const GeneralSettingsScreen({super.key});

  @override
  State<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends State<GeneralSettingsScreen> {
  String? _userModuleName;

  @override
  void initState() {
    super.initState();
    _loadUserModule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GeneralSettingsController>().fetchGeneralSettings(context: context);
    });
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    setState(() {
      _userModuleName = moduleName;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'General Settings',
        centerTitle: true,
        callback: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            context.read<NavigationController>().updateIndex(0);
          }
        },
      ),
      body: Consumer<GeneralSettingsController>(
        builder: (context, controller, child) {
          // Only show full-screen loader on initial load (when no data exists)
          if (controller.isLoading && controller.getGeneralSettings.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (controller.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: isTablet ? 56 : 64,
                    color: AppColors.mediumGrey,
                  ),
                  SizedBox(height: isTablet ? 16 : height * 0.02),
                  AppText(
                    text: 'Failed to load settings',
                    style: appTextStyle(16, FontWeight.w600, AppColors.mediumGrey),
                  ),
                  SizedBox(height: isTablet ? 16 : height * 0.02),
                  ElevatedButton(
                    onPressed: () => controller.fetchGeneralSettings(context: context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                    ),
                    child: const Text('Retry', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          if (controller.getGeneralSettings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.settings_outlined,
                    size: isTablet ? 56 : 64,
                    color: AppColors.mediumGrey,
                  ),
                  SizedBox(height: isTablet ? 16 : height * 0.02),
                  AppText(
                    text: 'No branches found',
                    style: appTextStyle(16, FontWeight.w600, AppColors.mediumGrey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => controller.fetchGeneralSettings(context: context),
            color: AppColors.primaryBlueColor,
            child: isTablet && isLandscape
              ? ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  children: [
                    if (OfflineManager.isOffline)
                      _buildBackupCard(context, width, height),
                    _buildLandscapeGrid(controller, width, height),
                  ],
                )
              : ListView(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 24 : width * 0.04,
                vertical: isTablet ? 20 : height * 0.02,
              ),
              children: [
                // Backup & Restore card (offline only)
                if (OfflineManager.isOffline)
                  _buildBackupCard(context, width, height),

                ...List.generate(controller.getGeneralSettings.length, (index) {
                  final settings = controller.getGeneralSettings[index];
                  return _buildBranchCard(
                    context: context,
                    controller: controller,
                    settings: settings,
                    index: index,
                    width: width,
                    height: height,
                    isTablet: isTablet,
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLandscapeGrid(
    GeneralSettingsController controller,
    double width,
    double height,
  ) {
    final settings = controller.getGeneralSettings;
    if (settings.length == 1) {
      // Single branch: center it with constrained width
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: _buildBranchCard(
            context: context,
            controller: controller,
            settings: settings[0],
            index: 0,
            width: width,
            height: height,
            isTablet: true,
          ),
        ),
      );
    }
    // Multiple branches: two-column layout
    final List<Widget> rows = [];
    for (int i = 0; i < settings.length; i += 2) {
      if (i + 1 < settings.length) {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildBranchCard(
                    context: context,
                    controller: controller,
                    settings: settings[i],
                    index: i,
                    width: width,
                    height: height,
                    isTablet: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildBranchCard(
                    context: context,
                    controller: controller,
                    settings: settings[i + 1],
                    index: i + 1,
                    width: width,
                    height: height,
                    isTablet: true,
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        // Odd item: half width
        rows.add(
          Row(
            children: [
              Expanded(
                child: _buildBranchCard(
                  context: context,
                  controller: controller,
                  settings: settings[i],
                  index: i,
                  width: width,
                  height: height,
                  isTablet: true,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }
    return Column(children: rows);
  }

  Widget _buildBackupCard(BuildContext context, double width, double height) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BackupSettingsScreen()),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: height * 0.015),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.cloud_upload_rounded,
                color: AppColors.primaryBlueColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Backup & Restore',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.blackColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Backup your data to Google Drive',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchCard({
    required BuildContext context,
    required GeneralSettingsController controller,
    required dynamic settings,
    required int index,
    required double width,
    required double height,
    bool isTablet = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: isTablet ? 16 : height * 0.015),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withOpacity(0.2),
          width: 1,
        ),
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
              horizontal: isTablet ? 16 : width * 0.04,
              vertical: isTablet ? 14 : height * 0.015,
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
                  width: 36,
                  height: 36,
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
                      text: (settings.branchName ?? 'B')[0].toUpperCase(),
                      style: appTextStyle(16, FontWeight.w700, Colors.white),
                    ),
                  ),
                ),
                SizedBox(width: isTablet ? 12 : width * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: settings.branchName ?? 'Unknown Branch',
                        style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (settings.regionalLanguage != null && settings.regionalLanguage!.isNotEmpty)
                        AppText(
                          text: 'Language: ${settings.regionalLanguage}',
                          style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Settings Options
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 16 : width * 0.04,
              vertical: isTablet ? 10 : height * 0.01,
            ),
            child: Column(
              children: [
                // Switch To Regional Language
                _buildSwitchRow(
                  title: 'Switch To Regional Language',
                  subtitle: 'Display items in regional language',
                  value: settings.switchToRegionalLanguage ?? false,
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      switchToRegionalLanguage: value,
                    );
                  },
                ),
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Negative Stock Entry
                _buildSwitchRow(
                  title: 'Negative Stock Entry',
                  subtitle: 'Allow stock to go below zero',
                  value: settings.negativeStockEntry ?? false,
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      negativeStockEntry: value,
                    );
                  },
                ),
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Show Cash Received & Balance
                _buildSwitchRow(
                  title: 'Show Cash Received & Balance',
                  subtitle: 'Display cash received and balance on receipt',
                  value: (settings.showCashReceived ?? false) || (settings.showCashBalance ?? false),
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      showCashReceived: value,
                      showCashBalance: value,
                    );
                  },
                ),
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Receipt Preview
                _buildSwitchRow(
                  title: 'Receipt Preview',
                  subtitle: 'Show preview before printing receipt',
                  value: settings.receiptPreview ?? false,
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      receiptPreview: value,
                    );
                  },
                ),
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Print Preview Screen
                _buildSwitchRow(
                  title: 'Print Preview Screen',
                  subtitle: 'Show invoice screen after generating bill',
                  value: settings.printPreviewScreen ?? false,
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      printPreviewScreen: value,
                    );
                  },
                ),
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Show Variant Type
                _buildSwitchRow(
                  title: 'Show Variant Type',
                  subtitle: 'Display variant name with item name',
                  value: settings.showVariantType ?? false,
                  onChanged: (value) {
                    controller.updateSetting(
                      index: index,
                      showVariantType: value,
                    );
                  },
                ),
                if (_userModuleName != 'kitchen_order_ticket') ...[
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  // Rental Mode
                  _buildSwitchRow(
                    title: 'Rental Mode',
                    subtitle: 'Enable rental mode for items',
                    value: settings.rentalMode ?? false,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        rentalMode: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  // Rental Item Show Sale
                  _buildSwitchRow(
                    title: 'Rental Item Show Sale',
                    subtitle: 'Show sale option for rental items',
                    value: settings.rentalItemShowSale ?? false,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        rentalItemShowSale: value,
                      );
                    },
                  ),
                ],
                // KOT Receipt Print Count & Cash Receipt Print Count (only for KOT module)
                if (_userModuleName == 'kitchen_order_ticket') ...[
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildCounterRow(
                    title: 'KOT Receipt Print Count',
                    subtitle: 'Number of copies to print for KOT receipt',
                    value: settings.kotReceiptPrintCount ?? 0,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        kotReceiptPrintCount: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildCounterRow(
                    title: 'Cash Receipt Print Count',
                    subtitle: 'Number of copies to print for cash receipt',
                    value: settings.cashReceiptPrintCount ?? 0,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        cashReceiptPrintCount: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildSwitchRow(
                    title: 'Send KOT to Kitchen',
                    subtitle: 'Automatically send KOT to kitchen printer',
                    value: settings.sendKotToKitchen ?? false,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        sendKotToKitchen: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildSwitchRow(
                    title: 'Send Cash Receipt',
                    subtitle: 'Automatically send cash receipt to printer',
                    value: settings.sendCashReceipt ?? false,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        sendCashReceipt: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildSwitchRow(
                    title: 'Enable Takeaway Update',
                    subtitle: 'Allow updating takeaway orders',
                    value: settings.enableTakeawayUpdate ?? false,
                    onChanged: (value) {
                      controller.updateSetting(
                        index: index,
                        enableTakeawayUpdate: value,
                      );
                    },
                  ),
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  _buildMinuteRow(
                    title: 'Table Order Wait Time',
                    subtitle: 'Wait time in minutes for table orders',
                    value: settings.tableOrderWaitTime ?? 0,
                    onTap: () async {
                      final minutes = await _pickMinutes(
                        context,
                        settings.tableOrderWaitTime ?? 0,
                      );
                      if (minutes != null) {
                        controller.updateSetting(
                          index: index,
                          tableOrderWaitTime: minutes,
                        );
                      }
                    },
                  ),
                ],
                // Order Type Settings (only for KOT module)
                if (_userModuleName == 'kitchen_order_ticket' &&
                    settings.orderTypeSettings != null &&
                    settings.orderTypeSettings!.isNotEmpty) ...[
                  Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.restaurant_menu_rounded,
                          size: 18,
                          color: AppColors.primaryBlueColor,
                        ),
                        const SizedBox(width: 8),
                        AppText(
                          text: 'Order Type Settings',
                          style: appTextStyle(
                            13,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...List.generate(
                    settings.orderTypeSettings!.length,
                    (orderIndex) {
                      final orderType = settings.orderTypeSettings![orderIndex];
                      return Column(
                        children: [
                          _buildSwitchRow(
                            title: orderType.name ?? 'Unknown',
                            subtitle: 'Enable or disable ${orderType.name ?? 'this order type'}',
                            value: orderType.isActive ?? false,
                            onChanged: (value) {
                              controller.updateOrderTypeSetting(
                                branchIndex: index,
                                orderTypeIndex: orderIndex,
                                isActive: value,
                              );
                            },
                          ),
                          if (orderIndex < settings.orderTypeSettings!.length - 1)
                            Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                        ],
                      );
                    },
                  ),
                ],
                Divider(color: Colors.grey.withOpacity(0.2), height: 1),
                // Shop Opening Time
                _buildTimeRow(
                  title: 'Shop Opening Time',
                  subtitle: 'Set the daily shop opening time',
                  value: settings.shopOpeningTime,
                  onTap: () async {
                    final time = await _pickTime(
                      context,
                      settings.shopOpeningTime,
                    );
                    if (time != null) {
                      controller.updateSetting(
                        index: index,
                        shopOpeningTime: time,
                      );
                    }
                  },
                ),

              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.primaryBlueColor,
              activeColor: Colors.white,
              inactiveTrackColor: const Color(0xFFE5E7EB),
              inactiveThumbColor: const Color(0xFFD1D5DB),
              trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.transparent;
                }
                return const Color(0xFFD1D5DB);
              }),
              trackOutlineWidth: WidgetStateProperty.all(1.5),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterRow({
    required String title,
    required String subtitle,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: value > 0 ? () => onChanged(value - 1) : null,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: value > 0
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: value > 0
                          ? AppColors.primaryBlueColor.withOpacity(0.3)
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Icon(
                    Icons.remove,
                    size: 16,
                    color: value > 0
                        ? AppColors.primaryBlueColor
                        : Colors.grey.shade400,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: AppText(
                  text: '$value',
                  style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
                ),
              ),
              GestureDetector(
                onTap: () => onChanged(value + 1),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                    ),
                  ),
                  child: Icon(
                    Icons.add,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeRow({
    required String title,
    required String subtitle,
    required String? value,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 6),
                  AppText(
                    text: value != null && value.isNotEmpty
                        ? _formatTimeDisplay(value)
                        : 'Set Time',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _pickTime(BuildContext context, String? currentValue) async {
    int selectedHour = 9;
    int selectedMinute = 0;
    bool isAM = true;

    if (currentValue != null && currentValue.isNotEmpty) {
      try {
        final parts = currentValue.split(':');
        final h = int.parse(parts[0]);
        final m = int.parse(parts[1]);
        isAM = h < 12;
        selectedHour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
        selectedMinute = m;
      } catch (_) {}
    }

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final pickerWidget = _TimePickerSheet(
      initialHour: selectedHour,
      initialMinute: selectedMinute,
      initialIsAM: isAM,
    );

    if (isTablet) {
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 400,
              child: pickerWidget,
            ),
          );
        },
      );
      return result;
    }

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => pickerWidget,
    );

    return result;
  }

  String _formatTimeDisplay(String time) {
    try {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
      return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
    } catch (_) {
      return time;
    }
  }

  Widget _buildMinuteRow({
    required String title,
    required String subtitle,
    required int value,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: AppColors.primaryBlueColor,
                  ),
                  const SizedBox(width: 6),
                  AppText(
                    text: '$value min',
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<int?> _pickMinutes(BuildContext context, int currentValue) async {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final pickerWidget = _MinutePickerSheet(initialMinutes: currentValue);

    if (isTablet) {
      final result = await showDialog<int>(
        context: context,
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Container(
              width: 400,
              child: pickerWidget,
            ),
          );
        },
      );
      return result;
    }

    final result = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => pickerWidget,
    );
    return result;
  }
}

class _TimePickerSheet extends StatefulWidget {
  final int initialHour;
  final int initialMinute;
  final bool initialIsAM;

  const _TimePickerSheet({
    required this.initialHour,
    required this.initialMinute,
    required this.initialIsAM,
  });

  @override
  State<_TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<_TimePickerSheet> {
  late int _selectedHour;
  late int _selectedMinute;
  late bool _isAM;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialHour;
    _selectedMinute = widget.initialMinute;
    _isAM = widget.initialIsAM;

    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  String _to24Hour() {
    int hour24 = _selectedHour;
    if (!_isAM && _selectedHour != 12) {
      hour24 = _selectedHour + 12;
    } else if (_isAM && _selectedHour == 12) {
      hour24 = 0;
    }
    return '${hour24.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Padding(
            padding: EdgeInsets.only(top: height * 0.015),
            child: Container(
              width: width * 0.1,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.018,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Select Time',
                  style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(
                    Icons.close,
                    color: AppColors.mediumGrey,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.grey.shade200, height: 1),

          // Time Picker Wheels
          SizedBox(
            height: height * 0.25,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hour wheel
                SizedBox(
                  width: width * 0.2,
                  child: ListWheelScrollView.useDelegate(
                    controller: _hourController,
                    itemExtent: 50,
                    physics: const FixedExtentScrollPhysics(),
                    perspective: 0.005,
                    diameterRatio: 1.5,
                    onSelectedItemChanged: (index) {
                      setState(() => _selectedHour = index + 1);
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 12,
                      builder: (context, index) {
                        final hour = index + 1;
                        final isSelected = hour == _selectedHour;
                        return Center(
                          child: AppText(
                            text: hour.toString().padLeft(2, '0'),
                            style: appTextStyle(
                              isSelected ? 22 : 16,
                              isSelected ? FontWeight.w700 : FontWeight.w400,
                              isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.mediumGrey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Colon separator
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width * 0.02),
                  child: AppText(
                    text: ':',
                    style: appTextStyle(24, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                ),

                // Minute wheel
                SizedBox(
                  width: width * 0.2,
                  child: ListWheelScrollView.useDelegate(
                    controller: _minuteController,
                    itemExtent: 50,
                    physics: const FixedExtentScrollPhysics(),
                    perspective: 0.005,
                    diameterRatio: 1.5,
                    onSelectedItemChanged: (index) {
                      setState(() => _selectedMinute = index);
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 60,
                      builder: (context, index) {
                        final isSelected = index == _selectedMinute;
                        return Center(
                          child: AppText(
                            text: index.toString().padLeft(2, '0'),
                            style: appTextStyle(
                              isSelected ? 22 : 16,
                              isSelected ? FontWeight.w700 : FontWeight.w400,
                              isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.mediumGrey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                SizedBox(width: width * 0.04),

                // AM/PM toggle
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _isAM = true),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.04,
                          vertical: height * 0.012,
                        ),
                        decoration: BoxDecoration(
                          color: _isAM
                              ? AppColors.primaryBlueColor
                              : Colors.grey.shade100,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10),
                          ),
                        ),
                        child: AppText(
                          text: 'AM',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            _isAM ? Colors.white : AppColors.mediumGrey,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _isAM = false),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.04,
                          vertical: height * 0.012,
                        ),
                        decoration: BoxDecoration(
                          color: !_isAM
                              ? AppColors.primaryBlueColor
                              : Colors.grey.shade100,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(10),
                          ),
                        ),
                        child: AppText(
                          text: 'PM',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            !_isAM ? Colors.white : AppColors.mediumGrey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Confirm button
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.02,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _to24Hour()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: height * 0.018),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: AppText(
                  text: 'Confirm',
                  style: appTextStyle(15, FontWeight.w600, Colors.white),
                ),
              ),
            ),
          ),
          SizedBox(height: height * 0.01),
        ],
      ),
    );
  }
}

class _MinutePickerSheet extends StatefulWidget {
  final int initialMinutes;

  const _MinutePickerSheet({required this.initialMinutes});

  @override
  State<_MinutePickerSheet> createState() => _MinutePickerSheetState();
}

class _MinutePickerSheetState extends State<_MinutePickerSheet> {
  late int _selectedMinutes;
  late FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _selectedMinutes = widget.initialMinutes;
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinutes,
    );
  }

  @override
  void dispose() {
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Padding(
            padding: EdgeInsets.only(top: height * 0.015),
            child: Container(
              width: width * 0.1,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.018,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Select Wait Time',
                  style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(
                    Icons.close,
                    color: AppColors.mediumGrey,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.grey.shade200, height: 1),

          // Minute Picker Wheel
          SizedBox(
            height: height * 0.25,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Minutes wheel
                SizedBox(
                  width: width * 0.25,
                  child: ListWheelScrollView.useDelegate(
                    controller: _minuteController,
                    itemExtent: 50,
                    physics: const FixedExtentScrollPhysics(),
                    perspective: 0.005,
                    diameterRatio: 1.5,
                    onSelectedItemChanged: (index) {
                      setState(() => _selectedMinutes = index);
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: 121,
                      builder: (context, index) {
                        final isSelected = index == _selectedMinutes;
                        return Center(
                          child: AppText(
                            text: index.toString(),
                            style: appTextStyle(
                              isSelected ? 22 : 16,
                              isSelected ? FontWeight.w700 : FontWeight.w400,
                              isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.mediumGrey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SizedBox(width: width * 0.02),
                AppText(
                  text: 'min',
                  style: appTextStyle(18, FontWeight.w600, AppColors.primaryTextColor),
                ),
              ],
            ),
          ),

          // Confirm button
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.05,
              vertical: height * 0.02,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _selectedMinutes),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: height * 0.018),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: AppText(
                  text: 'Confirm',
                  style: appTextStyle(15, FontWeight.w600, Colors.white),
                ),
              ),
            ),
          ),
          SizedBox(height: height * 0.01),
        ],
      ),
    );
  }
}