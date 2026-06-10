import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/widgets/add_ledger_dialog.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/widgets/ledger_filter_dialog.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/ui/ledger_detail_screen.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_ledget_response_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  late TextEditingController _searchController;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLedgers();
      _checkUserRole();
    });
  }

  Future<void> _checkUserRole() async {
    final role = await SecureStorage.getUserRole();
    if (mounted) {
      setState(() {
        _isAdmin =
            role?.toLowerCase() == 'admin' ||
            role?.toLowerCase() == 'administrator';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLedgers() async {
    final controller = Provider.of<LedgerController>(context, listen: false);
    await controller.clearFilters();
    await controller.getLedgers(context: context);
  }

  Future<void> _showFilterDialog() async {
    final controller = Provider.of<LedgerController>(context, listen: false);
    final bool isTablet = MediaQuery.of(context).size.width >= 600;

    if (!mounted) return;

    final result = isTablet
        ? await showDialog<Map<String, dynamic>>(
            context: context,
            barrierColor: Colors.black.withOpacity(0.4),
            builder: (context) => const LedgerFilterDialog(),
          )
        : await showModalBottomSheet<Map<String, dynamic>>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: const LedgerFilterDialog(),
            ),
          );

    if (result != null) {
      if (result['reset'] == true) {
        _searchController.clear();
        await controller.clearFilters();
        return;
      }
      controller.applyBranchFilter(branchId: result['branch']);
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Ledgers',
        showBackButton: true,
      ),
      floatingActionButton: Consumer<ItemsController>(
        builder: (context, itemsController, child) {
          final canAddLedger =
              itemsController.getAllPermissions.isNotEmpty &&
              itemsController.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'ADD_LEDGER' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!canAddLedger) return const SizedBox.shrink();

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () {
              if (isTablet) {
                showDialog(
                  context: context,
                  barrierColor: Colors.black.withOpacity(0.4),
                  builder: (context) => const AddLedgerDialog(),
                );
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddLedgerDialog(),
                );
              }
            },
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
      body: Padding(
        padding: EdgeInsets.only(
          top: isTablet ? 20 : height * 0.015,
          left: isTablet ? (isLandscape ? 32 : 24) : width * 0.05,
          right: isTablet ? (isLandscape ? 32 : 24) : width * 0.05,
          bottom: 0,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: isTablet ? 52 : height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search ledgers...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        final controller = Provider.of<LedgerController>(
                          context,
                          listen: false,
                        );
                        controller.searchLedgers(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        final controller = Provider.of<LedgerController>(
                          context,
                          listen: false,
                        );
                        controller.clearSearch();
                      },
                    ),
                  ),
                ),

                // filter button
                GestureDetector(
                  onTap: _showFilterDialog,
                  child: Container(
                    height: isTablet ? 52 : height * 0.06,
                    width: isTablet ? 56 : width * 0.12,
                    margin: EdgeInsets.only(
                        left: isTablet ? 12 : width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? 12 : width * 0.03,
                      vertical: isTablet ? 10 : height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: isTablet ? 22 : height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Filter indicator and clear filter chip
            Consumer<LedgerController>(
              builder: (context, controller, child) {
                if (!controller.hasActiveFilters) {
                  return SizedBox.shrink();
                }
                return Padding(
                  padding: EdgeInsets.only(
                      top: isTablet ? 12 : height * 0.015),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.03,
                          vertical: height * 0.008,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primaryBlueColor,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.filter_list,
                              color: AppColors.primaryBlueColor,
                              size: 16,
                            ),
                            SizedBox(width: width * 0.01),
                            AppText(
                              text: "Filters Applied",
                              style: appTextStyle(
                                12,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: width * 0.02),
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          controller.clearFilters();
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: width * 0.03,
                            vertical: height * 0.008,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.clear,
                                color: Colors.grey[600],
                                size: 16,
                              ),
                              SizedBox(width: width * 0.01),
                              AppText(
                                text: "Clear All",
                                style: appTextStyle(
                                  12,
                                  FontWeight.w600,
                                  Colors.grey[600]!,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            Expanded(
              child: Consumer<LedgerController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return SizedBox.shrink();
                  }
                  return controller.filteredLedgers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.book_outlined,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: "No ledgers found",
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.mediumGrey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              controller.refreshLedgers(context: context),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: ListView.builder(
                            padding: EdgeInsets.only(
                                bottom: isTablet ? 80 : height * 0.1),
                            itemCount: isTablet
                                ? (controller.filteredLedgers.length /
                                        (isLandscape ? 3 : 2))
                                    .ceil()
                                : controller.filteredLedgers.length,
                            itemBuilder: (context, index) {
                              if (isTablet) {
                                final int cols = isLandscape ? 3 : 2;
                                final int startIndex = index * cols;
                                final List<GetLedgerResponseModel> rowItems =
                                    [];
                                for (int c = 0; c < cols; c++) {
                                  if (startIndex + c <
                                      controller.filteredLedgers.length) {
                                    rowItems.add(controller
                                        .filteredLedgers[startIndex + c]);
                                  }
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (int c = 0; c < cols; c++) ...[
                                        if (c > 0) const SizedBox(width: 12),
                                        Expanded(
                                          child: c < rowItems.length
                                              ? _buildLedgerCard(
                                                  rowItems[c],
                                                  width,
                                                  height,
                                                  true,
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }
                              final ledger = controller.filteredLedgers[index];
                              return Padding(
                                padding:
                                    EdgeInsets.only(top: height * 0.015),
                                child: _buildLedgerCard(
                                    ledger, width, height, false),
                              );
                            },
                          ),
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Fixed width stat (for Date)
  Widget _buildLedgerCard(
    GetLedgerResponseModel ledger,
    double width,
    double height,
    bool isTablet,
  ) {
    final double iconSize = isTablet ? 48.0 : 44.0;
    final double titleFontSize = isTablet ? 13.0 : 14.0;
    final double cardPadding = isTablet ? 14.0 : width * 0.04;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                LedgerDetailScreen(
                  ledgerId: ledger.id ?? 0,
                  isSalesLedger: (ledger.accountGroupName ?? '').toLowerCase().contains('sale'),
                ),
          ),
        );
      },
      child: Container(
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
        child: Padding(
          padding: EdgeInsets.all(cardPadding),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primaryBlueColor,
                          AppColors.primaryBlueColor.withOpacity(0.8),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: AppText(
                        text: ledger.title != null && ledger.title!.isNotEmpty
                            ? ledger.title!.substring(0, 1).toUpperCase()
                            : 'N',
                        style: appTextStyle(
                            isTablet ? 16 : 18, FontWeight.w700, Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: isTablet ? 10 : width * 0.03),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: ledger.title ?? 'N/A',
                                style: appTextStyle(titleFontSize,
                                    FontWeight.w600, AppColors.primaryTextColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.only(left: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.lightGrey,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: AppText(
                                text: ledger.accountGroupName ?? 'N/A',
                                style: appTextStyle(10, FontWeight.w600,
                                    AppColors.primaryBlueColor),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          text: ledger.ledgerCode ?? 'N/A',
                          style: appTextStyle(
                              11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: isTablet ? 10 : height * 0.015),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildQuickStatFixed(
                    'Store Name',
                    ledger.storeName ?? 'N/A',
                    Icons.calendar_today_outlined,
                  ),
                  _buildQuickStatFixed(
                    'Branch Name',
                    ledger.branchName ?? 'N/A',
                    Icons.calendar_today_outlined,
                    centerAlign: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Fixed width stat (for Date)
  Widget _buildQuickStatFixed(String label, String value, IconData icon, {bool centerAlign = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: centerAlign ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            AppText(
              text: label,
              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
            ),
            AppText(
              text: value,
              style: appTextStyle(
                12,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
