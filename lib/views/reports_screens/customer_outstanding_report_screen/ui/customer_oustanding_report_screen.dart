import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/controller/customer_outstanding_controller.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/ui/customer_outstanding_detail_screen.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_oustandinglist_modal.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CustomerOutstandingReportScreen extends StatefulWidget {
  const CustomerOutstandingReportScreen({super.key});

  @override
  State<CustomerOutstandingReportScreen> createState() => _CustomerOutstandingReportScreenState();
}

class _CustomerOutstandingReportScreenState extends State<CustomerOutstandingReportScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CustomerOutstandingController>().getOutstandingCustomers(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final bool isTablet = size.shortestSide >= 600;
    final bool isLandscape = width > height;
    final double hPad = isTablet ? (isLandscape ? 32.0 : 24.0) : width * 0.05;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Customer Outstanding Report',
        showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.only(
          top: height * 0.015,
          left: hPad,
          right: hPad,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: height * 0.02,
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Customers...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<CustomerOutstandingController>().searchCustomers(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        context.read<CustomerOutstandingController>().clearSearch();
                      },
                    ),
                  ),
                ),
              ],
            ),

            Consumer<CustomerOutstandingController>(
              builder: (context, controller, child) {
                return Row(
                  spacing: width * 0.018,
                  children: [
                    Expanded(
                      child: overviewWidget(
                        title: "Total Customers",
                        count: controller.filteredCustomers.length.toString(),
                        countColor: AppColors.primaryTextColor,
                      ),
                    ),
                    Expanded(
                      child: overviewWidget(
                        title: "Total Outstanding",
                        count: "₹${_formatAmount(controller.totalOutstandingAmount)}",
                        countColor: AppColors.yellow,
                      ),
                    ),
                  ],
                );
              },
            ),

            Expanded(
              child: Consumer<CustomerOutstandingController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const SizedBox.shrink();
                  }

                  if (controller.filteredCustomers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 64,
                            color: AppColors.mediumGrey,
                          ),
                          SizedBox(height: height * 0.02),
                          AppText(
                            text: "No outstanding customers found",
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

                  return RefreshIndicator(
                    onRefresh: () => controller.refreshOutstandingCustomers(context: context),
                    color: AppColors.primaryBlueColor,
                    backgroundColor: AppColors.whiteColor,
                    child: ListView.separated(
                      padding: EdgeInsets.only(bottom: height * 0.06),
                      itemCount: isTablet
                          ? ((controller.filteredCustomers.length / (isLandscape ? 3 : 2)).ceil())
                          : controller.filteredCustomers.length,
                      separatorBuilder: (_, __) => SizedBox(height: isTablet ? 12 : height * 0.015),
                      itemBuilder: (context, index) {
                        if (isTablet) {
                          final int cols = isLandscape ? 3 : 2;
                          final int base = index * cols;
                          final List<OutstandingCustomer> rowItems = [];
                          for (int c = 0; c < cols; c++) {
                            if (base + c < controller.filteredCustomers.length) {
                              rowItems.add(controller.filteredCustomers[base + c]);
                            }
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (int c = 0; c < cols; c++) ...[
                                if (c > 0) const SizedBox(width: 12),
                                Expanded(
                                  child: c < rowItems.length
                                      ? GestureDetector(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => CustomerOutstandingDetailScreen(
                                                  customerId: rowItems[c].customerId ?? 0,
                                                  customerName: rowItems[c].customerName ?? 'Unknown',
                                                ),
                                              ),
                                            );
                                          },
                                          child: customerOutstandingWidget(
                                            context: context,
                                            customer: rowItems[c],
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          );
                        }

                        final customer = controller.filteredCustomers[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CustomerOutstandingDetailScreen(
                                  customerId: customer.customerId ?? 0,
                                  customerName: customer.customerName ?? 'Unknown',
                                ),
                              ),
                            );
                          },
                          child: customerOutstandingWidget(
                            context: context,
                            customer: customer,
                          ),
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

  String _formatAmount(num? amount) {
    if (amount == null) return '0';
    if (amount == amount.toInt()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  overviewWidget({
    required String title,
    required String count,
    required Color countColor,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      height: null,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(8),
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
          vertical: height * 0.02,
          horizontal: width * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: height * 0.015,
          children: [
            AppText(
              text: title,
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            AppText(
              text: count,
              style: appTextStyle(16, FontWeight.w600, countColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget customerOutstandingWidget({
    required BuildContext context,
    required OutstandingCustomer customer,
  }) {
    final size = MediaQuery.of(context).size;
    var height = size.height;
    var width = size.width;
    final bool isTablet = size.shortestSide >= 600;
    return Container(
      width: double.infinity,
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
      ),
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 20.0 : width * 0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: height * 0.015,
          children: [
            // Header with customer info
            Row(
              children: [
                Container(
                  height: isTablet ? 48.0 : height * 0.05,
                  width: isTablet ? 48.0 : width * 0.11,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.person_outline,
                      color: AppColors.primaryBlueColor,
                      size: isTablet ? 26.0 : width * 0.06,
                    ),
                  ),
                ),
                SizedBox(width: width * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: customer.customerName ?? 'N/A',
                        style: appTextStyle(
                          16,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (customer.customerCode != null && customer.customerCode!.isNotEmpty)
                        AppText(
                          text: customer.customerCode!,
                          style: appTextStyle(
                            13,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(color: AppColors.lightGrey, thickness: 1),

            // Amount details
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: "Credit Amount",
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.005),
                      AppText(
                        text: "₹${_formatAmount(customer.totalCreditAmount)}",
                        style: appTextStyle(
                          15,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: "Outstanding",
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: height * 0.005),
                      AppText(
                        text: "₹${_formatAmount(customer.totalOutstandingAmount)}",
                        style: appTextStyle(
                          15,
                          FontWeight.w700,
                          AppColors.yellow,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
