import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/model/quotation_filter_params.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/customers_response_model.dart';
import 'package:provider/provider.dart';

class QuotationFilterDialog extends StatefulWidget {
  final QuotationFilterParams? initialFilters;

  const QuotationFilterDialog({super.key, this.initialFilters});

  @override
  State<QuotationFilterDialog> createState() => _QuotationFilterDialogState();
}

class _QuotationFilterDialogState extends State<QuotationFilterDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _quoteDateController = TextEditingController();
  final TextEditingController _validUntilController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilters;
    if (initial != null) {
      _customerController.text = initial.customerName;
      if (initial.fromDate != null) {
        final d = initial.fromDate!;
        _quoteDateController.text = '${d.day}/${d.month}/${d.year}';
      }
      if (initial.toDate != null) {
        final d = initial.toDate!;
        _validUntilController.text = '${d.day}/${d.month}/${d.year}';
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final customerController = context.read<CustomerController>();
      if (customerController.allCustomers.isEmpty) {
        customerController.getCustomers(context: context);
      }
    });
  }

  @override
  void dispose() {
    _customerController.dispose();
    _quoteDateController.dispose();
    _validUntilController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.text = "${picked.day}/${picked.month}/${picked.year}";
    }
  }

  DateTime? _parseDdMmYyyy(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;

    final parts = text.split('/');
    if (parts.length != 3) return null;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;

    return DateTime(year, month, day);
  }

  void _applyFilters() {
    final params = QuotationFilterParams(
      customerName: _customerController.text.trim(),
      fromDate: _parseDdMmYyyy(_quoteDateController.text),
      toDate: _parseDdMmYyyy(_validUntilController.text),
    );
    Navigator.pop(context, params);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;
    final isTablet = mediaQuery.size.shortestSide > 600;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: isTablet ? double.infinity : width,
        constraints: BoxConstraints(
          maxHeight: isTablet ? height * 0.85 : height * 0.75,
        ),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: isTablet
              ? BorderRadius.circular(20)
              : BorderRadius.vertical(top: Radius.circular(width * 0.06)),
          boxShadow: isTablet
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: width * 0.06,
                    offset: const Offset(0, -4),
                    spreadRadius: 0,
                  ),
                ],
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Padding(
              padding: EdgeInsets.only(
                left: isTablet ? 24 : width * 0.05,
                right: isTablet ? 24 : width * 0.05,
                top: isTablet ? 24 : height * 0.02,
                bottom:
                    mediaQuery.viewInsets.bottom +
                    (isTablet ? 24 : height * 0.02),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isTablet) ...[
                    SizedBox(height: height * 0.01),
                    Center(
                      child: Container(
                        width: width * 0.12,
                        height: height * 0.005,
                        decoration: BoxDecoration(
                          color: AppColors.mediumGrey,
                          borderRadius: BorderRadius.circular(width * 0.015),
                        ),
                      ),
                    ),
                    SizedBox(height: height * 0.02),
                  ],
                  Center(
                    child: AppText(
                      text: 'Advance Filter',
                      style: appTextStyle(
                        18,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ),
                  SizedBox(height: isTablet ? 20 : height * 0.025),
                  _buildDateField(
                    label: 'From Date',
                    hint: 'dd/mm/yyyy',
                    controller: _quoteDateController,
                    context: context,
                  ),
                  SizedBox(height: height * 0.018),
                  _buildDateField(
                    label: 'To Date',
                    hint: 'dd/mm/yyyy',
                    controller: _validUntilController,
                    context: context,
                  ),
                  SizedBox(height: height * 0.025),
                  _buildButtons(width),
                  SizedBox(height: height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerAutocomplete({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Consumer<CustomerController>(
      builder: (context, customerController, child) {
        final customers = customerController.allCustomers
            .where((c) => c.name != null && c.name!.trim().isNotEmpty)
            .toList();

        return Autocomplete<GetCustomersResponsetModel>(
          displayStringForOption: (c) => c.name ?? '',
          optionsBuilder: (TextEditingValue textEditingValue) {
            final query = textEditingValue.text.trim();
            if (query.isEmpty) {
              return const Iterable<GetCustomersResponsetModel>.empty();
            }
            final lower = query.toLowerCase();
            return customers
                .where((c) => (c.name ?? '').toLowerCase().contains(lower))
                .take(20);
          },
          onSelected: (selection) {
            final name = selection.name ?? '';
            controller.value = TextEditingValue(
              text: name.toUpperCase(),
              selection: TextSelection.collapsed(offset: name.length),
              composing: TextRange.empty,
            );
          },
          fieldViewBuilder: (context, textEditingController, focusNode, _) {
            if (textEditingController.text != controller.text) {
              textEditingController.text = controller.text;
              textEditingController.selection = controller.selection;
            }

            textEditingController.addListener(() {
              if (controller.text != textEditingController.text) {
                controller.value = textEditingController.value;
              }
            });

            return TextFormField(
              controller: textEditingController,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final upper = newValue.text.toUpperCase();
                  if (upper == newValue.text) return newValue;
                  return TextEditingValue(
                    text: upper,
                    selection: newValue.selection,
                    composing: TextRange.empty,
                  );
                }),
              ],
              decoration: InputDecoration(
                labelText: label,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: hint,
                hintStyle: appTextStyle(
                  12,
                  FontWeight.w500,
                  AppColors.mediumGrey,
                ),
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
                  borderSide: BorderSide(
                    color: AppColors.primaryBlueColor,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                filled: true,
                fillColor: Colors.white,
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close,
                          color: AppColors.mediumGrey,
                          size: 18,
                        ),
                        onPressed: () {
                          controller.clear();
                          textEditingController.clear();
                          FocusScope.of(context).unfocus();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              onChanged: (_) => setState(() {}),
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: AppColors.lightGrey),
                    itemBuilder: (context, index) {
                      final option = options.elementAt(index);
                      final name = option.name ?? 'N/A';
                      return ListTile(
                        dense: true,
                        tileColor: Colors.white,
                        title: AppText(
                          text: name,
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        onTap: () => onSelected(option),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  Widget _buildDateField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required BuildContext context,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(context, controller),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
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
        suffixIcon: Icon(
          Icons.calendar_today,
          color: AppColors.primaryBlueColor,
          size: 18,
        ),
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  Widget _buildButtons(double width) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.primaryBlueColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
          ),
          SizedBox(width: width * 0.04),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                _applyFilters();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: AppText(
                text: 'Apply',
                style: appTextStyle(16, FontWeight.w600, Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
