import 'dart:convert';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/reports_screens/day_end_report_screen/controller/day_end_report_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template_model.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

class DayEndReportScreen extends StatefulWidget {
  const DayEndReportScreen({super.key});

  @override
  State<DayEndReportScreen> createState() => _DayEndReportScreenState();
}

class _DayEndReportScreenState extends State<DayEndReportScreen> {
  late NavigationController _navController;
  final ThermalPrintService _thermalPrintService = ThermalPrintService();
  GetStoreDetails? _storeDetails;
  Branch? _branchDetails;

  @override
  void initState() {
    super.initState();
    _navController = context.read<NavigationController>();
    _navController.addListener(_onNavChanged);
    _thermalPrintService.init();
    _fetchStoreDetails();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initScreen();
    });
  }

  @override
  void dispose() {
    _navController.removeListener(_onNavChanged);
    super.dispose();
  }

  Future<void> _fetchStoreDetails() async {
    if (OfflineManager.isOffline) return;
    final controller = Provider.of<CompanySettingsController>(
      context,
      listen: false,
    );
    if (controller.getStoreDetails.isNotEmpty) {
      if (mounted) {
        setState(() {
          _storeDetails = controller.getStoreDetails.first;
        });
      }
      return;
    }
    try {
      final apiProvider = ApiProvider();
      final storeId = await SecureStorage.getStoreId();

      if (storeId != null && storeId.isNotEmpty) {
        final response = await apiProvider.get(
          "/api/StoreSetup/$storeId",
          requiresAuth: true,
        );
        if (mounted && response != null) {
          setState(() {
            _storeDetails = GetStoreDetails.fromJson(
              response is Map<String, dynamic> ? response : Map<String, dynamic>.from(response),
            );
          });
        }
      } else {
        // Fallback to list endpoint
        final response = await apiProvider.get("/api/StoreSetup", requiresAuth: true);
        final jsonString = jsonEncode(response);
        final storeList = getStoreDetailsFromJson(jsonString);
        if (mounted && storeList.isNotEmpty) {
          setState(() {
            _storeDetails = storeList.first;
          });
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  Future<void> _fetchBranchDetails(int branchId) async {
    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Branch", requiresAuth: true);
      final jsonString = jsonEncode(response);
      final branchData = getBranchDetailsFromJson(jsonString);
      if (mounted && branchData.branches != null) {
        final matchingBranch = branchData.branches!.where(
          (b) => b.id == branchId,
        );
        if (matchingBranch.isNotEmpty) {
          setState(() {
            _branchDetails = matchingBranch.first;
          });
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  void _onNavChanged() {
    // When this tab (index 1) becomes active, reset and refetch
    if (_navController.currentIndex == 1 && !_navController.isSubMenuActive()) {
      _initScreen();
    }
  }

  void _initScreen() {
    final controller = context.read<DayEndReportController>();
    controller.resetAll();
    final today = DateTime.now();
    controller.setSelectedDate(today);
    _loadBranchesAndFetch(controller, today);
  }

  Future<void> _loadBranchesAndFetch(
    DayEndReportController controller,
    DateTime date,
  ) async {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    // Auto-select first branch
    if (branchController.branches.isNotEmpty) {
      controller.setSelectedBranch(branchController.branches.first.id);
    }
    // Fetch general settings for closing time check
    final gsController = context.read<GeneralSettingsController>();
    if (gsController.getGeneralSettings.isEmpty) {
      await gsController.fetchGeneralSettings(context: context);
    }
    controller.fetchDayEndReport(
      context: context,
      date: date,
      branchId: controller.selectedBranchId,
    );
  }

  /// Check if current time is past the business day end for the selected branch.
  /// If shopOpeningTime is set (e.g. 9:00), the business day ends at that time the next day.
  /// If not set, the business day ends at midnight (start of next day).
  bool _isAfterClosingTime(int? branchId) {
    final gsController = context.read<GeneralSettingsController>();
    final settings = gsController.getGeneralSettings;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (settings.isEmpty || branchId == null) {
      // No settings: default to midnight boundary — allow only after midnight (i.e., for past days)
      final dayEnd = today.add(const Duration(days: 1));
      return now.isAfter(dayEnd) || now.isAtSameMomentAs(dayEnd);
    }

    final branchSettings = settings.where((s) => s.branchId == branchId).toList();
    if (branchSettings.isEmpty) {
      final dayEnd = today.add(const Duration(days: 1));
      return now.isAfter(dayEnd) || now.isAtSameMomentAs(dayEnd);
    }

    final openingTime = branchSettings.first.shopOpeningTime;
    if (openingTime == null || !openingTime.contains(':')) {
      // No opening time set: midnight to midnight
      final dayEnd = today.add(const Duration(days: 1));
      return now.isAfter(dayEnd) || now.isAtSameMomentAs(dayEnd);
    }

    try {
      final parts = openingTime.split(':');
      final openHour = int.parse(parts[0]);
      final openMinute = int.parse(parts[1]);
      // Business day starts at openTime today, ends at openTime tomorrow
      final dayEnd = DateTime(today.year, today.month, today.day + 1, openHour, openMinute);
      return now.isAfter(dayEnd) || now.isAtSameMomentAs(dayEnd);
    } catch (_) {
      return false; // disallow if parsing fails
    }
  }

  /// Get formatted closing time for the selected branch
  String? _getClosingTimeForBranch(int? branchId) {
    final gsController = context.read<GeneralSettingsController>();
    final settings = gsController.getGeneralSettings;
    if (settings.isEmpty || branchId == null) return null;

    final branchSettings = settings.where((s) => s.branchId == branchId).toList();
    if (branchSettings.isEmpty || branchSettings.first.shopClosingTime == null) {
      return null;
    }

    try {
      final closingTime = branchSettings.first.shopClosingTime!;
      final parts = closingTime.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
      return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
    } catch (_) {
      return null;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final controller = context.read<DayEndReportController>();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: controller.selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlueColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.setSelectedDate(picked);
      controller.fetchDayEndReport(
        context: context,
        date: picked,
        branchId: controller.selectedBranchId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Day End Report',
        showBackButton: true,
        callback: () {
          final navController = context.read<NavigationController>();
          navController.updateIndex(0);
        },
        actions: [
          Consumer<DayEndReportController>(
            builder: (context, controller, child) {
              if (controller.dayEndReport == null) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => _showPrintOptions(context, controller),
                    child: Container(
                      padding: EdgeInsets.all(isTablet ? 10 : width * 0.02),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.print_rounded,
                        size: isTablet ? 22 : height * 0.023,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                  SizedBox(width: isTablet ? 10 : width * 0.02),
                  GestureDetector(
                    onTap: () => controller.exportToExcel(context: context),
                    child: Container(
                      padding: EdgeInsets.all(isTablet ? 10 : width * 0.02),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.download_rounded,
                        size: isTablet ? 22 : height * 0.023,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<DayEndReportController>(
        builder: (context, controller, child) {
          return Column(
            children: [
              // Filters Row
              _buildFiltersRow(context, controller, width, height, isTablet),
              // Content
              Expanded(
                child: controller.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlueColor,
                        ),
                      )
                    : controller.dayEndReport == null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.assignment_outlined,
                                  size: isTablet ? 48 : height * 0.06,
                                  color: AppColors.hintTextColor,
                                ),
                                SizedBox(height: isTablet ? 12 : height * 0.015),
                                AppText(
                                  text: 'No report data available',
                                  style: appTextStyle(
                                    14,
                                    FontWeight.w500,
                                    AppColors.mediumGrey,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _buildReportContent(controller, width, height, isTablet, isLandscape),
              ),
              // Disclaimer & Close Day Button
              if (controller.dayEndReport != null &&
                  !(controller.dayEndReport!.isClosed ?? false))
                _buildCloseDaySection(context, controller, width, height, isTablet),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCloseDaySection(
    BuildContext context,
    DayEndReportController controller,
    double width,
    double height,
    bool isTablet,
  ) {
    // Use API's canCloseDayEnd flag; fallback to local time check
    final canClose = controller.dayEndReport?.canCloseDayEnd ?? _isAfterClosingTime(controller.selectedBranchId);

    // Format the shop opening time from API for display
    final rawOpeningTime = controller.dayEndReport?.shopOpeningTime;
    String? formattedOpeningTime;
    if (rawOpeningTime != null) {
      try {
        final parts = rawOpeningTime.split(':');
        final hour = int.parse(parts[0]);
        final minute = int.parse(parts[1]);
        final period = hour >= 12 ? 'PM' : 'AM';
        final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
        formattedOpeningTime = '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
      } catch (_) {}
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : width * 0.04,
        vertical: isTablet ? 12 : height * 0.012,
      ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Disclaimer banner
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.0),
            ),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.03,
                vertical: height * 0.008,
              ),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline,
                      size: 14,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  SizedBox(width: isTablet ? 8 : width * 0.02),
                  Expanded(
                    child: Text(
                      formattedOpeningTime != null
                          ? 'Shop opening time: $formattedOpeningTime. Business day ends at next day opening. To change, go to General Settings.'
                          : 'No opening time set. Default: midnight to midnight. To change, go to General Settings.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: isTablet ? 10 : height * 0.01),
          // Close Day Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (controller.isClosing || !canClose)
                  ? null
                  : () => _showCloseDayBottomSheet(context, controller),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.redColor,
                foregroundColor: AppColors.whiteColor,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.grey.shade500,
                padding: EdgeInsets.symmetric(vertical: isTablet ? 16 : height * 0.018),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: isTablet ? 22 : height * 0.025),
                  SizedBox(width: isTablet ? 8 : width * 0.02),
                  AppText(
                    text: 'Close Day',
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      (controller.isClosing || !canClose)
                          ? Colors.grey.shade500
                          : AppColors.whiteColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Show message if closing not allowed yet
          if (!canClose)
            Padding(
              padding: EdgeInsets.only(top: isTablet ? 8 : height * 0.008),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.schedule,
                    size: isTablet ? 16 : height * 0.016,
                    color: AppColors.redColor,
                  ),
                  SizedBox(width: isTablet ? 6 : width * 0.01),
                  Flexible(
                    child: AppText(
                      text: formattedOpeningTime != null
                          ? 'Day can be closed only after $formattedOpeningTime (next day opening)'
                          : 'Day can be closed only after 12:00 AM (midnight)',
                      style: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.redColor,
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

  void _showCloseDayBottomSheet(
    BuildContext context,
    DayEndReportController controller,
  ) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;

    final amountController = TextEditingController(
      text: controller.nextDayOpeningBalance?.toString() ?? '',
    );
    final notesController = TextEditingController(
      text: controller.closingNotes ?? '',
    );
    final ledgerSearchController = TextEditingController(
      text: controller.selectedLedgerName ?? '',
    );

    // Fetch ledgers if not loaded, then filter by branch
    if (controller.ledgers.isEmpty) {
      controller.fetchLedgers(context: context);
    } else {
      controller.searchLedgers('');
    }
    ledgerSearchController.text = controller.selectedLedgerName ?? '';

    if (isTablet) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          bool submitted = false;
          return ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<DayEndReportController>(
              builder: (ctx, ctrl, child) {
                return StatefulBuilder(
                  builder: (stfCtx, stfSetState) {
                    return Dialog(
                      backgroundColor: AppColors.whiteColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Container(
                        width: 500,
                        constraints: BoxConstraints(maxHeight: height * 0.85),
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: _buildCloseDayFormContent(
                              ctrl: ctrl,
                              popContext: dialogContext,
                              amountController: amountController,
                              notesController: notesController,
                              ledgerSearchController: ledgerSearchController,
                              width: width,
                              height: height,
                              isTablet: true,
                              submitted: submitted,
                              onSubmittedChanged: (val) => stfSetState(() => submitted = val),
                              showHandleBar: false,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (bottomSheetContext) {
          bool submitted = false;
          return ChangeNotifierProvider.value(
            value: controller,
            child: Consumer<DayEndReportController>(
              builder: (ctx, ctrl, child) {
                return StatefulBuilder(
                  builder: (stfCtx, stfSetState) {
                    return Container(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(width * 0.05),
                        child: _buildCloseDayFormContent(
                          ctrl: ctrl,
                          popContext: bottomSheetContext,
                          amountController: amountController,
                          notesController: notesController,
                          ledgerSearchController: ledgerSearchController,
                          width: width,
                          height: height,
                          isTablet: false,
                          submitted: submitted,
                          onSubmittedChanged: (val) => stfSetState(() => submitted = val),
                          showHandleBar: true,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      );
    }
  }

  Widget _buildCloseDayFormContent({
    required DayEndReportController ctrl,
    required BuildContext popContext,
    required TextEditingController amountController,
    required TextEditingController notesController,
    required TextEditingController ledgerSearchController,
    required double width,
    required double height,
    required bool isTablet,
    required bool submitted,
    required Function(bool) onSubmittedChanged,
    required bool showHandleBar,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHandleBar) ...[
          Center(
            child: Container(
              width: width * 0.1,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          SizedBox(height: height * 0.02),
        ],

        // Title
        Row(
          children: [
            Icon(
              Icons.lock_outline,
              color: AppColors.redColor,
              size: isTablet ? 24 : height * 0.028,
            ),
            SizedBox(width: isTablet ? 10 : width * 0.02),
            AppText(
              text: 'Close Day End',
              style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 4 : height * 0.005),
        AppText(
          text: ctrl.selectedDate != null
              ? 'Closing for ${DateFormat('dd MMM yyyy').format(ctrl.selectedDate!)}'
              : 'Closing day end',
          style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
        ),
        SizedBox(height: isTablet ? 20 : height * 0.025),

        // Transfer Ledger Search
        RichText(
          text: TextSpan(
            children: [
              TextSpan(text: 'Transfer Ledger ', style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor)),
              TextSpan(text: '*', style: appTextStyle(13, FontWeight.w600, Colors.red)),
            ],
          ),
        ),
        SizedBox(height: isTablet ? 8 : height * 0.008),
        TextField(
          controller: ledgerSearchController,
          decoration: InputDecoration(
            hintText: 'Search ledger...',
            hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
            prefixIcon: Icon(Icons.search, size: isTablet ? 20 : height * 0.022, color: AppColors.mediumGrey),
            suffixIcon: ctrl.transferLedgerId != null
                ? GestureDetector(
                    onTap: () {
                      ledgerSearchController.clear();
                      ctrl.setTransferLedger(null, ledgerName: null);
                      ctrl.searchLedgers('');
                    },
                    child: Icon(Icons.close, size: isTablet ? 20 : height * 0.022, color: AppColors.mediumGrey),
                  )
                : null,
            filled: true,
            fillColor: AppColors.fieldColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: ctrl.transferLedgerId != null ? AppColors.primaryBlueColor : AppColors.borderColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primaryBlueColor),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14 : width * 0.03,
              vertical: isTablet ? 14 : height * 0.016,
            ),
          ),
          style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
          onChanged: (value) {
            ctrl.searchLedgers(value);
            if (value != ctrl.selectedLedgerName) {
              ctrl.setTransferLedger(null, ledgerName: null);
            }
          },
        ),
        // Ledger suggestions list
        if (ledgerSearchController.text.isNotEmpty && ctrl.transferLedgerId == null)
          Container(
            constraints: BoxConstraints(maxHeight: height * 0.18),
            margin: EdgeInsets.only(top: isTablet ? 4 : height * 0.005),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderColor),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: ctrl.filteredLedgers.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(isTablet ? 16 : width * 0.04),
                    child: Center(
                      child: AppText(text: 'No ledgers found', style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey)),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.symmetric(vertical: isTablet ? 4 : height * 0.005),
                    itemCount: ctrl.filteredLedgers.length,
                    separatorBuilder: (_, __) => Divider(color: Colors.grey.shade100, height: 1),
                    itemBuilder: (context, index) {
                      final ledger = ctrl.filteredLedgers[index];
                      return InkWell(
                        onTap: () {
                          ledgerSearchController.text = ledger.title ?? '';
                          ctrl.setTransferLedger(ledger.id, ledgerName: ledger.title);
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 16 : width * 0.04,
                            vertical: isTablet ? 10 : height * 0.012,
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.account_balance, size: isTablet ? 18 : height * 0.02, color: AppColors.primaryBlueColor),
                              SizedBox(width: isTablet ? 10 : width * 0.025),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppText(text: ledger.title ?? '', style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor)),
                                    if (ledger.accountGroupName != null)
                                      AppText(text: ledger.accountGroupName!, style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        if (submitted && ctrl.transferLedgerId == null)
          Padding(
            padding: EdgeInsets.only(top: isTablet ? 4 : height * 0.005),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 14, color: Colors.red),
                SizedBox(width: 4),
                AppText(text: 'Please select a transfer ledger', style: appTextStyle(11, FontWeight.w500, Colors.red)),
              ],
            ),
          ),
        SizedBox(height: isTablet ? 16 : height * 0.02),

        // Next Day Opening Balance
        RichText(
          text: TextSpan(
            children: [
              TextSpan(text: 'Next Day Opening Balance ', style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor)),
              TextSpan(text: '*', style: appTextStyle(13, FontWeight.w600, Colors.red)),
            ],
          ),
        ),
        SizedBox(height: isTablet ? 8 : height * 0.008),
        TextField(
          controller: amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: 'Enter amount',
            hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
            prefixText: '₹ ',
            prefixStyle: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
            filled: true,
            fillColor: AppColors.fieldColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primaryBlueColor)),
            contentPadding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14 : width * 0.03,
              vertical: isTablet ? 14 : height * 0.016,
            ),
          ),
          style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
          onChanged: (value) {
            final parsed = num.tryParse(value);
            ctrl.setNextDayOpeningBalance(parsed);
          },
        ),
        if (submitted && (ctrl.nextDayOpeningBalance == null || ctrl.nextDayOpeningBalance == 0))
          Padding(
            padding: EdgeInsets.only(top: isTablet ? 4 : height * 0.005),
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 14, color: Colors.red),
                SizedBox(width: 4),
                AppText(text: 'Please enter next day opening balance', style: appTextStyle(11, FontWeight.w500, Colors.red)),
              ],
            ),
          ),
        SizedBox(height: isTablet ? 16 : height * 0.02),

        // Transfer to Ledger Amount (auto-calculated)
        AppText(text: 'Transfer to Ledger Amount', style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor)),
        SizedBox(height: isTablet ? 8 : height * 0.008),
        Builder(
          builder: (context) {
            final netCash = ctrl.dayEndReport?.cashFlowSummary?.netCashOnHand ?? 0;
            final opening = ctrl.nextDayOpeningBalance ?? 0;
            final transferAmount = (netCash is num ? netCash : 0) - opening;
            final isNegative = transferAmount < 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 14 : width * 0.03,
                    vertical: isTablet ? 14 : height * 0.016,
                  ),
                  decoration: BoxDecoration(
                    color: isNegative ? Colors.red.withOpacity(0.06) : AppColors.primaryBlueColor.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isNegative ? Colors.red.withOpacity(0.3) : AppColors.primaryBlueColor.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      AppText(text: '₹ ', style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor)),
                      Expanded(
                        child: AppText(
                          text: transferAmount.toStringAsFixed(2),
                          style: appTextStyle(14, FontWeight.w600, isNegative ? Colors.red : AppColors.primaryBlueColor),
                        ),
                      ),
                      Icon(Icons.account_balance, size: isTablet ? 18 : height * 0.02, color: isNegative ? Colors.red : AppColors.primaryBlueColor),
                    ],
                  ),
                ),
                if (isNegative)
                  Padding(
                    padding: EdgeInsets.only(top: isTablet ? 4 : height * 0.005),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange),
                        SizedBox(width: 4),
                        Expanded(
                          child: AppText(
                            text: 'Transfer amount is negative. You may reduce the opening balance if needed.',
                            style: appTextStyle(11, FontWeight.w500, Colors.orange),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: isTablet ? 16 : height * 0.02),

        // Notes
        AppText(text: 'Notes', style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor)),
        SizedBox(height: isTablet ? 8 : height * 0.008),
        TextField(
          controller: notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Add notes (optional)',
            hintStyle: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
            filled: true,
            fillColor: AppColors.fieldColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColors.borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primaryBlueColor)),
            contentPadding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14 : width * 0.03,
              vertical: isTablet ? 14 : height * 0.016,
            ),
          ),
          style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
          onChanged: (value) {
            ctrl.setClosingNotes(value);
          },
        ),
        SizedBox(height: isTablet ? 24 : height * 0.03),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  ctrl.clearClosingForm();
                  Navigator.pop(popContext);
                },
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: isTablet ? 14 : height * 0.016),
                  side: BorderSide(color: AppColors.borderColor),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: AppText(text: 'Cancel', style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor)),
              ),
            ),
            SizedBox(width: isTablet ? 12 : width * 0.03),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: ctrl.isClosing
                    ? null
                    : () async {
                        onSubmittedChanged(true);
                        if (ctrl.transferLedgerId == null ||
                            ctrl.nextDayOpeningBalance == null ||
                            ctrl.nextDayOpeningBalance == 0) {
                          return;
                        }
                        final success = await ctrl.closeDayEnd(context: context);
                        if (popContext.mounted) {
                          Navigator.pop(popContext);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.redColor,
                  foregroundColor: AppColors.whiteColor,
                  padding: EdgeInsets.symmetric(vertical: isTablet ? 14 : height * 0.016),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: ctrl.isClosing
                    ? SizedBox(
                        height: isTablet ? 20 : height * 0.022,
                        width: isTablet ? 20 : height * 0.022,
                        child: const CircularProgressIndicator(color: AppColors.whiteColor, strokeWidth: 2),
                      )
                    : AppText(text: 'Confirm Close', style: appTextStyle(14, FontWeight.w600, AppColors.whiteColor)),
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 8 : height * 0.01),
      ],
    );
  }

  Widget _buildFiltersRow(
    BuildContext context,
    DayEndReportController controller,
    double width,
    double height,
    bool isTablet,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : width * 0.04,
        vertical: isTablet ? 12 : height * 0.012,
      ),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Date chip
          Expanded(
            child: GestureDetector(
              onTap: () => _selectDate(context),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.03,
                  vertical: height * 0.016,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: isTablet ? 18 : height * 0.018,
                      color: AppColors.primaryBlueColor,
                    ),
                    SizedBox(width: isTablet ? 8 : width * 0.02),
                    Expanded(
                      child: AppText(
                        text: controller.selectedDate != null
                            ? DateFormat('dd MMM yyyy')
                                .format(controller.selectedDate!)
                            : 'Select Date',
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: isTablet ? 16 : width * 0.03),
          // Branch dropdown
          Expanded(
            child: Consumer<BranchController>(
              builder: (context, branchController, child) {
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 12 : width * 0.03,
                    vertical: isTablet ? 2 : height * 0.002,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.fieldColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      isExpanded: true,
                      value: controller.selectedBranchId,
                      hint: AppText(
                        text: 'All Branches',
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        size: height * 0.025,
                        color: AppColors.mediumGrey,
                      ),
                      items: [
                        ...branchController.branches.map(
                          (GetBranchResponseModel branch) {
                            return DropdownMenuItem<int?>(
                              value: branch.id,
                              child: AppText(
                                text: branch.branchName ?? '',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w400,
                                  AppColors.primaryTextColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      onChanged: (value) {
                        controller.setSelectedBranch(value);
                        controller.fetchDayEndReport(
                          context: context,
                          date: controller.selectedDate,
                          branchId: value,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportContent(
    DayEndReportController controller,
    double width,
    double height,
    bool isTablet,
    bool isLandscape,
  ) {
    final report = controller.dayEndReport!;

    if (isTablet && isLandscape) {
      // Two-column layout: Sales Summary left, Cash Flow right
      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status card full width
            _buildStatusCard(controller, report, width, height),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: Sales Summary
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Sales Summary', Icons.point_of_sale, width, height),
                      const SizedBox(height: 10),
                      _buildSalesSummaryCard(controller, report.salesSummary, width, height),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                // Right: Cash Flow Summary
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('Cash Flow Summary', Icons.account_balance_wallet, width, height),
                      const SizedBox(height: 10),
                      _buildCashFlowSummaryCard(controller, report.cashFlowSummary, width, height),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isTablet ? 24 : width * 0.04,
        vertical: isTablet ? 20 : width * 0.04,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Report Status Card
          _buildStatusCard(controller, report, width, height),
          SizedBox(height: isTablet ? 16 : height * 0.02),

          // Sales Summary Section
          _buildSectionTitle('Sales Summary', Icons.point_of_sale, width, height),
          SizedBox(height: isTablet ? 10 : height * 0.01),
          _buildSalesSummaryCard(controller, report.salesSummary, width, height),
          SizedBox(height: isTablet ? 16 : height * 0.02),

          // Cash Flow Summary Section
          _buildSectionTitle('Cash Flow Summary', Icons.account_balance_wallet, width, height),
          SizedBox(height: isTablet ? 10 : height * 0.01),
          _buildCashFlowSummaryCard(controller, report.cashFlowSummary, width, height),
          SizedBox(height: isTablet ? 16 : height * 0.02),
        ],
      ),
    );
  }

  Widget _buildStatusCard(
    DayEndReportController controller,
    dynamic report,
    double width,
    double height,
  ) {
    final isClosed = report.isClosed ?? false;
    final reportDate = report.reportDate != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(report.reportDate!))
        : 'N/A';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.035,
        vertical: height * 0.01,
      ),
      decoration: BoxDecoration(
        color: isClosed
            ? AppColors.green.withOpacity(0.08)
            : AppColors.yellow.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isClosed
              ? AppColors.green.withOpacity(0.25)
              : AppColors.yellow.withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isClosed ? Icons.check_circle : Icons.schedule,
            color: isClosed ? AppColors.green : AppColors.yellow,
            size: height * 0.024,
          ),
          SizedBox(width: width * 0.025),
          AppText(
            text: reportDate,
            style: appTextStyle(
              13,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          const Spacer(),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.025,
              vertical: height * 0.004,
            ),
            decoration: BoxDecoration(
              color: isClosed
                  ? AppColors.green.withOpacity(0.15)
                  : AppColors.yellow.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: AppText(
              text: isClosed ? 'Closed' : 'Open',
              style: appTextStyle(
                11,
                FontWeight.w600,
                isClosed ? AppColors.green : AppColors.yellow,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, double width, double height) {
    return Row(
      children: [
        Icon(icon, size: height * 0.022, color: AppColors.primaryBlueColor),
        SizedBox(width: width * 0.02),
        AppText(
          text: title,
          style: appTextStyle(
            15,
            FontWeight.w600,
            AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSalesSummaryCard(
    DayEndReportController controller,
    dynamic salesSummary,
    double width,
    double height,
  ) {
    if (salesSummary == null) {
      return _buildEmptyCard('No sales data', width, height);
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSummaryRow('Total Sales', controller.formatCurrency(salesSummary.totalSales), width, height),
          _buildDivider(),
          _buildSummaryRow('Total Return', controller.formatCurrency(salesSummary.totalReturn), width, height, valueColor: AppColors.redColor),
          _buildDivider(),
          _buildSummaryRow('Total Charges', controller.formatCurrency(salesSummary.totalCharges), width, height),
          _buildDivider(),
          _buildSummaryRow('Total Discount', controller.formatCurrency(salesSummary.totalDiscount), width, height, valueColor: AppColors.redColor),
          _buildDivider(),
          _buildSummaryRow('Total Tax', controller.formatCurrency(salesSummary.totalTaxAmount), width, height),
          _buildDivider(),
          _buildSummaryRow('Round Off', controller.formatCurrency(salesSummary.totalRoundOff), width, height),
          _buildDivider(),
          _buildSummaryRow(
            'Net Sales',
            controller.formatCurrency(salesSummary.netSales),
            width,
            height,
            isBold: true,
            valueColor: AppColors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildCashFlowSummaryCard(
    DayEndReportController controller,
    dynamic cashFlowSummary,
    double width,
    double height,
  ) {
    if (cashFlowSummary == null) {
      return _buildEmptyCard('No cash flow data', width, height);
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Opening Cash
          _buildSummaryRow('Opening Cash', controller.formatCurrency(cashFlowSummary.openingCash), width, height, isBold: true),
          _buildSectionDivider('Sales', width, height),
          _buildSummaryRow('Cash Sales', controller.formatCurrency(cashFlowSummary.salesInCash), width, height),
          _buildDivider(),
          _buildSummaryRow('Credit Sales', controller.formatCurrency(cashFlowSummary.salesInCredit), width, height),
          _buildDivider(),
          _buildSummaryRow('Card Sales', controller.formatCurrency(cashFlowSummary.salesInCard), width, height),
          _buildDivider(),
          _buildSummaryRow('UPI Sales', controller.formatCurrency(cashFlowSummary.salesInUpi), width, height),
          _buildSectionDivider('Sales Returns', width, height),
          _buildSummaryRow('Return (Cash)', controller.formatCurrency(cashFlowSummary.salesReturnCash), width, height, valueColor: AppColors.redColor),
          _buildDivider(),
          _buildSummaryRow('Return (Card)', controller.formatCurrency(cashFlowSummary.salesReturnCard), width, height, valueColor: AppColors.redColor),
          _buildDivider(),
          _buildSummaryRow('Return (Credit Note)', controller.formatCurrency(cashFlowSummary.salesReturnCreditNote), width, height, valueColor: AppColors.redColor),
          _buildSectionDivider('Sales Order Advance', width, height),
          _buildSummaryRow('Advance (Cash)', controller.formatCurrency(cashFlowSummary.salesOrderAdvanceCash), width, height),
          _buildDivider(),
          _buildSummaryRow('Advance (Card)', controller.formatCurrency(cashFlowSummary.salesOrderAdvanceCard), width, height),
          _buildSectionDivider('Purchase', width, height),
          _buildSummaryRow('Purchase (Cash)', controller.formatCurrency(cashFlowSummary.purchaseCash), width, height, valueColor: AppColors.redColor),
          _buildDivider(),
          _buildSummaryRow('Purchase (Credit)', controller.formatCurrency(cashFlowSummary.purchaseCredit), width, height),
          _buildDivider(),
          _buildSummaryRow('Return (Cash)', controller.formatCurrency(cashFlowSummary.purchaseReturnCash), width, height),
          _buildDivider(),
          _buildSummaryRow('Return (Credit)', controller.formatCurrency(cashFlowSummary.purchaseReturnCredit), width, height),
          _buildSectionDivider('Vouchers', width, height),
          _buildSummaryRow('Receipt (Cash)', controller.formatCurrency(cashFlowSummary.receiptInCash), width, height),
          _buildDivider(),
          _buildSummaryRow('Payment (Cash)', controller.formatCurrency(cashFlowSummary.paymentInCash), width, height, valueColor: AppColors.redColor),
          Padding(
            padding: EdgeInsets.symmetric(vertical: height * 0.01),
            child: Divider(color: AppColors.primaryBlueColor.withOpacity(0.3), thickness: 1.5),
          ),
          _buildSummaryRow(
            'Net Cash on Hand',
            controller.formatCurrency(cashFlowSummary.netCashOnHand),
            width,
            height,
            isBold: true,
            valueColor: AppColors.primaryBlueColor,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value,
    double width,
    double height, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.006),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            text: label,
            style: appTextStyle(
              isBold ? 14 : 13,
              isBold ? FontWeight.w600 : FontWeight.w400,
              AppColors.primaryTextColor,
            ),
          ),
          AppText(
            text: value,
            style: appTextStyle(
              isBold ? 14 : 13,
              isBold ? FontWeight.w700 : FontWeight.w500,
              valueColor ?? AppColors.primaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(color: Colors.grey.shade100, height: 1);
  }

  Widget _buildSectionDivider(String title, double width, double height) {
    return Padding(
      padding: EdgeInsets.only(top: height * 0.012, bottom: height * 0.006),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey.shade300, height: 1),
          SizedBox(height: height * 0.008),
          AppText(
            text: title,
            style: appTextStyle(
              12,
              FontWeight.w600,
              AppColors.mediumGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String message, double width, double height) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(width * 0.06),
      decoration: BoxDecoration(
        color: AppColors.fieldColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Center(
        child: AppText(
          text: message,
          style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
        ),
      ),
    );
  }

  // ============================================================
  // PRINT FUNCTIONALITY
  // ============================================================

  /// Build DayEndReportPrintData from current report data
  DayEndReportPrintData _buildPrintData(DayEndReportController controller) {
    final report = controller.dayEndReport!;
    final sales = report.salesSummary;
    final cf = report.cashFlowSummary;
    final reportDate = report.reportDate != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(report.reportDate!))
        : 'N/A';

    // Get branch name
    String? branchName;
    if (controller.selectedBranchId != null) {
      final branchController = context.read<BranchController>();
      final branch = branchController.branches
          .where((b) => b.id == controller.selectedBranchId)
          .toList();
      if (branch.isNotEmpty) {
        branchName = branch.first.branchName;
      }
    }

    // Build store address from branch details
    String? storeAddress;
    if (_branchDetails != null) {
      final parts = <String>[];
      if (_branchDetails!.address != null && _branchDetails!.address!.isNotEmpty) {
        parts.add(_branchDetails!.address!);
      }
      if (_branchDetails!.city != null && _branchDetails!.city!.isNotEmpty) {
        parts.add(_branchDetails!.city!);
      }
      if (_branchDetails!.state != null && _branchDetails!.state!.isNotEmpty) {
        parts.add(_branchDetails!.state!);
      }
      if (_branchDetails!.pincode != null && _branchDetails!.pincode!.isNotEmpty) {
        parts.add(_branchDetails!.pincode!);
      }
      storeAddress = parts.join(', ');
    }

    return DayEndReportPrintData(
      storeName: _storeDetails?.storeName,
      storeAddress: storeAddress,
      storePhone: _storeDetails?.phone,
      storeEmail: _storeDetails?.email,
      storeGstin: _storeDetails?.gstin,
      reportDate: reportDate,
      isClosed: report.isClosed ?? false,
      branchName: branchName,
      salesRows: [
        ReportPrintRow(label: 'Total Sales', value: controller.formatCurrency(sales?.totalSales)),
        ReportPrintRow(label: 'Total Return', value: controller.formatCurrency(sales?.totalReturn)),
        ReportPrintRow(label: 'Total Charges', value: controller.formatCurrency(sales?.totalCharges)),
        ReportPrintRow(label: 'Total Discount', value: controller.formatCurrency(sales?.totalDiscount)),
        ReportPrintRow(label: 'Total Tax', value: controller.formatCurrency(sales?.totalTaxAmount)),
        ReportPrintRow(label: 'Round Off', value: controller.formatCurrency(sales?.totalRoundOff)),
        ReportPrintRow(label: 'Net Sales', value: controller.formatCurrency(sales?.netSales), isBold: true),
      ],
      cashFlowSections: [
        ReportPrintSection(title: 'Opening', rows: [
          ReportPrintRow(label: 'Opening Cash', value: controller.formatCurrency(cf?.openingCash), isBold: true),
        ]),
        ReportPrintSection(title: 'Sales', rows: [
          ReportPrintRow(label: 'Cash Sales', value: controller.formatCurrency(cf?.salesInCash)),
          ReportPrintRow(label: 'Credit Sales', value: controller.formatCurrency(cf?.salesInCredit)),
          ReportPrintRow(label: 'Card Sales', value: controller.formatCurrency(cf?.salesInCard)),
          ReportPrintRow(label: 'UPI Sales', value: controller.formatCurrency(cf?.salesInUpi)),
        ]),
        ReportPrintSection(title: 'Sales Returns', rows: [
          ReportPrintRow(label: 'Return (Cash)', value: controller.formatCurrency(cf?.salesReturnCash)),
          ReportPrintRow(label: 'Return (Card)', value: controller.formatCurrency(cf?.salesReturnCard)),
          ReportPrintRow(label: 'Return (Cr Note)', value: controller.formatCurrency(cf?.salesReturnCreditNote)),
        ]),
        ReportPrintSection(title: 'Sales Order Advance', rows: [
          ReportPrintRow(label: 'Advance (Cash)', value: controller.formatCurrency(cf?.salesOrderAdvanceCash)),
          ReportPrintRow(label: 'Advance (Card)', value: controller.formatCurrency(cf?.salesOrderAdvanceCard)),
        ]),
        ReportPrintSection(title: 'Purchase', rows: [
          ReportPrintRow(label: 'Purchase (Cash)', value: controller.formatCurrency(cf?.purchaseCash)),
          ReportPrintRow(label: 'Purchase (Credit)', value: controller.formatCurrency(cf?.purchaseCredit)),
          ReportPrintRow(label: 'Return (Cash)', value: controller.formatCurrency(cf?.purchaseReturnCash)),
          ReportPrintRow(label: 'Return (Credit)', value: controller.formatCurrency(cf?.purchaseReturnCredit)),
        ]),
        ReportPrintSection(title: 'Vouchers', rows: [
          ReportPrintRow(label: 'Receipt (Cash)', value: controller.formatCurrency(cf?.receiptInCash)),
          ReportPrintRow(label: 'Payment (Cash)', value: controller.formatCurrency(cf?.paymentInCash)),
        ]),
      ],
      netCashOnHand: controller.formatCurrency(cf?.netCashOnHand),
      printTimestamp: DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
    );
  }

  /// Show print options bottom sheet / dialog
  Future<void> _showPrintOptions(BuildContext context, DayEndReportController controller) async {
    // Ensure store and branch details are loaded before showing print options
    if (_storeDetails == null) {
      await _fetchStoreDetails();
    }
    if (_branchDetails == null && controller.selectedBranchId != null) {
      await _fetchBranchDetails(controller.selectedBranchId!);
    }

    if (!mounted) return;

    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (isTablet) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: 420,
            child: _buildPrintOptionsSheet(controller),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => _buildPrintOptionsSheet(controller),
      );
    }
  }

  Widget _buildPrintOptionsSheet(DayEndReportController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          AppText(
            text: 'Print Options',
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 16),
          // Preview Thermal Receipt
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.visibility_outlined,
                color: Colors.orange,
              ),
            ),
            title: AppText(
              text: 'Preview Thermal Receipt',
              style: appTextStyle(
                16,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            subtitle: AppText(
              text: 'View the actual print layout',
              style: appTextStyle(
                12,
                FontWeight.w400,
                AppColors.mediumGrey,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              _previewThermalReport(controller);
            },
          ),
          const Divider(),
          // Thermal Receipt
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.receipt_long,
                color: AppColors.primaryBlueColor,
              ),
            ),
            title: AppText(
              text: 'Thermal Receipt',
              style: appTextStyle(
                16,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            subtitle: AppText(
              text: 'Print using Bluetooth thermal printer',
              style: appTextStyle(
                12,
                FontWeight.w400,
                AppColors.mediumGrey,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              _printThermalReport(controller);
            },
          ),
          const Divider(),
          // PDF Print
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.picture_as_pdf, color: Colors.green),
            ),
            title: AppText(
              text: 'PDF Report',
              style: appTextStyle(
                16,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            subtitle: AppText(
              text: 'Print A4 size PDF document',
              style: appTextStyle(
                12,
                FontWeight.w400,
                AppColors.mediumGrey,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pop(context);
              _printPdfReport(controller);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// Print thermal report
  Future<void> _printThermalReport(DayEndReportController controller) async {
    if (controller.dayEndReport == null) return;

    if (!_thermalPrintService.isConnected) {
      _showPrinterNotConnectedDialog();
      return;
    }

    // Ensure details are loaded
    if (_storeDetails == null) await _fetchStoreDetails();
    if (_branchDetails == null && controller.selectedBranchId != null) {
      await _fetchBranchDetails(controller.selectedBranchId!);
    }

    final printData = _buildPrintData(controller);

    _showLoadingDialog('Printing report...');

    try {
      final result = await _thermalPrintService.printDayEndReport(
        reportData: printData,
      );

      if (mounted) Navigator.of(context).pop();

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Report printed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Print failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error printing: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Preview thermal report
  Future<void> _previewThermalReport(DayEndReportController controller) async {
    if (controller.dayEndReport == null) return;

    _showLoadingDialog('Loading preview...');

    try {
      // Ensure details are loaded
      if (_storeDetails == null) await _fetchStoreDetails();
      if (_branchDetails == null && controller.selectedBranchId != null) {
        await _fetchBranchDetails(controller.selectedBranchId!);
      }

      final printData = _buildPrintData(controller);
      final preview = _thermalPrintService.generateDayEndReportPreview(
        reportData: printData,
      );

      if (mounted) Navigator.of(context).pop();

      _showThermalPreviewDialog(preview);
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating preview: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Show thermal receipt preview dialog
  void _showThermalPreviewDialog(ThermalReceiptPreview preview) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: screenWidth * 0.95,
          height: screenHeight * 0.85,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    text: 'Receipt Preview',
                    style: appTextStyle(
                      16,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              // Preview content
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Body
                        Text(
                          preview.bodyText,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: preview.paperSize == ReceiptPaperSize.mm80 ? 10 : 9,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Grand Total (larger)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: Colors.grey.shade400),
                              bottom: BorderSide(color: Colors.grey.shade400),
                            ),
                          ),
                          child: Text(
                            preview.grandTotalText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        // Footer
                        Text(
                          preview.footerText,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: preview.paperSize == ReceiptPaperSize.mm80 ? 10 : 9,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Print button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    final controller = context.read<DayEndReportController>();
                    _printThermalReport(controller);
                  },
                  icon: const Icon(Icons.print, color: Colors.white),
                  label: AppText(
                    text: 'Print Now',
                    style: appTextStyle(14, FontWeight.w600, AppColors.whiteColor),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Print PDF report
  Future<void> _printPdfReport(DayEndReportController controller) async {
    if (controller.dayEndReport == null) return;

    // Ensure details are loaded
    if (_storeDetails == null) await _fetchStoreDetails();
    if (_branchDetails == null && controller.selectedBranchId != null) {
      await _fetchBranchDetails(controller.selectedBranchId!);
    }

    try {
      final pdf = _generatePdfDocument(controller);
      await Printing.layoutPdf(onLayout: (format) async => pdf.save());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Generate PDF document for Day End Report
  pw.Document _generatePdfDocument(DayEndReportController controller) {
    final pdf = pw.Document();
    final report = controller.dayEndReport!;
    final sales = report.salesSummary;
    final cf = report.cashFlowSummary;
    final reportDate = report.reportDate != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(report.reportDate!))
        : 'N/A';
    final isClosed = report.isClosed ?? false;

    // Get branch name
    String? branchName;
    if (controller.selectedBranchId != null) {
      final branchController = context.read<BranchController>();
      final branch = branchController.branches
          .where((b) => b.id == controller.selectedBranchId)
          .toList();
      if (branch.isNotEmpty) {
        branchName = branch.first.branchName;
      }
    }

    final storeName = _storeDetails?.storeName ?? 'Store';
    final storeAddress = _branchDetails != null
        ? [
            _branchDetails!.address,
            _branchDetails!.city,
            _branchDetails!.state,
            _branchDetails!.pincode,
          ].where((s) => s != null && s.isNotEmpty).join(', ')
        : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pwContext) => [
          // Header
          pw.Center(
            child: pw.Text(
              storeName,
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
            ),
          ),
          if (storeAddress != null && storeAddress.isNotEmpty)
            pw.Center(
              child: pw.Text(
                storeAddress,
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                textAlign: pw.TextAlign.center,
              ),
            ),
          if (_storeDetails?.phone != null)
            pw.Center(
              child: pw.Text(
                'Tel: ${_storeDetails!.phone}',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ),
          if (_storeDetails?.email != null)
            pw.Center(
              child: pw.Text(
                _storeDetails!.email!,
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ),
          if (_storeDetails?.gstin != null && _storeDetails!.gstin!.isNotEmpty)
            pw.Center(
              child: pw.Text(
                'GSTIN: ${_storeDetails!.gstin}',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
              ),
            ),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.Text(
              'Day End Report',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800),
            ),
          ),
          pw.SizedBox(height: 12),

          // Report Info
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Date: $reportDate', style: pw.TextStyle(fontSize: 11)),
              pw.Text('Status: ${isClosed ? "Closed" : "Open"}',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: isClosed ? PdfColors.green700 : PdfColors.orange700,
                  )),
            ],
          ),
          if (branchName != null)
            pw.Text('Branch: $branchName', style: pw.TextStyle(fontSize: 11)),
          pw.SizedBox(height: 16),
          pw.Divider(color: PdfColors.blue800, thickness: 1.5),
          pw.SizedBox(height: 8),

          // Sales Summary
          pw.Text('Sales Summary',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
          pw.SizedBox(height: 8),
          _pdfSummaryTable([
            ['Total Sales', controller.formatCurrency(sales?.totalSales)],
            ['Total Return', controller.formatCurrency(sales?.totalReturn)],
            ['Total Charges', controller.formatCurrency(sales?.totalCharges)],
            ['Total Discount', controller.formatCurrency(sales?.totalDiscount)],
            ['Total Tax', controller.formatCurrency(sales?.totalTaxAmount)],
            ['Round Off', controller.formatCurrency(sales?.totalRoundOff)],
            ['Net Sales', controller.formatCurrency(sales?.netSales)],
          ], boldLast: true),
          pw.SizedBox(height: 16),
          pw.Divider(color: PdfColors.blue800, thickness: 1.5),
          pw.SizedBox(height: 8),

          // Cash Flow Summary
          pw.Text('Cash Flow Summary',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
          pw.SizedBox(height: 8),

          _pdfSubSection('Opening Cash', [
            ['Opening Cash', controller.formatCurrency(cf?.openingCash)],
          ], boldAll: true),

          _pdfSubSection('Sales', [
            ['Cash Sales', controller.formatCurrency(cf?.salesInCash)],
            ['Credit Sales', controller.formatCurrency(cf?.salesInCredit)],
            ['Card Sales', controller.formatCurrency(cf?.salesInCard)],
            ['UPI Sales', controller.formatCurrency(cf?.salesInUpi)],
          ]),

          _pdfSubSection('Sales Returns', [
            ['Return (Cash)', controller.formatCurrency(cf?.salesReturnCash)],
            ['Return (Card)', controller.formatCurrency(cf?.salesReturnCard)],
            ['Return (Credit Note)', controller.formatCurrency(cf?.salesReturnCreditNote)],
          ]),

          _pdfSubSection('Sales Order Advance', [
            ['Advance (Cash)', controller.formatCurrency(cf?.salesOrderAdvanceCash)],
            ['Advance (Card)', controller.formatCurrency(cf?.salesOrderAdvanceCard)],
          ]),

          _pdfSubSection('Purchase', [
            ['Purchase (Cash)', controller.formatCurrency(cf?.purchaseCash)],
            ['Purchase (Credit)', controller.formatCurrency(cf?.purchaseCredit)],
            ['Return (Cash)', controller.formatCurrency(cf?.purchaseReturnCash)],
            ['Return (Credit)', controller.formatCurrency(cf?.purchaseReturnCredit)],
          ]),

          _pdfSubSection('Vouchers', [
            ['Receipt (Cash)', controller.formatCurrency(cf?.receiptInCash)],
            ['Payment (Cash)', controller.formatCurrency(cf?.paymentInCash)],
          ]),

          pw.SizedBox(height: 8),
          pw.Divider(color: PdfColors.blue800, thickness: 1.5),
          pw.SizedBox(height: 8),

          // Net Cash on Hand
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColors.blue800),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Net Cash on Hand',
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
                pw.Text(controller.formatCurrency(cf?.netCashOnHand),
                    style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
              ],
            ),
          ),

          pw.SizedBox(height: 20),
          pw.Center(
            child: pw.Text(
              'Printed on: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
              style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ),
        ],
      ),
    );

    return pdf;
  }

  /// Build a simple two-column summary table for PDF
  pw.Widget _pdfSummaryTable(List<List<String>> rows, {bool boldLast = false}) {
    return pw.Table(
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
      ),
      children: rows.asMap().entries.map((entry) {
        final isLast = boldLast && entry.key == rows.length - 1;
        return pw.TableRow(
          decoration: isLast
              ? pw.BoxDecoration(color: PdfColors.grey100)
              : null,
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: pw.Text(entry.value[0],
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: isLast ? pw.FontWeight.bold : pw.FontWeight.normal,
                  )),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: pw.Text(entry.value[1],
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: isLast ? pw.FontWeight.bold : pw.FontWeight.normal,
                  )),
            ),
          ],
        );
      }).toList(),
    );
  }

  /// Build a sub-section for PDF cash flow
  pw.Widget _pdfSubSection(String title, List<List<String>> rows, {bool boldAll = false}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 8),
          decoration: pw.BoxDecoration(color: PdfColors.grey200),
          child: pw.Text(title,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
        ),
        ...rows.map((row) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 8),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(row[0],
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: boldAll ? pw.FontWeight.bold : pw.FontWeight.normal,
                      )),
                  pw.Text(row[1],
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: boldAll ? pw.FontWeight.bold : pw.FontWeight.normal,
                      )),
                ],
              ),
            )),
        pw.SizedBox(height: 4),
      ],
    );
  }

  /// Show printer not connected dialog
  void _showPrinterNotConnectedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.print_disabled, color: AppColors.redColor),
            const SizedBox(width: 8),
            AppText(
              text: 'Printer Not Connected',
              style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: 'No Bluetooth printer is connected.',
              style: appTextStyle(14, FontWeight.w400, AppColors.primaryTextColor),
            ),
            const SizedBox(height: 12),
            AppText(
              text: 'To connect a printer:',
              style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
            ),
            const SizedBox(height: 8),
            AppText(
              text: '1. Go to Settings > Print\n2. Scan for nearby printers\n3. Select and connect your printer',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: AppText(
              text: 'OK',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryBlueColor),
            ),
          ),
        ],
      ),
    );
  }

  /// Show loading dialog
  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const CircularProgressIndicator(color: AppColors.primaryBlueColor),
            const SizedBox(width: 20),
            AppText(
              text: message,
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
            ),
          ],
        ),
      ),
    );
  }
}
