import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/widgets/add_customer_dialog.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/widgets/update_customer_dialog.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/widgets/customer_detail_dialog.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/widgets/customer_filter_dialog.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:provider/provider.dart';

import '../../../utils/app_colors.dart';
import '../../../utils/app_text_styles.dart';
import '../../../widgets/search_field_widget.dart';

class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final customerController = context.read<CustomerController>();
      customerController.clearFilters();
      await customerController.loadBranches();
      await _loadCustomers();
       context.read<ItemsController>().fetchAllPermissions(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    final controller = Provider.of<CustomerController>(context, listen: false);
    await controller.getCustomers(context: context);
  }

  Future<void> _showFilterDialog() async {
    final controller = Provider.of<CustomerController>(context, listen: false);
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    final filterWidget = CustomerFilterDialog(
      branches: controller.branches,
      initialBranch: controller.selectedBranch != null
          ? controller.branches
              .firstWhere(
                (b) => b['id'].toString() == controller.selectedBranch,
                orElse: () => {'name': 'All Branches'},
              )['name']
              .toString()
          : null,
    );

    final Map<String, dynamic>? result;
    if (isTablet) {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => filterWidget,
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
        return;
      }
      controller.applyFilters(branch: result['branch']);
    }
  }

  void _showDeleteConfirmDialog(
    BuildContext context,
    String id,
    String customerName,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: AppText(
            text: 'Delete Customer',
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: AppText(
            text: 'Are you sure you want to delete "$customerName"?',
            style: appTextStyle(
              14,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
            maxLines: null,
            overflow: TextOverflow.visible,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                final controller = Provider.of<CustomerController>(
                  context,
                  listen: false,
                );
                controller.deleteCustomer(customerId: id, context: context);
              },
              child: AppText(
                text: 'Delete',
                style: appTextStyle(14, FontWeight.w600, Colors.red),
              ),
            ),
          ],
        );
      },
    );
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
        title: "Customers",
        showBackButton: true,
      ),
      floatingActionButton: Consumer<ItemsController>(
        builder: (context, provider, child) {
          final canAddCustomer =
              provider.getAllPermissions.isNotEmpty &&
              provider.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'ADD_CUSTOMER' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!canAddCustomer) return const SizedBox.shrink();

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () {
              final isTablet = MediaQuery.of(context).size.shortestSide > 600;
              if (isTablet) {
                showDialog(
                  context: context,
                  builder: (context) => const AddCustomerDialog(),
                );
              } else {
                showModalBottomSheet(
                  context: context,
                  builder: (context) => const AddCustomerDialog(),
                  isScrollControlled: true,
                );
              }
            },
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 16 : height * 0.015,
          horizontal: isTablet ? 24 : width * 0.05,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: isTablet ? 50 : height * 0.06,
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
                        final controller = Provider.of<CustomerController>(
                          context,
                          listen: false,
                        );
                        controller.searchCustomers(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        final controller = Provider.of<CustomerController>(
                          context,
                          listen: false,
                        );
                        controller.clearSearch();
                      },
                    ),
                  ),
                ),
                //filter box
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
            SizedBox(height: isTablet ? 16 : height * 0.018),
            // Filter indicator
            Consumer<CustomerController>(
              builder: (context, controller, child) {
                if (!controller.hasActiveFilters) return SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.only(bottom: isTablet ? 16 : height * 0.018),
                  child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 12 : width * 0.03,
                    vertical: isTablet ? 8 : height * 0.008,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Filters applied',
                        style: appTextStyle(
                          12,
                          FontWeight.w500,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          controller.clearFilters();
                        },
                        child: Row(
                          children: [
                            Icon(
                              Icons.clear,
                              size: 16,
                              color: AppColors.primaryBlueColor,
                            ),
                            SizedBox(width: 4),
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
                  ),
                );
              },
            ),
            Consumer<CustomerController>(
              builder: (context, controller, child) {
                final totalCustomers = controller.filteredCustomers.length;
                final totalOutstanding = controller.filteredCustomers.fold<num>(
                  0,
                  (sum, customer) => sum + (customer.outstandingBalance ?? 0),
                );

                return Row(
                  children: [
                    Expanded(
                      child: overviewWidget(
                        count: totalCustomers.toString(),
                        title: "Total Customers",
                        countColor: AppColors.primaryTextColor,
                        isTablet: isTablet,
                      ),
                    ),
                    SizedBox(width: isTablet ? 16 : width * 0.018),
                    Expanded(
                      child: overviewWidget(
                        count: totalOutstanding.toStringAsFixed(2),
                        countColor: AppColors.yellow,
                        title: "Total Outstanding",
                        isTablet: isTablet,
                      ),
                    ),
                  ],
                );
              },
            ),
            SizedBox(height: isTablet ? 16 : height * 0.018),
            Expanded(
              child: Consumer<CustomerController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return SizedBox.shrink();
                  }
                  return controller.filteredCustomers.isEmpty
                      ? Center(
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
                                text: "No customers found",
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.mediumGrey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : isTablet && isLandscape
                      ? RefreshIndicator(
                          onRefresh: () =>
                              controller.refreshCustomers(context: context),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: GridView.builder(
                            padding: EdgeInsets.only(bottom: height * 0.1),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 0,
                              childAspectRatio: 3.2,
                            ),
                            itemCount: controller.filteredCustomers.length,
                            itemBuilder: (context, index) {
                              final customer =
                                  controller.filteredCustomers[index];
                              return _buildCustomerCard(customer, height, width, isTablet, isGridMode: true);
                            },
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              controller.refreshCustomers(context: context),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: ListView.builder(
                            padding: EdgeInsets.only(bottom: height * 0.1),
                            itemCount: controller.filteredCustomers.length,
                            itemBuilder: (context, index) {
                              final customer =
                                  controller.filteredCustomers[index];
                              return _buildCustomerCard(customer, height, width, isTablet, isGridMode: false);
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

  Widget _buildCustomerCard(dynamic customer, double height, double width, bool isTablet, {bool isGridMode = false}) {
    return Padding(
      padding: EdgeInsets.only(top: isGridMode ? 0 : height * 0.015),
      child: GestureDetector(
        onTap: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (context) => CustomerDetailDialog(
              customerName: customer.name ?? 'N/A',
              customerCode: customer.customersId ?? '#${customer.id}',
              phoneNumber: customer.mobileNumber ?? 'N/A',
              emailId: customer.email ?? 'N/A',
              address: customer.location ?? 'N/A',
              creditLimit: customer.creditLimit?.toStringAsFixed(2) ?? '0',
              totalPurchases: customer.totalPurchases?.toStringAsFixed(2) ?? '0',
              gstin: customer.gstin ?? 'N/A',
            ),
          );
        },
        child: customersWidget(
          context: context,
          customerName: customer.name ?? 'N/A',
          customerCode: customer.customersId ?? '#${customer.id}',
          email: customer.email ?? 'N/A',
          phoneNumber: customer.mobileNumber ?? 'N/A',
          creditLimit: customer.creditLimit?.toStringAsFixed(2) ?? '0',
          totalPurchases: customer.totalPurchases?.toStringAsFixed(2) ?? '0',
          id: customer.id.toString(),
          gstin: customer.gstin,
          isTablet: isTablet,
          isGridMode: isGridMode,
        ),
      ),
    );
  }

  overviewWidget({
    required String title,
    required String count,
    required Color countColor,
    bool isTablet = false,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Container(
      width: width,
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
          vertical: isTablet ? 12 : height * 0.02,
          horizontal: isTablet ? 12 : width * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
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
            SizedBox(height: isTablet ? 8 : height * 0.015),
            AppText(
              text: count,
              style: appTextStyle(16, FontWeight.w600, countColor),
            ),
          ],
        ),
      ),
    );
  }

  customersWidget({
    required context,
    required String customerName,
    required String customerCode,
    required String id,
    required String email,
    required String phoneNumber,
    required String creditLimit,
    required String totalPurchases,
    String? gstin,
    bool isTablet = false,
    bool isGridMode = false,
  }) {
    var width = MediaQuery.of(context).size.width;
    return Container(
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
      child: Padding(
        padding: EdgeInsets.all(isTablet ? 16 : width * 0.04),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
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
                      text: customerName.isNotEmpty
                          ? customerName[0].toUpperCase()
                          : 'C',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        Colors.white,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: isTablet ? 12 : width * 0.03),

                // Customer Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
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
                          if (gstin != null && gstin.isNotEmpty)
                            Container(
                              margin: EdgeInsets.only(left: isTablet ? 8 : width * 0.02),
                              padding: EdgeInsets.symmetric(
                                horizontal: isTablet ? 8 : width * 0.02,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lightGrey,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: AppText(
                                text: 'GST',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 2),
                      AppText(
                        text: customerCode,
                        style: appTextStyle(
                          11,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            Icons.phone,
                            size: 12,
                            color: AppColors.mediumGrey,
                          ),
                          SizedBox(width: 4),
                          AppText(
                            text: phoneNumber,
                            style: appTextStyle(
                              11,
                              FontWeight.w500,
                              AppColors.mediumGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Popup Menu
                Consumer<ItemsController>(
                  builder: (context, provider, child) {
                    final canEditCustomer =
                        provider.getAllPermissions.isNotEmpty &&
                        provider.getAllPermissions[0].permissions?.any(
                              (permission) =>
                                  permission.permissionCode == 'EDIT_CUSTOMER' &&
                                  permission.isGranted == true,
                            ) ==
                            true;
                    final canDeleteCustomer =
                        provider.getAllPermissions.isNotEmpty &&
                        provider.getAllPermissions[0].permissions?.any(
                              (permission) =>
                                  permission.permissionCode == 'DELETE_CUSTOMER' &&
                                  permission.isGranted == true,
                            ) ==
                            true;

                    if (!canEditCustomer && !canDeleteCustomer) {
                      return const SizedBox.shrink();
                    }

                    return SizedBox(
                      width: 24,
                      height: 24,
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.more_vert_outlined,
                          color: AppColors.mediumGrey,
                          size: 20,
                        ),
                        color: AppColors.whiteColor,
                        onSelected: (String value) {
                          if (value == 'edit') {
                            final customerController =
                                Provider.of<CustomerController>(
                                  context,
                                  listen: false,
                                );
                            try {
                              final customer = customerController.allCustomers
                                  .firstWhere(
                                    (c) =>
                                        c.id.toString() == id ||
                                        (c.customersId != null &&
                                            c.customersId == customerCode),
                                  );
                              showModalBottomSheet(
                                context: context,
                                builder: (context) =>
                                    UpdateCustomerDialog(customer: customer),
                                isScrollControlled: true,
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Failed to load customer details'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } else if (value == 'delete') {
                            _showDeleteConfirmDialog(
                                context, id, customerName);
                          }
                        },
                        itemBuilder: (BuildContext context) {
                          final itemsController = context.read<ItemsController>();
                          final canEdit =
                              itemsController.getAllPermissions.isNotEmpty &&
                              itemsController.getAllPermissions[0].permissions?.any(
                                    (permission) =>
                                        permission.permissionCode == 'EDIT_CUSTOMER' &&
                                        permission.isGranted == true,
                                  ) ==
                                  true;
                          final canDelete =
                              itemsController.getAllPermissions.isNotEmpty &&
                              itemsController.getAllPermissions[0].permissions?.any(
                                    (permission) =>
                                        permission.permissionCode == 'DELETE_CUSTOMER' &&
                                        permission.isGranted == true,
                                  ) ==
                                  true;
                          return [
                            if (canEdit)
                              PopupMenuItem<String>(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit,
                                        color: AppColors.primaryBlueColor),
                                    SizedBox(width: 8),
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
                            if (canDelete)
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, color: Colors.red),
                                    SizedBox(width: 8),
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
                          ];
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
            if (isGridMode) const Spacer(),
            Divider(thickness: 1, color: Colors.grey.withOpacity(0.2)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: "Credit : ₹$creditLimit",
                  style: appTextStyle(
                    12,
                    FontWeight.w600,
                    AppColors.yellow,
                  ),
                ),
                AppText(
                  text: "Purchases : ₹$totalPurchases",
                  style: appTextStyle(
                    12,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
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
