import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/subscription_gate.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/sales_screens/widgets/quotation_filter_dialog.dart';
import 'package:accounting_flutter/views/sales_screens/widgets/edit_quotation_dialog.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/add_quotation_screen.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/quotation_detail_screen.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/ui/generate_quotation_screen.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/model/quotation_filter_params.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class QuatationScreen extends StatefulWidget {
  const QuatationScreen({super.key});

  @override
  State<QuatationScreen> createState() => _QuatationScreenState();
}

class _QuatationScreenState extends State<QuatationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final branchController = context.read<BranchController>();
      if (branchController.branches.isEmpty) {
        branchController.getBranches(context: context).then((_) {
          _autoSelectFirstBranch();
        });
      } else {
        _autoSelectFirstBranch();
      }

      final customerController = context.read<CustomerController>();
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _autoSelectFirstBranch() {
    final branches = context.read<BranchController>().branches;
    final quotationController = context.read<QuatationController>();
    if (branches.isNotEmpty && quotationController.selectedBranchId == null) {
      quotationController.setSelectedBranch(branches.first.id);
    }
    quotationController.getAllQuotations(context: context);
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Quotation',
        showBackButton: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: () {
          if (!SubscriptionGate.check(context)) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddQuotationScreen(),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Padding(
        padding: EdgeInsets.only(
          top: isTablet ? 16 : height * 0.015,
          left: isTablet ? 24 : width * 0.05,
          right: isTablet ? 24 : width * 0.05,
        ),
        child: Column(
          children: [
            // Branch Dropdown
            Consumer2<BranchController, QuatationController>(
              builder: (context, branchController, quotationController, child) {
                final branches = branchController.branches;
                final selectedId = quotationController.selectedBranchId;
                final validSelectedId = branches.any((b) => b.id == selectedId)
                    ? selectedId
                    : null;
                return DropdownButtonFormField<int>(
                  value: validSelectedId,
                  dropdownColor: Colors.white,
                  items: branches
                      .map(
                        (branch) => DropdownMenuItem<int>(
                          value: branch.id,
                          child: AppText(
                            text: branch.branchName ?? 'N/A',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    quotationController.setSelectedBranch(value);
                    quotationController.getAllQuotations(context: context);
                  },
                  decoration: InputDecoration(
                    labelText: 'Branch',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintText: 'Select Branch',
                    labelStyle: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                );
              },
            ),

            SizedBox(height: height * 0.015),

            // Search + Filter Row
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
                      hintText: 'Search By Customer',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<QuatationController>().updateSearchQuery(value);
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(const Duration(milliseconds: 500), () {
                          context.read<QuatationController>().getAllQuotations(context: context);
                        });
                      },
                      onClear: () {
                        context.read<QuatationController>().updateSearchQuery('');
                        _searchDebounce?.cancel();
                        context.read<QuatationController>().getAllQuotations(context: context);
                      },
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    final quotationController =
                        context.read<QuatationController>();

                    if (isTablet) {
                      showDialog<QuotationFilterParams>(
                        context: context,
                        builder: (context) => Dialog(
                          backgroundColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          child: SizedBox(
                            width: 500,
                            child: QuotationFilterDialog(
                              initialFilters: quotationController.filters,
                            ),
                          ),
                        ),
                      ).then((params) {
                        if (params == null) return;
                        quotationController.applyFilters(params, context: this.context);
                      });
                    } else {
                      showModalBottomSheet<QuotationFilterParams>(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => QuotationFilterDialog(
                          initialFilters: quotationController.filters,
                        ),
                      ).then((params) {
                        if (params == null) return;
                        quotationController.applyFilters(params, context: this.context);
                      });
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
            Consumer<QuatationController>(
              builder: (context, controller, child) {
                if (!controller.hasActiveFilters) {
                  return SizedBox.shrink();
                }

                return Padding(
                  padding: EdgeInsets.only(top: height * 0.015),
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
                          controller.clearFilters(context: context);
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
                );
              },
            ),

            SizedBox(height: height * 0.015),

            // Tab Bar
            Consumer<QuatationController>(
              builder: (context, controller, child) {
                final openCount = controller.openTotalCount;
                final convertedCount = controller.convertedTotalCount;

                return Container(
                  height: height * 0.05,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    labelColor: AppColors.primaryBlueColor,
                    unselectedLabelColor: AppColors.mediumGrey,
                    labelStyle: appTextStyle(13, FontWeight.w700, AppColors.primaryBlueColor),
                    unselectedLabelStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                    padding: const EdgeInsets.all(3),
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.pending_actions_rounded, size: 16),
                            SizedBox(width: width * 0.015),
                            Text("Open ($openCount)"),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 16),
                            SizedBox(width: width * 0.015),
                            Text("Converted ($convertedCount)"),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            SizedBox(height: height * 0.015),

            // Tab Views
            Expanded(
              child: Consumer<QuatationController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return SizedBox.shrink();
                  }

                  final openQuotations = controller.openQuotations;
                  final convertedQuotations = controller.convertedQuotations;

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      // Open Tab
                      _buildQuotationList(
                        quotations: openQuotations,
                        emptyMessage: controller.searchQuery.isEmpty
                            ? 'No open quotations'
                            : 'No open quotations for "${controller.searchQuery}"',
                        height: height,
                        width: width,
                        controller: controller,
                        isConverted: false,
                      ),
                      // Converted Tab
                      _buildQuotationList(
                        quotations: convertedQuotations,
                        emptyMessage: controller.searchQuery.isEmpty
                            ? 'No converted quotations'
                            : 'No converted quotations for "${controller.searchQuery}"',
                        height: height,
                        width: width,
                        controller: controller,
                        isConverted: true,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotationList({
    required List quotations,
    required String emptyMessage,
    required double height,
    required double width,
    required QuatationController controller,
    required bool isConverted,
  }) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;
    final isLoadingMore = isConverted
        ? controller.isLoadingMoreConverted
        : controller.isLoadingMoreOpen;
    final hasNextPage = isConverted
        ? controller.convertedHasNextPage
        : controller.openHasNextPage;

    if (quotations.isEmpty) {
      return Center(
        child: AppText(
          text: emptyMessage,
          style: appTextStyle(
            14,
            FontWeight.w600,
            AppColors.mediumGrey,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primaryBlueColor,
      onRefresh: () async {
        await controller.getAllQuotations(context: context);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (scrollInfo) {
          if (!isLoadingMore &&
              hasNextPage &&
              scrollInfo.metrics.pixels >=
                  scrollInfo.metrics.maxScrollExtent * 0.8) {
            controller.loadMoreQuotations(isConverted: isConverted);
          }
          return false;
        },
        child: isTablet && isLandscape
            ? GridView.builder(
                padding: EdgeInsets.only(bottom: height * 0.1),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 2.4,
                ),
                itemCount: quotations.length + (isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= quotations.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final quotation = quotations[index];
                  final itemCount = quotation.items?.length ?? 0;
                  final firstItem = quotation.items?.isNotEmpty == true
                      ? quotation.items!.first
                      : null;

                  return posReturnExpandViewWidget(
                    context: context,
                    isTablet: isTablet,
                    quotationId: quotation.quotationId ?? 0,
                    returnNumber: quotation.quotationNo ?? 'N/A',
                    customerName: quotation.customerName ?? 'N/A',
                    branchName: quotation.branchName,
                    itemName: firstItem?.itemName ?? 'N/A',
                    itemQuantity: firstItem?.quantity ?? 0,
                    itemCount: itemCount,
                    totalAmount: quotation.grandTotal?.toStringAsFixed(2) ?? '0.00',
                    returnDate: _formatDate(quotation.quotationDate),
                    isConvertedToSale: quotation.isConvertedToSale ?? false,
                  );
                },
              )
            : ListView.builder(
                padding: EdgeInsets.only(bottom: height * 0.1),
                itemCount: quotations.length + (isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= quotations.length) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final quotation = quotations[index];
                  final itemCount = quotation.items?.length ?? 0;
                  final firstItem = quotation.items?.isNotEmpty == true
                      ? quotation.items!.first
                      : null;

                  return Padding(
                    padding: EdgeInsets.only(bottom: height * 0.02),
                    child: posReturnExpandViewWidget(
                      context: context,
                      isTablet: isTablet,
                      quotationId: quotation.quotationId ?? 0,
                      returnNumber: quotation.quotationNo ?? 'N/A',
                      customerName: quotation.customerName ?? 'N/A',
                      branchName: quotation.branchName,
                      itemName: firstItem?.itemName ?? 'N/A',
                      itemQuantity: firstItem?.quantity ?? 0,
                      itemCount: itemCount,
                      totalAmount: quotation.grandTotal?.toStringAsFixed(2) ?? '0.00',
                      returnDate: _formatDate(quotation.quotationDate),
                      isConvertedToSale: quotation.isConvertedToSale ?? false,
                    ),
                  );
                },
              ),
      ),
    );
  }

  posReturnExpandViewWidget({
    required BuildContext context,
    bool isTablet = false,
    required int quotationId,
    required String returnNumber,
    required String customerName,
    String? branchName,
    required String itemName,
    required int itemQuantity,
    required int itemCount,
    required String totalAmount,
    required String returnDate,
    bool isConvertedToSale = false,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => QuotationDetailScreen(
              quotationId: quotationId,
            ),
          ),
        );
      },
      child: Container(
      height: null,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.lightGrey,
          width: 1,
        ) ,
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
                  width: isTablet ? 52 : width * 0.15,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.purchaseEntry,
                      color: AppColors.primaryBlueColor,
                      cacheHeight: 30,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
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
                          Expanded(
                            child: AppText(
                              text: customerName,
                              style: appTextStyle(
                                14,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Spacer(),
                          if (!isConvertedToSale)
                          PopupMenuButton(
                            color: Colors.white,
                            onSelected: (value) async {
                              if (value == 'edit') {
                                final controller = Provider.of<QuatationController>(context, listen: false);
                                final navigator = Navigator.of(context);
                                await controller.fetchQuotationDetail(
                                  context: context,
                                  id: quotationId,
                                );
                                if (controller.quotationDetail == null) return;
                                controller.populateCartFromDetail();
                                if (!mounted) return;
                                navigator.push(
                                  MaterialPageRoute(
                                    builder: (_) => GenerateQuotationScreen(
                                      branchId: controller.quotationDetail?.branchId,
                                      isEditQuotation: true,
                                    ),
                                  ),
                                );
                              } else if (value == 'delete') {
                                final controller = Provider.of<QuatationController>(context, listen: false);
                                final shouldDelete = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: Colors.white,
                                    surfaceTintColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    title: Row(
                                      children: [
                                        Icon(Icons.warning_amber_rounded,
                                            color: Colors.red, size: 24),
                                        const SizedBox(width: 8),
                                        Text('Delete Quotation',
                                            style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                    content: Text(
                                      'Are you sure you want to delete this quotation? This action cannot be undone.',
                                      style: TextStyle(fontSize: 14),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: Text('Cancel',
                                            style: TextStyle(
                                                color: AppColors.mediumGrey)),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: Text('Delete',
                                            style: TextStyle(
                                                color: Colors.white)),
                                      ),
                                    ],
                                  ),
                                );
                                if (shouldDelete == true) {
                                  await controller.deleteQuotation(
                                    context: context,
                                    quotationId: quotationId,
                                  );
                                }
                              }
                            },
                            itemBuilder: (BuildContext context) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.edit,
                                      color: AppColors.primaryBlueColor,
                                      size: 18,
                                    ),
                                    SizedBox(width: width * 0.03),
                                    AppText(
                                      text: 'Edit',
                                      style: appTextStyle(
                                        14,
                                        FontWeight.w500,
                                        AppColors.primaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                      size: 18,
                                    ),
                                    SizedBox(width: width * 0.03),
                                    AppText(
                                      text: 'Delete',
                                      style: appTextStyle(
                                        14,
                                        FontWeight.w500,
                                        Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            child: Icon(Icons.more_vert_outlined),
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
                    //   Row(
                    //     spacing: width * 0.01,
                    //     children: [
                    //       AppText(
                    //         text: '$itemName (Qty: $itemQuantity)',
                    //         style: appTextStyle(
                    //           12,
                    //           FontWeight.w500,
                    //           AppColors.mediumGrey,
                    //         ),
                    //       ),
                    //       if (itemCount > 1)
                    //         AppText(
                    //           text: ' +${itemCount - 1} more',
                    //           style: appTextStyle(
                    //             12,
                    //             FontWeight.w500,
                    //             AppColors.primaryBlueColor,
                    //           ),
                    //         ),
                    //     ],
                    //   ),
                    // ],
                    ]
                  ),
                ),
              ],
            ),

            // Conversion Status Badge
            if (isConvertedToSale)
              Padding(
                padding: EdgeInsets.only(top: height * 0.005),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.025,
                    vertical: height * 0.005,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppColors.primaryBlueColor,
                      ),
                      SizedBox(width: width * 0.01),
                      AppText(
                        text: "Converted to Sale",
                        style: appTextStyle(
                          11,
                          FontWeight.w600,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            Row(
              spacing: width * 0.01,
              children: [
                AppText(
                  text: "Date",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                Spacer(),
                AppText(
                  text: "Total Amount",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
              ],
            ),
            Row(
              spacing: width * 0.01,
              children: [
                AppText(
                  text: returnDate,
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                Spacer(),
                AppText(
                  text: "₹$totalAmount",
                  style: appTextStyle(14, FontWeight.w700, AppColors.primaryBlueColor),
                ),
              ],
            ),
          ],
        ),
      ),
      ));
  }}

