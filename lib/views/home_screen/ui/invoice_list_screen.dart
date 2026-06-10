import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/home_screen/controller/invoice_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/edit_invoice_screen.dart';
import 'package:accounting_flutter/views/home_screen/widgets/invoice_filter_dialog.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isKotModule = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final moduleName = await SecureStorage.getUserModuleName();
      if (mounted) {
        setState(() {
          _isKotModule = moduleName == 'kitchen_order_ticket';
        });
      }
      final controller = context.read<InvoiceController>();
      controller.resetAll();
      await controller.loadBranches();
      controller.initDefaults();
      if (mounted) {
        controller.fetchInvoices(context: context);
        // Fetch permissions for edit/delete checks
        Provider.of<PosSaleController>(context, listen: false)
            .fetchPermissions(context: context);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showFilterDialog() async {
    final controller = context.read<InvoiceController>();
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    final filterWidget = InvoiceFilterDialog(
      branches: controller.branches,
      initialBranch: controller.selectedBranchId != null
          ? controller.branches
              .firstWhere(
                (b) => b['id'].toString() == controller.selectedBranchId,
                orElse: () => {'name': 'All Branches'},
              )['name']
              .toString()
          : null,
      initialFromDate: controller.fromDate,
      initialToDate: controller.toDate,
    );

    final Map<String, dynamic>? result;

    if (isTablet) {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width * 0.15,
            vertical: 40,
          ),
          child: filterWidget,
        ),
      );
    } else {
      result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: filterWidget,
        ),
      );
    }

    if (result != null) {
      if (result['reset'] == true) {
        _searchController.clear();
        controller.clearFilters();
        controller.fetchInvoices(context: context);
        return;
      }
      controller.selectBranch(result['branch']);
      controller.setFilterDates(
        fromDate: result['fromDate'],
        toDate: result['toDate'],
      );
      controller.fetchInvoices(context: context);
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
        title: "Invoices",
        showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 16 : height * 0.015,
          horizontal: isTablet ? 24 : width * 0.05,
        ),
        child: Column(
          spacing: isTablet ? 14 : height * 0.018,
          children: [
            // Search + Filter row
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: isTablet ? 50 : height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Invoices...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<InvoiceController>().searchInvoices(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        context.read<InvoiceController>().searchInvoices('');
                      },
                    ),
                  ),
                ),
                // Filter box
                GestureDetector(
                  onTap: _showFilterDialog,
                  child: Container(
                    height: isTablet ? 50 : height * 0.06,
                    width: isTablet ? 50 : width * 0.12,
                    margin: EdgeInsets.only(left: isTablet ? 12 : width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? 12 : width * 0.03,
                      vertical: isTablet ? 12 : height * 0.012,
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
                        height: isTablet ? 20 : height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Filter indicator
            Consumer<InvoiceController>(
              builder: (context, controller, child) {
                if (!controller.hasActiveFilters) {
                  return const SizedBox.shrink();
                }

                // Build filter text
                List<String> filterParts = [];

                if (controller.selectedBranchId != null) {
                  final branchName = controller.branches.firstWhere(
                    (b) => b['id'].toString() == controller.selectedBranchId,
                    orElse: () => {'name': 'Branch'},
                  )['name'];
                  filterParts.add('Branch: $branchName');
                }

                if (controller.fromDate != null || controller.toDate != null) {
                  final dateFormat = DateFormat('dd MMM yyyy');
                  final from = controller.fromDate != null
                      ? dateFormat.format(controller.fromDate!)
                      : '...';
                  final to = controller.toDate != null
                      ? dateFormat.format(controller.toDate!)
                      : '...';
                  filterParts.add('$from - $to');
                }

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.03,
                    vertical: height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: AppText(
                          text: filterParts.join(' | '),
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.primaryBlueColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          controller.clearFilters();
                          controller.fetchInvoices(context: context);
                        },
                        child: Row(
                          children: [
                            Icon(
                              Icons.clear,
                              size: 16,
                              color: AppColors.primaryBlueColor,
                            ),
                            const SizedBox(width: 4),
                            AppText(
                              text: 'Clear',
                              style: appTextStyle(
                                12,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Overview cards
            Consumer<InvoiceController>(
              builder: (context, controller, child) {
                final totalInvoices = controller.invoices.length;
                final totalAmount = controller.invoices.fold<double>(
                  0,
                  (sum, inv) => sum + (inv.totalAmount ?? 0),
                );
                final formatter = NumberFormat('#,##,###.##', 'en_IN');

                return Row(
                  spacing: isTablet ? 12 : width * 0.018,
                  children: [
                    Expanded(
                      child: _overviewWidget(
                        count: totalInvoices.toString(),
                        title: "Total Invoices",
                        countColor: AppColors.primaryTextColor,
                      ),
                    ),
                    Expanded(
                      child: _overviewWidget(
                        count: '₹${formatter.format(totalAmount)}',
                        countColor: AppColors.green,
                        title: "Total Amount",
                      ),
                    ),
                  ],
                );
              },
            ),

            // Invoice list
            Expanded(
              child: Consumer<InvoiceController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const SizedBox.shrink();
                  }
                  return controller.invoices.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: "No invoices found",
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
                          onRefresh: () => controller.fetchInvoices(
                            context: context,
                            showLoader: false,
                          ),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: isTablet
                            ? GridView.builder(
                                padding: EdgeInsets.only(bottom: 40),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: isLandscape ? 2 : 1,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 130,
                                ),
                                itemCount: controller.invoices.length,
                                itemBuilder: (context, index) {
                                  final invoice = controller.invoices[index];
                                  return GestureDetector(
                                    onTap: () async {
                                      final billNo = invoice.invoiceNumber;
                                      if (billNo != null && billNo.isNotEmpty) {
                                        final result = await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                EditInvoiceScreen(
                                              invoiceId: billNo,
                                              isKotModule: _isKotModule,
                                            ),
                                          ),
                                        );
                                        if (mounted) {
                                          controller.fetchInvoices(
                                            context: context,
                                            showLoader: false,
                                          );
                                        }
                                      }
                                    },
                                    child: _invoiceWidget(
                                      context: context,
                                      invoice: invoice,
                                      isTablet: isTablet,
                                      showDelete: true,
                                      onDelete: () {
                                        _showDeleteConfirmDialog(
                                          context, invoice, controller,
                                        );
                                      },
                                    ),
                                  );
                                },
                              )
                            : ListView.builder(
                            padding: EdgeInsets.only(bottom: height * 0.1),
                            itemCount: controller.invoices.length,
                            itemBuilder: (context, index) {
                              final invoice = controller.invoices[index];
                              return Padding(
                                padding: EdgeInsets.only(top: height * 0.015),
                                child: GestureDetector(
                                  onTap: () async {
                                    final billNo = invoice.invoiceNumber;
                                    if (billNo != null && billNo.isNotEmpty) {
                                      final result = await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              EditInvoiceScreen(
                                            invoiceId: billNo,
                                            isKotModule: _isKotModule,
                                          ),
                                        ),
                                      );
                                      // Refresh list when returning from edit/invoice screen
                                      if (mounted) {
                                        controller.fetchInvoices(
                                          context: context,
                                          showLoader: false,
                                        );
                                      }
                                    }
                                  },
                                  child: _invoiceWidget(
                                    context: context,
                                    invoice: invoice,
                                    isTablet: isTablet,
                                    showDelete: true,
                                    onDelete: () {
                                      _showDeleteConfirmDialog(
                                        context,
                                        invoice,
                                        controller,
                                      );
                                    },
                                  ),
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

  void _showDeleteConfirmDialog(
    BuildContext context,
    dynamic invoice,
    InvoiceController controller,
  ) {
    final posSaleController = Provider.of<PosSaleController>(
      context,
      listen: false,
    );
    if (!posSaleController.canEditInvoice()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('You do not have permission to delete invoices'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 28,
            ),
            SizedBox(width: 10),
            Text(
              'Delete Invoice',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete invoice ${invoice.invoiceNumber ?? ''}? This action cannot be undone.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.primaryTextColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.hintTextColor,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final invoiceId = invoice.id;
              if (invoiceId != null) {
                final deleted = await controller.deleteInvoice(
                  context: context,
                  invoiceId: invoiceId,
                );
                if (deleted && mounted) {
                  controller.fetchInvoices(
                    context: context,
                    showLoader: false,
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Delete',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overviewWidget({
    required String title,
    required String count,
    required Color countColor,
  }) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(8),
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
          vertical: isTablet ? 14 : height * 0.02,
          horizontal: isTablet ? 14 : width * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: isTablet ? 8 : height * 0.015,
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appTextStyle(16, FontWeight.w600, countColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _invoiceWidget({
    required BuildContext context,
    required dynamic invoice,
    bool isTablet = false,
    bool showDelete = true,
    required VoidCallback onDelete,
  }) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    final amount = invoice.totalAmount ?? 0.0;
    final formatter = NumberFormat('#,##,###.##', 'en_IN');
    final formattedAmount = formatter.format(amount);

    String formattedDate = invoice.date ?? '';
    if (formattedDate.isNotEmpty) {
      try {
        final date = DateTime.parse(formattedDate);
        formattedDate = DateFormat('dd MMM yyyy').format(date);
      } catch (_) {}
    }

    final customerName = invoice.customerName ?? '';

    return Container(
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
          horizontal: isTablet ? 14 : width * 0.02,
          vertical: isTablet ? 10 : height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isTablet ? 6 : height * 0.01,
          children: [
            // Invoice icon + number + date
            Row(
              spacing: isTablet ? 10 : width * 0.02,
              children: [
                Container(
                  height: isTablet ? 44 : height * 0.055,
                  width: isTablet ? 44 : width * 0.14,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.receipt,
                      height: isTablet ? 24 : width * 0.07,
                      width: isTablet ? 24 : width * 0.07,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: height * 0.0005,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: invoice.invoiceNumber ?? '-',
                        style: appTextStyle(
                          16,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.visible,
                      ),
                      AppText(
                        text: formattedDate,
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ),
                if (showDelete)
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert,
                    color: AppColors.mediumGrey,
                    size: 22,
                  ),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Delete Invoice',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Customer name row
            if (customerName.isNotEmpty)
              Row(
                spacing: isTablet ? 8 : width * 0.02,
                children: [
                  Icon(
                    Icons.person_outline,
                    size: isTablet ? 18 : width * 0.045,
                    color: AppColors.mediumGrey,
                  ),
                  Expanded(
                    child: AppText(
                      text: customerName,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.mediumGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            // Bottom stats
            Row(
              children: [
                AppText(
                  text: "Total Amount",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: '₹$formattedAmount',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.green,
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
