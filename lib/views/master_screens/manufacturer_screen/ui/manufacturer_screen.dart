import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/widgets/edit_manufacture_dialog.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/widgets/add_manufacturer_dialog.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ManufacturerScreen extends StatefulWidget {
  const ManufacturerScreen({super.key});

  @override
  State<ManufacturerScreen> createState() => _ManufacturerScreenState();
}

class _ManufacturerScreenState extends State<ManufacturerScreen> {
  final TextEditingController _searchController = TextEditingController();
  late ManufactureController _manufactureController;

  @override
  void initState() {
    super.initState();
    _manufactureController = context.read<ManufactureController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _manufactureController.fetchAllManufacturer(
        context: context,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manufactureController.resetSearchOnDispose();
    super.dispose();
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
        title: "Manufacturer",
        showBackButton: true,
      ),
      floatingActionButton: Consumer<ItemsController>(
        builder: (context, itemsController, child) {
          final canAddManufacturer =
              itemsController.getAllPermissions.isNotEmpty &&
              itemsController.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'ADD_MANUFACTURER' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!canAddManufacturer) return const SizedBox.shrink();

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () {
              if (isTablet) {
                showDialog(
                  context: context,
                  barrierColor: Colors.black.withOpacity(0.4),
                  builder: (context) => const AddManufacturerDialog(),
                );
              } else {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const AddManufacturerDialog(),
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
          spacing: isTablet ? 16 : height * 0.018,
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
                      hintText: 'Search Manufacturers...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<ManufactureController>().searchManufacturer(
                          value,
                        );
                      },
                      onClear: () {
                        context.read<ManufactureController>().clearSearch();
                      },
                    ),
                  ),
                ),
               ],
            ),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryBlueColor,
                onRefresh: () async {
                  context.read<ManufactureController>().fetchAllManufacturer(
                    context: context,
                  );
                },
                child: Consumer<ManufactureController>(
                  builder: (context, provider, child) {
                    if (provider.isLoading) {
                      return SizedBox.shrink();
                    }

                    if (provider.getAllManufacture.isEmpty) {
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

                    return ListView.builder(
                      itemCount: isTablet
                          ? (provider.getAllManufacture.length /
                                  (isLandscape ? 3 : 2))
                              .ceil()
                          : provider.getAllManufacture.length,
                      itemBuilder: (context, index) {
                        if (isTablet) {
                          final int cols = isLandscape ? 3 : 2;
                          final int startIndex = index * cols;
                          final List<GetAllManufacture> rowItems = [];
                          for (int c = 0; c < cols; c++) {
                            if (startIndex + c <
                                provider.getAllManufacture.length) {
                              rowItems.add(provider.getAllManufacture[startIndex + c]);
                            }
                          }
                          return Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int c = 0; c < cols; c++) ...[
                                  if (c > 0) const SizedBox(width: 12),
                                  Expanded(
                                    child: c < rowItems.length
                                        ? manufacturerWidget(
                                            context: context,
                                            id: rowItems[c].id ?? 0,
                                            manufacturerName:
                                                rowItems[c].name?.capitalizeFirst() ?? '',
                                            manufacturerCode:
                                                rowItems[c].code ?? '',
                                            email: rowItems[c].email ?? '',
                                            phone: rowItems[c].phone ?? '',
                                            isTablet: isTablet,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        final AllManufactureData =
                            provider.getAllManufacture[index];
                        return Padding(
                          padding: EdgeInsets.only(top: height * 0.015),
                          child: manufacturerWidget(
                            context: context,
                            id: AllManufactureData.id ?? 0,
                            manufacturerName:
                                AllManufactureData.name?.capitalizeFirst() ?? '',
                            manufacturerCode: AllManufactureData.code ?? '',
                            email: AllManufactureData.email ?? '',
                            phone: AllManufactureData.phone ?? '',
                            isTablet: false,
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
    );
  }

  manufacturerWidget({
    required context,
    required int id,
    required String manufacturerName,
    required String manufacturerCode,
    required String email,
    required String phone,
    bool isTablet = false,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final double iconHeight = isTablet ? 52.0 : height * 0.055;
    final double iconWidth = isTablet ? 52.0 : width * 0.14;
    final double nameFontSize = isTablet ? 15.0 : 16.0;
    final double codeFontSize = isTablet ? 13.0 : 14.0;
    final double infoFontSize = isTablet ? 13.0 : 14.0;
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
          horizontal: isTablet ? 14 : width * 0.03,
          vertical: isTablet ? 14 : height * 0.015,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isTablet ? 10 : height * 0.01,
          children: [
            //dine in image
            Row(
              spacing: isTablet ? 12 : width * 0.02,
              children: [
                Container(
                  height: iconHeight,
                  width: iconWidth,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Image.asset(
                      AppAssets.customers,
                      color: AppColors.primaryBlueColor,
                      width: 26,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: isTablet ? 4 : height * 0.005,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        spacing: isTablet ? 8 : width * 0.02,
                        children: [
                          //manufacturer name
                          Expanded(
                            child: AppText(
                              text: manufacturerName,
                              style: appTextStyle(
                                nameFontSize,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          //code
                          AppText(
                            text: manufacturerCode,
                            style: appTextStyle(
                              codeFontSize,
                              FontWeight.w600,
                              AppColors.mediumGrey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                          PopupMenuButton(
                            color: Colors.white,
                            onSelected: (value) {
                              if (value == 'edit') {
                                if (isTablet) {
                                  showDialog(
                                    context: context,
                                    barrierColor: Colors.black.withOpacity(0.4),
                                    builder: (context) => EditManufactureDialog(
                                      id: id,
                                      manufacturerName: manufacturerName,
                                      email: email,
                                      phone: phone,
                                    ),
                                  );
                                } else {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (context) => EditManufactureDialog(
                                      id: id,
                                      manufacturerName: manufacturerName,
                                      email: email,
                                      phone: phone,
                                    ),
                                  );
                                }
                              } else if (value == 'delete') {
                                showDialog(
                                  context: context,
                                  builder: (context) {
                                    return AlertDialog(
                                      backgroundColor: AppColors.whiteColor,
                                      title: AppText(
                                        text: "Delete Category",
                                        style: appTextStyle(
                                          18,
                                          FontWeight.w700,
                                          AppColors.primaryTextColor,
                                        ),
                                      ),
                                      content: AppText(
                                        text:
                                            'Are you sure you want to delete Manufacturer ?',
                                        style: appTextStyle(
                                          14,
                                          FontWeight.w500,
                                          AppColors.mediumGrey,
                                        ),
                                        maxLines: null,
                                        overflow: TextOverflow.visible,
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                          },
                                          child: AppText(
                                            text: "Cancel",
                                            style: appTextStyle(
                                              14,
                                              FontWeight.w600,
                                              AppColors.mediumGrey,
                                            ),
                                          ),
                                        ),
                                        Consumer<ManufactureController>(
                                          builder: (context, provider, child) {
                                            return TextButton(
                                              onPressed: () async {
                                                await provider.deleteManufacture(
                                                  context: context,
                                                  id: id,
                                                );

                                                if (provider.errorMessage ==
                                                    null) {
                                                  NotifySnackBar.show(
                                                    "Manufacturer Deleted Successfully",
                                                    SnackBarType.Success,
                                                  );

                                                  Navigator.pop(context);
                                                } else {
                                                  NotifySnackBar.show(
                                                    provider.errorMessage!,
                                                    SnackBarType.Success,
                                                  );
                                                }
                                              },
                                              child: AppText(
                                                text: "Delete",
                                                style: appTextStyle(
                                                  14,
                                                  FontWeight.w600,
                                                  Colors.red,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    );
                                  },
                                );
                              }
                            },
                            itemBuilder: (BuildContext context) {
                              final itemsController = context.read<ItemsController>();
                              final canEditManufacturer =
                                  itemsController.getAllPermissions.isNotEmpty &&
                                  itemsController.getAllPermissions[0].permissions?.any(
                                        (permission) =>
                                            permission.permissionCode == 'EDIT_MANUFACTURER' &&
                                            permission.isGranted == true,
                                      ) ==
                                      true;
                              final canDeleteManufacturer =
                                  itemsController.getAllPermissions.isNotEmpty &&
                                  itemsController.getAllPermissions[0].permissions?.any(
                                        (permission) =>
                                            permission.permissionCode == 'DELETE_MANUFACTURER' &&
                                            permission.isGranted == true,
                                      ) ==
                                      true;
                              return [
                                if (canEditManufacturer)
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
                                if (canDeleteManufacturer)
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
                              ];
                            },
                            child: Icon(Icons.more_vert_outlined),
                          ),
                      
              
              ],
            ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: isTablet ? 8 : width * 0.025,
              children: [
                Image.asset(
                  AppAssets.email,
                  height: isTablet ? 14 : height * 0.013,
                  color: AppColors.mediumGrey,
                ),
                Expanded(
                  child: AppText(
                    text: email.isNotEmpty ? email : 'Not provided',
                    style: appTextStyle(
                      infoFontSize,
                      email.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: isTablet ? 8 : width * 0.02,
              children: [
                Icon(
                  Icons.phone_outlined,
                  size: isTablet ? 18 : height * 0.022,
                  color: AppColors.mediumGrey,
                ),
                AppText(
                  text: phone.isNotEmpty ? phone : 'Not provided',
                  style: appTextStyle(
                    infoFontSize,
                    phone.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                    AppColors.mediumGrey,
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
