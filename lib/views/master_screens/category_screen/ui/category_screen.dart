import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/ui/category_item_screen.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/widgets/edit_category_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/widgets/add_category_dialog.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  late CategoryController _categoryController;

  @override
  void initState() {
    super.initState();
    _categoryController = context.read<CategoryController>();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final categoryController = context.read<CategoryController>();
      final branchController = context.read<BranchController>();

      // Fetch branches first
      await branchController.getBranches(context: context);

      if (!mounted) return;

      // Set first branch as selected if available
      if (branchController.branches.isNotEmpty) {
        categoryController.setSelectedBranchId(branchController.branches.first.id);
      }

      // Then fetch categories
      await categoryController.fetchAllCategory(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _categoryController.resetSearchOnDispose();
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
        centerTitle: false,
        title: "Category",
        showBackButton: true,
        actions: [
          // Branch Selector
          Consumer2<BranchController, CategoryController>(
            builder: (context, branchController, categoryController, child) {
              final selectedBranchId = categoryController.selectedBranchId;
              return Container(
                margin: EdgeInsets.only(right: 12),
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedBranchId,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.store_rounded,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        SizedBox(width: 4),
                        Text(
                          "Branch",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey.shade600,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 16,
                              color: AppColors.primaryBlueColor,
                            ),
                            SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Text(
                          branch.branchName ?? 'Branch',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      categoryController.setSelectedBranchId(value);
                      categoryController.fetchAllCategory(context: context);
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Consumer<ItemsController>(
        builder: (context, itemsController, child) {
          final canAddCategory =
              itemsController.getAllPermissions.isNotEmpty &&
              itemsController.getAllPermissions[0].permissions?.any(
                    (permission) =>
                        permission.permissionCode == 'ADD_CATEGORY' &&
                        permission.isGranted == true,
                  ) ==
                  true;

          if (!canAddCategory) return const SizedBox.shrink();

          return FloatingActionButton(
            backgroundColor: AppColors.primaryBlueColor,
            onPressed: () async {
              final result = isTablet
                  ? await showDialog(
                      context: context,
                      barrierColor: Colors.black.withOpacity(0.4),
                      builder: (context) => const AddCategoryDialog(),
                    )
                  : await showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) => const AddCategoryDialog(),
                    );
              if (result == true && mounted) {
                context.read<CategoryController>().fetchAllCategory(context: context);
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
                      hintText: 'Search Category...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context.read<CategoryController>().searchCategory(
                          value,
                        );
                      },
                      onClear: () {
                        context.read<CategoryController>().clearSearch();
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
                  context.read<CategoryController>().fetchAllCategory(
                    context: context,
                  );
                },
                child: Consumer<CategoryController>(
                  builder: (context, provider, child) {
                    if (provider.isLoading) {
                      return SizedBox.shrink();
                    }

                    if (provider.getAllCategory.isEmpty) {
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
                          ? (provider.getAllCategory.length /
                                  (isLandscape ? 3 : 2))
                              .ceil()
                          : provider.getAllCategory.length,
                      itemBuilder: (context, index) {
                        if (isTablet) {
                          final int cols = isLandscape ? 3 : 2;
                          final int startIndex = index * cols;
                          final List<PosCategory> rowItems = [];
                          for (int c = 0; c < cols; c++) {
                            if (startIndex + c < provider.getAllCategory.length) {
                              rowItems.add(provider.getAllCategory[startIndex + c]);
                            }
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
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
                                                  builder: (context) =>
                                                      CategoryItemScreen(
                                                    categoryId:
                                                        rowItems[c].id ?? 0,
                                                    categoryName:
                                                        rowItems[c].categoryName ??
                                                            "",
                                                  ),
                                                ),
                                              );
                                            },
                                            child: categoryWidget(
                                              context: context,
                                              id: rowItems[c].id ?? 0,
                                              categoryName:
                                                  rowItems[c].categoryName ?? "",
                                              itemCount:
                                                  "${rowItems[c].itemCount ?? 0} Items",
                                              itemNames:
                                                  "Category Code : ${rowItems[c].categoryCode ?? ""}",
                                              isTablet: true,
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        final categoryData = provider.getAllCategory[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CategoryItemScreen(
                                  categoryId: categoryData.id ?? 0,
                                  categoryName: categoryData.categoryName ?? "",
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: EdgeInsets.only(top: height * 0.015),
                            child: categoryWidget(
                              context: context,
                              id: categoryData.id ?? 0,
                              categoryName: categoryData.categoryName ?? "",
                              itemCount: "${categoryData.itemCount ?? 0} Items",
                              itemNames:
                                  "Category Code : ${categoryData.categoryCode ?? ""}",
                              isTablet: false,
                            ),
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

  categoryWidget({
    required context,
    required int id,
    required String categoryName,
    required String itemNames,
    required String itemCount,
    bool isTablet = false,
  }) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final double iconHeight = isTablet ? 52.0 : height * 0.055;
    final double iconWidth = isTablet ? 52.0 : width * 0.14;
    final double nameFontSize = isTablet ? 15.0 : 16.0;
    final double subFontSize = isTablet ? 11.0 : 12.0;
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
          horizontal: isTablet ? 14 : width * 0.01,
          vertical: isTablet ? 14 : height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isTablet ? 10 : height * 0.01,
          children: [
            //icon + name row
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
                    child: Image.asset(AppAssets.dineIn, width: 25),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: isTablet ? 4 : height * 0.005,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: categoryName,
                        style: appTextStyle(
                          nameFontSize,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AppText(
                        text: itemNames,
                        style: appTextStyle(
                          subFontSize,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                          PopupMenuButton(
                            color: Colors.white,
                            onSelected: (value) async {
                              if (value == 'edit') {
                                final bool isTabletCtx =
                                    MediaQuery.of(context).size.width >= 600;
                                final result = isTabletCtx
                                    ? await showDialog(
                                        context: context,
                                        barrierColor:
                                            Colors.black.withOpacity(0.4),
                                        builder: (context) => EditCategoryDialog(
                                          id: id,
                                          categoryName: categoryName,
                                        ),
                                      )
                                    : await showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        builder: (context) => EditCategoryDialog(
                                          id: id,
                                          categoryName: categoryName,
                                        ),
                                      );
                                if (result == true) {
                                  // ignore: use_build_context_synchronously
                                  this.context.read<CategoryController>().fetchAllCategory(context: this.context);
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
                                            'Are you sure you want to delete Category ?',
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
                                        Consumer<CategoryController>(
                                          builder: (context, provider, child) {
                                            return TextButton(
                                              onPressed: () async {
                                                final success = await provider.deleteCategory(
                                                  context: context,
                                                  id: id,
                                                );

                                                if (success) {
                                                  NotifySnackBar.show(
                                                    "Category Deleted Successfully.",
                                                    SnackBarType.Success,
                                                  );

                                                  Navigator.pop(context);
                                                  // Refresh category list
                                                  // ignore: use_build_context_synchronously
                                                  this.context.read<CategoryController>().fetchAllCategory(context: this.context);
                                                } else {
                                                  Navigator.pop(context);
                                                  NotifySnackBar.show(
                                                    provider.errorMessage ?? "Failed to delete",
                                                    SnackBarType.Fail,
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
                              final canEditCategory =
                                  itemsController.getAllPermissions.isNotEmpty &&
                                  itemsController.getAllPermissions[0].permissions?.any(
                                        (permission) =>
                                            permission.permissionCode == 'EDIT_CATEGORY' &&
                                            permission.isGranted == true,
                                      ) ==
                                      true;
                              final canDeleteCategory =
                                  itemsController.getAllPermissions.isNotEmpty &&
                                  itemsController.getAllPermissions[0].permissions?.any(
                                        (permission) =>
                                            permission.permissionCode == 'DELETE_CATEGORY' &&
                                            permission.isGranted == true,
                                      ) ==
                                      true;
                              return [
                                if (canEditCategory)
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
                                if (canDeleteCategory)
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                //item count
                Row(
                  children: [
                    Image.asset(AppAssets.items, width: 14),
                    SizedBox(width: isTablet ? 8 : width * 0.02),
                    AppText(
                      text: itemCount,
                      style: appTextStyle(
                        infoFontSize,
                        FontWeight.w600,
                        AppColors.mediumGrey,
                      ),
                    ),
                  ],
                ),
                //amount
                
              ],
            ),
          ],
        ),
      ),
    );
  }
}
