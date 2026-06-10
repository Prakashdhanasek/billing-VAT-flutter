
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/controller/purchase_return_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/ui/purchase_return_details_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/widget/add_purchase_return_dialog.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/widget/purchase_return_filter_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/subscription_gate.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PurchaseReturnScreen extends StatefulWidget {
  const PurchaseReturnScreen({super.key});

  @override
  State<PurchaseReturnScreen> createState() => _PurchaseReturnScreenState();
}

class _PurchaseReturnScreenState extends State<PurchaseReturnScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = "";
  final ScrollController _scrollController = ScrollController();
  bool _initialLoadDone = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<PurchaseReturnController>().fetchAllPurchaseReturn(context: context);
      if (mounted) {
        setState(() => _initialLoadDone = true);
      }
      context.read<BranchController>().getBranches(context: context);
      context.read<PurchaseEntryController>().fetchAllVendor(context: context);
    });
  }

  /// Handle scroll to load more purchase returns
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context
          .read<PurchaseReturnController>()
          .loadMorePurchaseReturns(context: context);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet() async {
    final purchaseController = context.read<PurchaseEntryController>();
    final branchController = context.read<BranchController>();

    final bool isTablet = MediaQuery.of(context).size.width >= 600;

    final Map<String, dynamic>? result;
    if (isTablet) {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierColor: Colors.black.withOpacity(0.4),
        builder: (context) => PurchaseReturnFilterDialog(
          vendors: purchaseController.getAllVendor,
          branches: branchController.branches,
        ),
      );
    } else {
      result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => PurchaseReturnFilterDialog(
          vendors: purchaseController.getAllVendor,
          branches: branchController.branches,
        ),
      );
    }

    if (!mounted || result == null) return;

    if (result["reset"] == true) {
      final ctrl = context.read<PurchaseReturnController>();
      ctrl.clearFilters();
      await ctrl.fetchAllPurchaseReturn(context: context);
      return;
    }

    await context.read<PurchaseReturnController>().applyFilters(
      context: context,
      vendorId: result["vendorId"],
      branchId: result["branchId"],
      returnNumber: result["returnNumber"],
      returnDate: result["returnDate"],
    );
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
        title: 'Purchase Return',
        showBackButton: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPurchaseReturnDialog(),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
                      controller: _searchCtrl,
                      padding: EdgeInsets.symmetric(
                        horizontal: isTablet ? 20 : 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search by vendor, return no',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _searchText = value);
                        if (value.trim().length >= 2) {
                          context.read<PurchaseReturnController>().searchPurchaseReturns(
                            context: context,
                            query: value.trim(),
                          );
                        } else if (value.trim().isEmpty) {
                          context.read<PurchaseReturnController>().clearPurchaseReturnSearch(
                            context: context,
                          );
                        }
                      },
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _searchText = "");
                        context.read<PurchaseReturnController>().clearPurchaseReturnSearch(
                          context: context,
                        );
                      },
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _openFilterSheet,
                  child: Container(
                    height: isTablet ? 52 : height * 0.06,
                    width: isTablet ? 56 : width * 0.12,
                    margin: EdgeInsets.only(left: isTablet ? 12 : width * 0.03),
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

            SizedBox(height: isTablet ? 16 : height * 0.015),

            // Filters applied chip
            Consumer<PurchaseReturnController>(
              builder: (context, p, _) {
                if (!p.hasActiveFilters) return const SizedBox.shrink();
                return Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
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
                            children: [
                              Icon(
                                Icons.filter_list,
                                color: AppColors.primaryBlueColor,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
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
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            final ctrl = context.read<PurchaseReturnController>();
                            ctrl.clearFilters();
                            ctrl.fetchAllPurchaseReturn(context: context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey, width: 1),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.clear,
                                  color: Colors.grey[600],
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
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
                    SizedBox(height: isTablet ? 16 : height * 0.015),
                  ],
                );
              },
            ),

             Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryBlueColor,
                onRefresh: () async {
                  _searchCtrl.clear();
                  setState(() => _searchText = "");
                  await context
                      .read<PurchaseReturnController>()
                      .fetchAllPurchaseReturn(context: context);
                },
                child: Consumer<PurchaseReturnController>(
                  builder: (context, provider, child) {
                    if (!_initialLoadDone || (provider.isLoading && provider.getAllPurchaseReturn.isEmpty)) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlueColor,
                        ),
                      );
                    }

                    final finalList = provider.getAllPurchaseReturn;

                    if (finalList.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(height: height * 0.3),
                          Center(
                            child: Text(
                              _searchText.isNotEmpty
                                  ? "No results found for '$_searchText'"
                                  : "No Data Found",
                              style: appTextStyle(
                                14,
                                FontWeight.w500,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return ListView.separated(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: finalList.length + 1,
                      separatorBuilder: (context, index) =>
                          SizedBox(height: isTablet ? 12 : height * 0.012),
                      itemBuilder: (context, index) {
                        // Last item = loading/end indicator
                        if (index == finalList.length) {
                          if (provider.isLoadingReturnList) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primaryBlueColor,
                                  ),
                                ),
                              ),
                            );
                          }
                          if (!provider.returnListHasNextPage && finalList.isNotEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: AppText(
                                  text: "All items loaded",
                                  style: appTextStyle(
                                    12,
                                    FontWeight.w400,
                                    AppColors.hintTextColor,
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }

                        // On tablet, show 2-col grid (portrait) or 3-col (landscape)
                        if (isTablet) {
                          final int cols = isLandscape ? 3 : 2;
                          if (index % cols != 0) return const SizedBox.shrink();
                          final List rowItems = [];
                          for (int c = 0; c < cols; c++) {
                            if (index + c < finalList.length) {
                              rowItems.add(finalList[index + c]);
                            }
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int c = 0; c < cols; c++) ...[
                                if (c > 0) const SizedBox(width: 12),
                                Expanded(
                                  child: c < rowItems.length
                                      ? _buildReturnCard(
                                          rowItems[c], width, height, isTablet)
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          );
                        }

                        final item = finalList[index];
                        return _buildReturnCard(item, width, height, isTablet);
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReturnCard(
    dynamic item,
    double width,
    double height,
    bool isTablet,
  ) {
    final vendorName = item.vendorName ?? "Unknown Vendor";
    final returnNumber = item.returnNumber ?? "N/A";
    final status = item.returnStatus ?? "N/A";
    final returnDate = item.returnDate ?? "N/A";
    final branchName = item.branchName ?? "N/A";
    final double iconSize = isTablet ? 52.0 : 44.0;
    final double vendorFontSize = isTablet ? 15.0 : 14.0;
    final double subFontSize = isTablet ? 12.0 : 11.0;
    final double totalFontSize = isTablet ? 15.0 : 14.0;
    final double avatarFontSize = isTablet ? 20.0 : 18.0;
    final double cardPadding = isTablet ? 16.0 : width * 0.04;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PurchaseReturnDetailsScreen(
              purchaseReturn: item,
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
              // Vendor Name Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Vendor Icon
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade400, Colors.green.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: AppText(
                        text: vendorName.isNotEmpty
                            ? vendorName[0].toUpperCase()
                            : '#',
                        style: appTextStyle(
                            avatarFontSize, FontWeight.w700, Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: isTablet ? 14 : width * 0.03),

                  // Vendor Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: vendorName,
                                style: appTextStyle(vendorFontSize,
                                    FontWeight.w600, AppColors.primaryTextColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              margin: EdgeInsets.only(
                                  left: isTablet ? 8 : width * 0.02),
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 8 : width * 0.02,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: AppText(
                                text: status,
                                style: appTextStyle(
                                  isTablet ? 10 : 9,
                                  FontWeight.w600,
                                  Colors.green[700]!,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          text: returnNumber,
                          style: appTextStyle(subFontSize, FontWeight.w500,
                              AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ),

                  // Arrow Icon
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mediumGrey,
                    size: isTablet ? 26 : 24,
                  ),
                ],
              ),

              SizedBox(height: isTablet ? 14 : height * 0.015),

              // Quick Stats Row
              Row(
                children: [
                  _buildQuickStatFixed('Date',
                      _safeFormatDate(returnDate), Icons.calendar_today_outlined),
                  _buildDivider(),
                  Expanded(
                    child: _buildQuickStatFull(
                        'Branch', branchName, Icons.store_outlined),
                  ),
                  SizedBox(width: isTablet ? 16 : width * 0.04),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total',
                        style: appTextStyle(
                            10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      AppText(
                        text: '₹${(item.grandTotal ?? 0)}',
                        style: appTextStyle(
                            totalFontSize, FontWeight.w700, Colors.green[700]!),
                      ),
                    ],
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
  Widget _buildQuickStatFixed(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: label,
              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
            ),
            AppText(
              text: value,
              style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
            ),
          ],
        ),
      ],
    );
  }

  // Full text stat (for Branch - shows complete text)
  Widget _buildQuickStatFull(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: label,
                style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
              ),
              AppText(
                text: value,
                style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 30,
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: 12),
      color: Colors.grey[200],
    );
  }

  String _safeFormatDate(dynamic invoiceDate) {
    try {
      final dt = DateTime.parse(invoiceDate.toString());
      return DateFormat('dd-MM-yyyy').format(dt);
    } catch (_) {
      return "";
    }
  }
}
