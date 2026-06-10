import 'package:accounting_flutter/model/request_model/master_request_model/customer_area_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customer_area_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddAreaDialog extends StatefulWidget {
  final CustomerAreaResponseModel? area;

  const AddAreaDialog({super.key, this.area});

  @override
  State<AddAreaDialog> createState() => _AddAreaDialogState();
}

class _AddAreaDialogState extends State<AddAreaDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _areaNameController = TextEditingController();

  bool get isEditMode => widget.area != null;

  @override
  void initState() {
    super.initState();
    if (isEditMode) {
      _areaNameController.text = widget.area!.areaName ?? '';
    }
  }

  @override
  void dispose() {
    _areaNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final areaData = CustomerAreaRequestModel(
      areaName: _areaNameController.text.trim(),
    );

    final controller = Provider.of<AreaController>(context, listen: false);

    if (isEditMode) {
      await controller.updateArea(
        context: context,
        areaData: areaData,
        areaId: widget.area!.id!,
      );
    } else {
      await controller.addArea(context: context, areaData: areaData);
    }

    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildAreaNameField() {
    return TextFormField(
      controller: _areaNameController,
      cursorColor: AppColors.primaryBlueColor,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Area Name',
              style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
            ),
            Text(
              ' *',
              style: appTextStyle(13, FontWeight.w500, Colors.red),
            ),
          ],
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Enter area name',
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Area name is required';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bool isTablet = mediaQuery.size.width >= 600;

    if (isTablet) {
      return _buildTabletDialog(context, mediaQuery);
    }
    return _buildMobileSheet(context, mediaQuery);
  }

  // ─────────────────── TABLET DIALOG ───────────────────
  Widget _buildTabletDialog(BuildContext context, MediaQueryData mediaQuery) {
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;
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
                    child: _buildAreaNameField(),
                  ),
                ),
              ),
              _buildTabletFooter(context),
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
            child: Icon(Icons.location_on_outlined,
                color: AppColors.primaryBlueColor, size: 20),
          ),
          const SizedBox(width: 12),
          AppText(
            text: isEditMode ? 'Edit Area' : 'Add Area',
            style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.close_rounded, color: Colors.grey.shade500, size: 22),
            splashRadius: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        border: Border(top: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlueColor,
                side: BorderSide(color: AppColors.primaryBlueColor.withOpacity(0.6)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
              label: Text(isEditMode ? 'Update Area' : 'Add Area'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
            bottom: mediaQuery.viewInsets.bottom + height * 0.03,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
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
                  // Title
                  Center(
                    child: AppText(
                      text: isEditMode ? 'Edit Area' : 'Add Area',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.03),
                  _buildAreaNameField(),
                  SizedBox(height: height * 0.03),
                  // Buttons row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryBlueColor,
                            side: BorderSide(color: AppColors.primaryBlueColor),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            padding: EdgeInsets.symmetric(vertical: height * 0.018),
                          ),
                          child: AppText(
                            text: 'Cancel',
                            style: appTextStyle(14, FontWeight.w600, AppColors.primaryBlueColor),
                          ),
                        ),
                      ),
                      SizedBox(width: width * 0.03),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlueColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                            padding: EdgeInsets.symmetric(vertical: height * 0.018),
                          ),
                          onPressed: _submit,
                          child: AppText(
                            text: isEditMode ? 'Update Area' : 'Add Area',
                            style: appTextStyle(15, FontWeight.w600, Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
