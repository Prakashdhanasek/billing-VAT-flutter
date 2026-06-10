import 'dart:io';

import 'package:accounting_flutter/model/request_model/master_request_model/add_item_request_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/plans_pricing_screen.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class QuickAddItemDialog extends StatefulWidget {
  const QuickAddItemDialog({super.key});

  @override
  State<QuickAddItemDialog> createState() => _QuickAddItemDialogState();
}

class _QuickAddItemDialogState extends State<QuickAddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _salesRateController = TextEditingController(text: '0');

  List<PosCategory> _categories = [];
  PosCategory? _selectedCategory;
  List<int> _selectedBranchIds = [];
  bool _selectAllBranches = false;
  int _selectedItemClass = 0; // 0-General, 1-Raw, 2-Service
  bool _isLoading = false;
  bool _isInitialLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    setState(() => _isInitialLoading = true);

    try {
      final branchController =
          Provider.of<BranchController>(context, listen: false);
      if (branchController.branches.isEmpty) {
        await branchController.getBranches(context: context);
      }

      // Auto-select first branch
      if (branchController.branches.isNotEmpty && _selectedBranchIds.isEmpty) {
        _selectedBranchIds = [branchController.branches.first.id!];
      }

      // Load categories
      await _loadCategories();
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _loadCategories() async {
    final itemsController =
        Provider.of<ItemsController>(context, listen: false);
    final categories = await itemsController.getCategories(context: context, forceRefresh: true);
    if (mounted) {
      final filteredCategories = categories.where((c) => c.categoryCode != 'ALL').toList();
      setState(() {
        _categories = filteredCategories;
        // Auto-select "Default" category if available
        final defaultCat = filteredCategories.firstWhere(
          (c) =>
              (c.categoryName ?? '').toLowerCase() == 'default' ||
              (c.categoryName ?? '').toLowerCase() == 'general',
          orElse: () => filteredCategories.isNotEmpty
              ? filteredCategories.first
              : PosCategory(),
        );
        if (defaultCat.id != null) {
          _selectedCategory = defaultCat;
        }
      });
    }
  }

  void _showQuickAddCategoryDialog() {
    final categoryNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: AppText(
            text: 'Quick Add Category',
            style:
                appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: categoryNameController,
              autofocus: true,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              cursorColor: AppColors.primaryBlueColor,
              decoration: InputDecoration(
                labelText: 'Category Name',
                labelStyle: appTextStyle(
                    13, FontWeight.w500, AppColors.primaryBlueColor),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: 'Enter category name',
                hintStyle: appTextStyle(
                    12, FontWeight.w500, AppColors.hintTextColor),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      BorderSide(color: AppColors.borderColor, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      BorderSide(color: AppColors.primaryBlueColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              style: appTextStyle(
                  14, FontWeight.w500, AppColors.primaryTextColor),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Category name is required';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(
                    14, FontWeight.w500, AppColors.primaryBlueColor),
              ),
            ),
            Consumer<CategoryController>(
              builder: (context, categoryProvider, child) {
                return ElevatedButton(
                  onPressed: categoryProvider.isLoading
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          await categoryProvider.addCategory(
                            context: context,
                            categoryName:
                                categoryNameController.text.trim(),
                          );

                          if (categoryProvider.errorMessage == null) {
                            NotifySnackBar.show(
                              'Category added successfully',
                              SnackBarType.Success,
                            );
                            Navigator.pop(dialogContext);
                            // Reload categories and auto-select the new one
                            final categories =
                                await Provider.of<ItemsController>(
                                        context,
                                        listen: false)
                                    .getCategories(context: context, forceRefresh: true);
                            setState(() {
                              _categories = categories.where((c) => c.categoryCode != 'ALL').toList();
                              final newCategory = categories
                                  .where((c) =>
                                      c.categoryName?.toLowerCase() ==
                                      categoryNameController.text
                                          .trim()
                                          .toLowerCase())
                                  .firstOrNull;
                              if (newCategory != null) {
                                _selectedCategory = newCategory;
                              }
                            });
                          } else {
                            Navigator.pop(dialogContext);
                            NotifySnackBar.show(
                              categoryProvider.errorMessage!,
                              SnackBarType.Fail,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                  ),
                  child: categoryProvider.isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : AppText(
                          text: 'Add',
                          style: appTextStyle(
                              14, FontWeight.w600, Colors.white),
                        ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBranchIds.isEmpty) {
      NotifySnackBar.show('Please select a branch', SnackBarType.Fail);
      return;
    }

    if (_selectedCategory == null) {
      NotifySnackBar.show('Please select a category', SnackBarType.Fail);
      return;
    }

    // Check branch-level subscription before saving (skip on iOS)
    if (!Platform.isIOS) {
      final planController = Provider.of<PlanController>(context, listen: false);
      final subscriptionResult = await planController.checkSubscription(context: context);

      if (subscriptionResult != null && subscriptionResult.branchSubscriptions != null) {
        final inactiveBranches = <String>[];
        for (final branchId in _selectedBranchIds) {
          final branchSub = subscriptionResult.branchSubscriptions!.firstWhere(
            (b) => b.branchId == branchId,
            orElse: () => subscriptionResult.branchSubscriptions!.first,
          );

          if (branchSub.hasActiveSubscription != true) {
            inactiveBranches.add(branchSub.branchName ?? 'Branch $branchId');
          }
        }

        if (inactiveBranches.isNotEmpty) {
          if (!mounted) return;
          _showBranchSubscriptionDialog(inactiveBranches);
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    final requestModel = AddItemsRequestModel(
      itemName: _itemNameController.text.trim(),
      categoryId: _selectedCategory!.id,
      itemClass: _selectedItemClass,
      branchIds: _selectedBranchIds,
      purchaseRate: 0,
      salesRate: double.tryParse(_salesRateController.text) ?? 0,
      mrp: 0,
      stock: 0,
      tax: 0,
      salesInclusive: true,
      purchaseInclusive: true,
    );

    final itemsController =
        Provider.of<ItemsController>(context, listen: false);
    final success = await itemsController.addItem(
      context: context,
      items: requestModel,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        setState(() {
          _itemNameController.clear();
          _salesRateController.text = '0';
        });
      }
    }
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _salesRateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Dialog(
      backgroundColor: AppColors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      insetPadding: EdgeInsets.symmetric(
        horizontal: width * 0.05,
        vertical: height * 0.04,
      ),
      child: _isInitialLoading
          ? SizedBox(
              height: height * 0.3,
              child: SizedBox.shrink()
            )
          : SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(width * 0.05),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor
                                  .withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add_circle_outline,
                              color: AppColors.primaryBlueColor,
                              size: 22,
                            ),
                          ),
                          SizedBox(width: width * 0.03),
                          Expanded(
                            child: AppText(
                              text: 'Quick Add Item',
                              style: appTextStyle(
                                18,
                                FontWeight.w700,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                Icons.close,
                                size: 20,
                                color: AppColors.mediumGrey,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.008),
                      AppText(
                        text: 'Add a new item quickly with minimal details',
                        style: appTextStyle(
                            12, FontWeight.w400, AppColors.mediumGrey),
                      ),
                      SizedBox(height: height * 0.025),

                      // Branch Selection
                      _buildBranchSelection(width, height),
                      SizedBox(height: height * 0.02),

                      // Item Name
                      TextFormField(
                        controller: _itemNameController,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        cursorColor: AppColors.primaryBlueColor,
                        decoration: InputDecoration(
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.borderColor,
                              width: 1,
                            ),
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Item Name',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              Text(
                                ' *',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          hintText: 'Enter Item Name',
                          hintStyle: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.hintTextColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.primaryBlueColor,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        style: appTextStyle(
                          15,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Item name is required';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: height * 0.02),

                      // Category
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildCategoryDropdown()),
                          SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showQuickAddCategoryDialog,
                            child: Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.primaryBlueColor, width: 1),
                              ),
                              child: Icon(
                                Icons.add,
                                color: AppColors.primaryBlueColor,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.02),

                      // Item Class
                      _buildItemClassSelector(width, height),
                      SizedBox(height: height * 0.02),

                      // Sale Rate
                      TextFormField(
                        controller: _salesRateController,
                        keyboardType: TextInputType.number,
                        cursorColor: AppColors.primaryBlueColor,
                        onTap: () {
                          _salesRateController.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: _salesRateController.text.length,
                          );
                        },
                        decoration: InputDecoration(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sale Rate',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              Text(
                                ' *',
                                style: TextStyle(color: Colors.red, fontSize: 13),
                              ),
                            ],
                          ),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          hintText: 'Enter Sale Rate',
                          hintStyle: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.hintTextColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppColors.borderColor, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        style: appTextStyle(
                          15,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: height * 0.03),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveItem,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlueColor,
                            disabledBackgroundColor:
                                AppColors.primaryBlueColor.withOpacity(0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : AppText(
                                  text: 'Add Item',
                                  style: appTextStyle(
                                      16, FontWeight.w600, Colors.white),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  void _showBranchSubscriptionDialog(List<String> branchNames) {
    final String message;
    if (branchNames.length == 1) {
      message = 'The branch "${branchNames.first}" does not have an active subscription. Please subscribe to a plan to continue.';
    } else {
      final names = branchNames.map((n) => '"$n"').join(', ');
      message = 'The following branches do not have active subscriptions: $names. Please subscribe to a plan to continue.';
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_outlined,
                color: Colors.orange,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Subscription Required',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black54,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PlansPricingScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      'View Plan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchSelection(double width, double height) {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;

        if (branches.isEmpty) {
          return AppText(
            text: 'No branches available',
            style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
          );
        }

        // If only 1 branch, auto-select it and hide the selector
        if (branches.length == 1) {
          if (_selectedBranchIds.isEmpty || !_selectedBranchIds.contains(branches.first.id)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _selectedBranchIds = [branches.first.id!];
              });
            });
          }
          return const SizedBox.shrink();
        }

        return FormField<List<int>>(
          validator: (value) {
            if (_selectedBranchIds.isEmpty) {
              return 'Please select at least one branch';
            }
            return null;
          },
          builder: (FormFieldState<List<int>> field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showBranchSelectionDialog(branches),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Branches',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Select Branches',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: field.hasError
                              ? Colors.red
                              : Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: field.hasError
                              ? Colors.red
                              : AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                    child: _selectedBranchIds.isEmpty
                        ? Text(
                            'Select Branches',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.hintTextColor,
                            ),
                          )
                        : Text(
                            _selectedBranchIds.length == branches.length
                                ? 'All Branches'
                                : '${_selectedBranchIds.length} branch${_selectedBranchIds.length > 1 ? 'es' : ''} selected',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                  ),
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                    child: Text(
                      field.errorText ?? '',
                      style: appTextStyle(12, FontWeight.w400, Colors.red),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  void _showBranchSelectionDialog(dynamic branches) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.whiteColor,
              title: AppText(
                text: 'Select Branches',
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // All Branches checkbox
                    CheckboxListTile(
                      activeColor: AppColors.primaryBlueColor,
                      title: AppText(
                        text: 'All Branches',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      value: _selectAllBranches,
                      onChanged: (bool? value) {
                        setDialogState(() {
                          _selectAllBranches = value ?? false;
                          if (_selectAllBranches) {
                            _selectedBranchIds = branches
                                .map<int>((b) => b.id as int)
                                .toList();
                          } else {
                            _selectedBranchIds = [];
                          }
                        });
                        setState(() {});
                      },
                    ),
                    Divider(color: AppColors.lightGrey),
                    // Individual branches
                    ...branches.map<Widget>((branch) {
                      return CheckboxListTile(
                        activeColor: AppColors.primaryBlueColor,
                        title: AppText(
                          text: branch.branchName ?? 'Unknown Branch',
                          style: appTextStyle(
                            14,
                            FontWeight.w500,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        value: _selectedBranchIds.contains(branch.id),
                        onChanged: (bool? value) {
                          setDialogState(() {
                            if (value == true) {
                              _selectedBranchIds.add(branch.id);
                            } else {
                              _selectedBranchIds.remove(branch.id);
                            }
                            _selectAllBranches =
                                _selectedBranchIds.length == branches.length;
                          });
                          setState(() {});
                        },
                      );
                    }).toList(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: AppText(
                    text: 'Done',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<PosCategory>(
      value: _selectedCategory,
      dropdownColor: AppColors.whiteColor,
      items: _categories.map((category) {
        return DropdownMenuItem<PosCategory>(
          value: category,
          child: AppText(
            text: category.categoryName ?? 'Unknown',
            style: appTextStyle(
              14,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedCategory = value;
        });
      },
      decoration: InputDecoration(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Category',
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
            ),
            Text(
              ' *',
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),
          ],
        ),
        hintText: 'Select Category',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  Widget _buildItemClassSelector(double width, double height) {
    final itemClassOptions = [
      {'value': 0, 'label': 'General'},
      {'value': 1, 'label': 'Raw'},
      {'value': 2, 'label': 'Service'},
    ];

    return DropdownButtonFormField<int>(
      value: _selectedItemClass,
      dropdownColor: AppColors.whiteColor,
      items: itemClassOptions
          .map(
            (option) => DropdownMenuItem<int>(
              value: option['value'] as int,
              child: AppText(
                text: option['label'] as String,
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedItemClass = value ?? 0;
        });
      },
      decoration: InputDecoration(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Item Class',
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
            ),
            Text(
              ' *',
              style: TextStyle(color: Colors.red, fontSize: 13),
            ),
          ],
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Select Item Class',
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}
