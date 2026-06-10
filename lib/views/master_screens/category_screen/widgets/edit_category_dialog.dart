import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/widgets/CustomRequiredTextField.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class EditCategoryDialog extends StatefulWidget {
  final int id;
  final String categoryName;

  const EditCategoryDialog(
      {super.key, required this.id, required this.categoryName});

  @override
  State<EditCategoryDialog> createState() => _EditCategoryDialogState();
}

class _EditCategoryDialogState extends State<EditCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _categoryController =
      TextEditingController(text: widget.categoryName);

  @override
  void dispose() {
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _submit(CategoryController provider) async {
    if (!_formKey.currentState!.validate()) return;
    await provider.updateCategory(
      context: context,
      id: widget.id,
      categoryName: _categoryController.text.trim(),
    );
    if (provider.errorMessage == null) {
      NotifySnackBar.show(
          "Category Updated Successfully.", SnackBarType.Success);
      if (mounted) Navigator.pop(context, true);
    } else {
      NotifySnackBar.show(provider.errorMessage!, SnackBarType.Fail);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;

    if (isTablet) {
      return _buildTabletDialog(context, isLandscape, mediaQuery);
    }
    return _buildMobileSheet(context, mediaQuery);
  }

  // ─────────────────── TABLET DIALOG ───────────────────
  Widget _buildTabletDialog(
    BuildContext context,
    bool isLandscape,
    MediaQueryData mediaQuery,
  ) {
    final size = mediaQuery.size;
    final double maxW = isLandscape ? 500.0 : 440.0;
    final double maxH = isLandscape ? size.height * 0.80 : size.height * 0.60;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 80 : 60,
        vertical: isLandscape ? 20 : 40,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTabletHeader(context),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomTextFieldWidget(
                          isRequired: true,
                          controller: _categoryController,
                          labelText: "Category Name",
                          hintText: "Enter Category Name",
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Category is required";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
              _buildTabletFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabletHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.edit_outlined,
                color: AppColors.primaryBlueColor, size: 20),
          ),
          const SizedBox(width: 12),
          AppText(
            text: 'Edit Category',
            style:
                appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded,
                color: Colors.grey.shade500, size: 22),
            splashRadius: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(20)),
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlueColor,
                side: BorderSide(
                    color: AppColors.primaryBlueColor.withOpacity(0.6)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: Consumer<CategoryController>(
              builder: (context, provider, _) => ElevatedButton.icon(
                onPressed:
                    provider.isLoading ? null : () => _submit(provider),
                icon: provider.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white),
                label: const Text('Update Category'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  textStyle: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────── MOBILE BOTTOM SHEET ───────────────────
  Widget _buildMobileSheet(BuildContext context, MediaQueryData mediaQuery) {
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(width * 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: width * 0.06,
              offset: const Offset(0, -4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: width * 0.05,
            right: width * 0.05,
            top: height * 0.02,
            bottom: mediaQuery.viewInsets.bottom + height * 0.02,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.01),
                  Center(
                    child: Container(
                      width: width * 0.12,
                      height: height * 0.005,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(width * 0.015),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Center(
                    child: AppText(
                      text: 'Edit Category',
                      style: appTextStyle(
                          18, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                  ),
                  SizedBox(height: height * 0.03),
                  CustomTextFieldWidget(
                    isRequired: true,
                    controller: _categoryController,
                    labelText: "Category",
                    hintText: "Enter Category Name",
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Category is required";
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.03),
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                  color: AppColors.primaryBlueColor),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: AppText(
                              text: 'Cancel',
                              style: appTextStyle(16, FontWeight.w600,
                                  AppColors.primaryBlueColor),
                            ),
                          ),
                        ),
                        SizedBox(width: width * 0.04),
                        Expanded(
                          child: Consumer<CategoryController>(
                            builder: (context, provider, child) =>
                                ElevatedButton(
                              onPressed: provider.isLoading
                                  ? null
                                  : () => _submit(provider),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlueColor,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: AppText(
                                text: 'Edit Category',
                                style: appTextStyle(
                                    16, FontWeight.w600, Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
