import 'package:flutter/material.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'controller/vender_controller.dart';
import 'widgets/add_vendor_dialog.dart';
import 'widgets/update_vendor_dialog.dart';
import 'widgets/vendor_detail_dialog.dart';

class VenderScreen extends StatefulWidget {
  const VenderScreen({Key? key}) : super(key: key);

  @override
  State<VenderScreen> createState() => _VenderScreenState();
}

class _VenderScreenState extends State<VenderScreen> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadVendors();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVendors() async {
    final controller = Provider.of<VenderController>(context, listen: false);
    await controller.getVendors(context: context);
  }

  void _showDeleteConfirmDialog(
    BuildContext context,
    String vendorId,
    String vendorName,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          title: AppText(
            text: 'Delete Vendor',
            style: appTextStyle(
              18,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          content: AppText(
            text: 'Are you sure you want to delete "$vendorName"?',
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
                final controller = Provider.of<VenderController>(
                  context,
                  listen: false,
                );
                controller.deleteVendor(vendorId: vendorId, context: context);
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
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        backgroundColor: AppColors.whiteColor,
        centerTitle: true,
        title: "Vendors",
        showBackButton: true,
      ),

      floatingActionButton: Consumer<ItemsController>(
        builder: (context, itemsController, child) {
          final canAddVendor =
              itemsController.getAllPermissions.isNotEmpty &&
              itemsController.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'ADD_VENDOR' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!canAddVendor) {
            return const SizedBox.shrink();
          }

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () {
              if (isTablet) {
                showDialog(
                  context: context,
                  builder: (context) => const AddVendorDialog(),
                );
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => const AddVendorDialog(),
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
                      hintText: 'Search Vendors...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        final controller = Provider.of<VenderController>(
                          context,
                          listen: false,
                        );
                        controller.searchVendors(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        final controller = Provider.of<VenderController>(
                          context,
                          listen: false,
                        );
                        controller.clearSearch();
                      },
                    ),
                  ),
                ),
                //filter box
                //   Container(
                //     height: height * 0.06,
                //     width: width * 0.12,
                //     margin: EdgeInsets.only(left: width * 0.03),
                //     padding: EdgeInsets.symmetric(
                //       horizontal: width * 0.03,
                //       vertical: height * 0.012,
                //     ),
                //     decoration: BoxDecoration(
                //       color: AppColors.whiteColor,
                //       borderRadius: BorderRadius.circular(12),
                //       boxShadow: [
                //         BoxShadow(
                //           color: Colors.black.withOpacity(0.05),
                //           blurRadius: 10,
                //           offset: const Offset(0, 4),
                //           spreadRadius: 0,
                //         ),
                //       ],
                //       border: Border.all(
                //         color: AppColors.primaryBlueColor,
                //         width: 1,
                //       ),
                //     ),
                //     child: Center(
                //       child: Image.asset(
                //         AppAssets.filter,
                //         height: height * 0.023,
                //       ),
                //     ),
                //   ),
                //end filter box
              ],
            ),
            Expanded(
              child: Consumer<VenderController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return SizedBox.shrink();
                  }
                  return controller.filteredVendors.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.storefront_outlined,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: "No vendors found",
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
                              controller.refreshVendors(context: context),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: isTablet && isLandscape
                              ? GridView.builder(
                                  padding: EdgeInsets.only(top: 12, bottom: height * 0.1),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 3.5,
                                  ),
                                  itemCount: controller.filteredVendors.length,
                                  itemBuilder: (context, index) {
                                    final vendor = controller.filteredVendors[index];
                                    return GestureDetector(
                                      onTap: () => _showVendorDetail(context, vendor, isTablet),
                                      child: _buildVendorCard(
                                        context: context,
                                        vendor: vendor,
                                        isTablet: isTablet,
                                        isGridMode: true,
                                      ),
                                    );
                                  },
                                )
                              : ListView.builder(
                            padding: EdgeInsets.only(bottom: height * 0.1),
                            itemCount: controller.filteredVendors.length,
                            itemBuilder: (context, index) {
                              final vendor = controller.filteredVendors[index];
                              return Padding(
                                padding: EdgeInsets.only(top: height * 0.015),
                                child: GestureDetector(
                                  onTap: () => _showVendorDetail(context, vendor, isTablet),
                                  child: _buildVendorCard(
                                    context: context,
                                    vendor: vendor,
                                    isTablet: isTablet,
                                    isGridMode: false,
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

  void _showVendorDetail(BuildContext context, dynamic vendor, bool isTablet) {
    final detailWidget = VendorDetailDialog(
      vendorCode: vendor.vendorCode ?? 'N/A',
      vendorName: vendor.contactPerson ?? 'N/A',
      vendorCompanyName: vendor.vendorName ?? 'N/A',
      vendorNumber: vendor.mobileNumber ?? 'N/A',
      emailId: vendor.email ?? 'N/A',
      address: vendor.address ?? 'N/A',
      gstNumber: vendor.gstNumber ?? 'N/A',
      openingBalance: vendor.openingBalance?.toString() ?? '0',
      currentBalance: vendor.currentBalance?.toString() ?? '0',
      creditLimit: vendor.creditLimit?.toString() ?? '0',
      bankName: vendor.bankName ?? 'N/A',
      accountNumber: vendor.accountNumber ?? 'N/A',
      ifscCode: vendor.ifscCode ?? 'N/A',
      vendorType: vendor.vendorType ?? 'N/A',
    );
    if (isTablet) {
      showDialog(context: context, builder: (context) => detailWidget);
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (context) => detailWidget,
      );
    }
  }

  Widget _buildVendorCard({
    required BuildContext context,
    required dynamic vendor,
    required bool isTablet,
    required bool isGridMode,
  }) {
    var width = MediaQuery.of(context).size.width;
    final id = vendor.id?.toString() ?? 'N/A';
    final venderCode = vendor.vendorCode ?? 'N/A';
    final venderName = vendor.contactPerson ?? 'N/A';
    final vendorCompanyName = vendor.vendorName ?? 'N/A';
    final vendorNumber = vendor.mobileNumber ?? 'N/A';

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
                      text: vendorCompanyName.isNotEmpty
                          ? vendorCompanyName[0].toUpperCase()
                          : 'V',
                      style: appTextStyle(18, FontWeight.w700, Colors.white),
                    ),
                  ),
                ),
                SizedBox(width: isTablet ? 12 : width * 0.03),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: vendorCompanyName,
                        style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2),
                      AppText(
                        text: venderCode,
                        style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: Icon(Icons.more_vert_outlined, color: AppColors.mediumGrey, size: 20),
                    color: AppColors.whiteColor,
                    onSelected: (String value) {
                      if (value == 'edit') {
                        if (isTablet) {
                          showDialog(
                            context: context,
                            builder: (context) => UpdateVendorDialog(vendor: vendor),
                          );
                        } else {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (context) => UpdateVendorDialog(vendor: vendor),
                          );
                        }
                      } else if (value == 'delete') {
                        _showDeleteConfirmDialog(context, id, vendorCompanyName);
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      final itemsController = context.read<ItemsController>();
                      final canEditVendor =
                          itemsController.getAllPermissions.isNotEmpty &&
                          itemsController.getAllPermissions[0].permissions?.any(
                                (permission) =>
                                    permission.permissionCode == 'EDIT_VENDOR' &&
                                    permission.isGranted == true,
                              ) ==
                              true;
                      final canDeleteVendor =
                          itemsController.getAllPermissions.isNotEmpty &&
                          itemsController.getAllPermissions[0].permissions?.any(
                                (permission) =>
                                    permission.permissionCode == 'DELETE_VENDOR' &&
                                    permission.isGranted == true,
                              ) ==
                              true;

                      return [
                        if (canEditVendor)
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, color: AppColors.primaryBlueColor),
                                SizedBox(width: 8),
                                AppText(
                                  text: 'Edit',
                                  style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                                ),
                              ],
                            ),
                          ),
                        if (canDeleteVendor)
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 8),
                                AppText(
                                  text: 'Delete',
                                  style: appTextStyle(14, FontWeight.w500, Colors.red),
                                ),
                              ],
                            ),
                          ),
                      ];
                    },
                  ),
                ),
              ],
            ),
            if (isGridMode) const Spacer(),
            if (venderName != 'N/A' && venderName.isNotEmpty || vendorNumber != 'N/A' && vendorNumber.isNotEmpty) ...[
              Divider(thickness: 1, color: Colors.grey.withOpacity(0.2)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (venderName != 'N/A' && venderName.isNotEmpty)
                    AppText(
                      text: "Name : $venderName",
                      style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                  if (vendorNumber != 'N/A' && vendorNumber.isNotEmpty)
                    AppText(
                      text: "Phone : $vendorNumber",
                      style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
