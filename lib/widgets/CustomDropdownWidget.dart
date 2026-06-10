import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';

class CustomDropdownWidget<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String labelText;
  final String hintText;
  final bool isRequired;
  final void Function(T?)? onChanged;
  final String? Function(T?)? validator;
  final String Function(T)? itemDisplayName;
  final AutovalidateMode autovalidateMode;

  const CustomDropdownWidget({
    super.key,
    required this.value,
    required this.items,
    required this.labelText,
    required this.hintText,
    this.isRequired = false,
    this.onChanged,
    this.validator,
    this.itemDisplayName,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
  });

  String _getItemDisplayName(T item) {
    if (itemDisplayName != null) {
      return itemDisplayName!(item);
    }
    return item.toString();
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      dropdownColor: AppColors.whiteColor,
      value: value,
      style: appTextStyle(
        13,
        FontWeight.w500,
        AppColors.primaryTextColor,
      ),
      items: items
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: AppText(
                text: _getItemDisplayName(item),
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: validator,
      autovalidateMode: autovalidateMode,
      decoration: InputDecoration(
        label: RichText(
          text: TextSpan(
            text: labelText,
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryBlueColor,
            ),
            children: isRequired
                ? const [
                    TextSpan(
                      text: " *",
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ]
                : [],
          ),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hintText,
        hintStyle: appTextStyle(
          12,
          FontWeight.w500,
          AppColors.mediumGrey,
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
            color: Colors.grey[300]!,
            width: 1,
          ),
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
      ),
    );
  }
}
