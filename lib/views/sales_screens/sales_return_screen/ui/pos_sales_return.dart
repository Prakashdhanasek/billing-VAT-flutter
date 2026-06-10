import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/add_pos_sales_return_screen.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/pos_sales_return_detail_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/subscription_gate.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/sales_screens/widgets/pos_sales_return_filter_dialog.dart';
import 'package:accounting_flutter/views/sales_screens/widgets/edit_pos_sales_return_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PosSalesReturnScreen extends StatefulWidget {
  const PosSalesReturnScreen({super.key});

  @override
  State<PosSalesReturnScreen> createState() => _PosSalesReturnScreenState();
}

class _PosSalesReturnScreenState extends State<PosSalesReturnScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesReturnController>().fetchAllPosSalesReturn(
        context: context,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'POS Sales Return',
        showBackButton: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: () {
          if (!SubscriptionGate.check(context)) return;
          FocusScope.of(context).unfocus();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPosSaleReturnScreen(),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Padding(
        padding: EdgeInsets.only(
          top: isTablet ? 16 : height * 0.015,
          left: isTablet ? 24 : width * 0.05,
          right: isTablet ? 24 : width * 0.05,
        ),

        child: Column(
          spacing: height * 0.02,
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      cursorColor: AppColors.primaryBlueColor,
                      textCapitalization: TextCapitalization.characters,
                      hintText: 'Search Sales Return Number',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<SalesReturnController>().updateSearchQuery(value);
                      },
                      onSubmitted: (value) {
                        FocusScope.of(context).unfocus();
                      },
                      onClear: () {
                        context.read<SalesReturnController>().updateSearchQuery('');
                        FocusScope.of(context).unfocus();
                      },
                    ),
                  ),
                ),
                //filter box
                GestureDetector(
                  onTap: () async {
                    FocusScope.of(context).unfocus();
                    final result = isTablet
                        ? await showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              backgroundColor: Colors.transparent,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              child: SizedBox(
                                width: 500,
                                child: const PosSalesReturnFilterDialog(),
                              ),
                            ),
                          )
                        : await showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (context) => const PosSalesReturnFilterDialog(),
                          );
                    
                    if (result != null && result is Map<String, dynamic>) {
                      // Apply filters
                      if (mounted) {
                        context.read<SalesReturnController>().fetchAllPosSalesReturn(
                          context: context,
                          customerName: result['customerName'],
                          returnNumber: result['returnNumber'],
                          fromDate: result['fromDate'],
                          toDate: result['toDate'],
                          refundMethod: result['refundMethod'],
                          branchId: result['branchId'],
                        );
                      }
                    }
                  },
                  child: Container(
                    height: isTablet ? 48 : height * 0.06,
                    width: isTablet ? 52 : width * 0.12,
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
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Filter indicator and clear filter chip
            Consumer<SalesReturnController>(
              builder: (context, controller, child) {
                if (!controller.hasActiveFilters) {
                  return SizedBox.shrink();
                }

                return Column(
                  children: [
                    SizedBox(height: height * 0.015),
                    Row(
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
                            controller.clearFilters(context);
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
                                  Icons.close,
                                  color: Colors.grey,
                                  size: 16,
                                ),
                                SizedBox(width: width * 0.01),
                                AppText(
                                  text: "Clear Filters",
                                  style: appTextStyle(
                                    12,
                                    FontWeight.w600,
                                    Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryBlueColor,
                onRefresh: () async {
                  context.read<SalesReturnController>().fetchAllPosSalesReturn(
                    context: context,
                  );
                },
                child: Consumer<SalesReturnController>(
                  builder: (context, provider, child) {
                    if (provider.isLoading) {
                      return SizedBox.shrink();
                    }

                    if (provider.filteredPosSalesReturn.isEmpty) {
                      return Center(
                        child: Text(
                          "No Data found",
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                      );
                    }

                    if (isTablet && isLandscape) {
                      return GridView.builder(
                        padding: EdgeInsets.only(bottom: height * 0.1),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 2.6,
                        ),
                        itemCount: provider.filteredPosSalesReturn.length,
                        itemBuilder: (context, index) {
                          final salesReturn =
                              provider.filteredPosSalesReturn[index];
                          final firstItem = salesReturn.items?.isNotEmpty == true
                              ? salesReturn.items!.first
                              : null;
                          final itemCount = salesReturn.items?.length ?? 0;

                          return GestureDetector(
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PosSalesReturnDetailScreen(
                                    returnId: salesReturn.id ?? 0,
                                  ),
                                ),
                              );
                            },
                            child: posReturnExpandViewWidget(
                              context: context,
                              isTablet: isTablet,
                              id: salesReturn.id ?? 0,
                              returnNumber: salesReturn.returnNumber ?? "N/A",
                              billNo: salesReturn.billNo ?? "N/A",
                              branchName: salesReturn.branchName,
                              customerName: (salesReturn.customerName?.isEmpty ?? true)
                                  ? "Walk In Customer"
                                  : salesReturn.customerName!.capitalizeFirst(),
                              totalAmount: "₹${(salesReturn.totalAmount ?? 0).toStringAsFixed(2)}",
                              itemName: firstItem?.itemName?.capitalizeFirst() ?? "N/A",
                              itemCount: itemCount,
                              refundMethod: _getRefundMethodName(salesReturn.refundMethod),
                              returnDate: _formatDate(salesReturn.returnDate),
                            ),
                          );
                        },
                      );
                    }

                    return ListView.separated(
                      padding: EdgeInsets.only( bottom: height * 0.1),
                      itemCount: provider.filteredPosSalesReturn.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(height: height * 0.02),
                      itemBuilder: (context, index) {
                      
                        final salesReturn =
                            provider.filteredPosSalesReturn[index];
                        
                        // Get first item for display (or summary)
                        final firstItem = salesReturn.items?.isNotEmpty == true 
                            ? salesReturn.items!.first 
                            : null;
                        
                        final itemCount = salesReturn.items?.length ?? 0;

                        return GestureDetector(
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PosSalesReturnDetailScreen(
                                  returnId: salesReturn.id ?? 0,
                                ),
                              ),
                            );
                          },
                          child: posReturnExpandViewWidget(
                            context: context,
                            isTablet: isTablet,
                            id: salesReturn.id ?? 0,
                            returnNumber: salesReturn.returnNumber ?? "N/A",
                            billNo: salesReturn.billNo ?? "N/A",
                            branchName: salesReturn.branchName,
                            customerName: (salesReturn.customerName?.isEmpty ?? true)
                                ? "Walk In Customer"
                                : salesReturn.customerName!.capitalizeFirst(),
                            totalAmount: "₹${(salesReturn.totalAmount ?? 0).toStringAsFixed(2)}",
                            itemName: firstItem?.itemName?.capitalizeFirst() ?? "N/A",
                            itemCount: itemCount,
                            refundMethod: _getRefundMethodName(salesReturn.refundMethod),
                            returnDate: _formatDate(salesReturn.returnDate),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  posReturnExpandViewWidget({
    required context,
    bool isTablet = false,
    required int id,
    required String returnNumber,
    required String billNo,
    String? branchName,
    required String customerName,
    required String totalAmount,
    required String itemName,
    required int itemCount,
    required String refundMethod,
    required String returnDate,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      height: null,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 12 : width * 0.02,
          vertical: isTablet ? 8 : height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isTablet ? 8 : height * 0.01,
          children: [
            //dine in image
            Row(
              spacing: isTablet ? 10 : width * 0.02,
              children: [
                Container(
                  height: isTablet ? 48 : height * 0.055,
                  width: isTablet ? 52 : width * 0.14,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.purchaseEntry,
                      color: AppColors.primaryBlueColor,
                      width: 30,
                    ),
                  ),
                ),
                Column(
                  spacing: height * 0.005,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      spacing: width * 0.02,
                      children: [
                        AppText(
                          text: returnNumber,
                          style: appTextStyle(
                            16,
                            FontWeight.w700,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                        AppText(
                          text: "●",
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.lightGrey,
                          ),
                        ),
                        AppText(
                          text: billNo,
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    if (branchName != null && branchName.isNotEmpty)
                      AppText(
                        text: branchName,
                        style: appTextStyle(
                          12,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    Row(
                      spacing: width * 0.01,
                      children: [
                        AppText(
                          text: "${itemCount} item${itemCount != 1 ? 's' : ''}",
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                        AppText(
                          text: "●",
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.lightGrey,
                          ),
                        ),
                        AppText(
                          text: refundMethod,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                        AppText(
                          text: "●",
                          style: appTextStyle(
                            14,
                            FontWeight.w700,
                            AppColors.lightGrey,
                          ),
                        ),
                        AppText(
                          text: returnDate,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            Row(
              spacing: width * 0.01,
              children: [
                AppText(
                  text: "Customer",
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                Spacer(),
                AppText(
                  text: "Total Amount",
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
              ],
            ),
            Row(
              spacing: width * 0.01,
              children: [
                Expanded(
                  child: AppText(
                    text: customerName,
                    style: appTextStyle(
                      14,
                      FontWeight.w700,
                      AppColors.primaryTextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppText(
                  text: totalAmount,
                  style: appTextStyle(16, FontWeight.w700, AppColors.green),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getRefundMethodName(int? refundMethod) {
    switch (refundMethod) {
      case 1:
        return 'Cash Refund';
      case 2:
        return 'Bank Transfer';
      case 3:
        return 'Credit Note';
      case 4:
        return 'UPI Refund';
      default:
        return 'N/A';
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }
}
