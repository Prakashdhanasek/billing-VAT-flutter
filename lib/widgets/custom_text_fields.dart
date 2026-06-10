
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';



class CustomTextField extends StatelessWidget {
  final TextEditingController? controller;
  final Color? titleColor;
  final Color? borderColor;
  final Color? enabledBorderColor;
  final Color? fillColor;
  final bool? readOnly;
  final bool? isHeading;
  final TextStyle? txtStyle;
  final bool? obscureText;
  final bool? isMandatory;
  final String? hintText;
  final String? headingTitle;
  final TextInputType? type;
  final VoidCallback? onTap;
  final int?maxLines;
  final int?maxLength;
  final int?errorMxLines;
  final Widget?suffixIcon;
  final List<TextInputFormatter>?textInputFormatter;
  final String? Function(String?)? validator;
  final String? Function(String?)?onChanges;
  const CustomTextField(
      {super.key,
        this.hintText,
        this.validator,
        this.isHeading,
        this.titleColor, this.headingTitle, this.controller,
        this.type, this.maxLines, this.textInputFormatter,
        this.maxLength, this.errorMxLines, this.suffixIcon,
        this.obscureText, this.borderColor,this.fillColor,this.readOnly, this.onTap, this.txtStyle, this.onChanges, this.isMandatory, this.enabledBorderColor});

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isHeading == true
            ? Row(
              children: [
                Text(
                          headingTitle??"Title",
                          style: txtStyle ?? appTextStyle(16, FontWeight.normal, titleColor ?? Colors.black),
                        ),
                 if(isMandatory == true)
                Text(
                  "*",
                  style:  appTextStyle(16, FontWeight.w700,AppColors.redColor),
                )
              ],
            )
            : SizedBox.shrink(),
        isHeading == true
            ? SizedBox(
          height: height * 0.01,
        )
            : SizedBox.shrink(),
        TextFormField(

          enabled: true,
          readOnly: readOnly ?? false,
          obscureText: obscureText??false,
          maxLength: maxLength,
          keyboardType: type,
          maxLines: maxLines??1,
          inputFormatters: textInputFormatter,
          controller: controller,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validator,
          cursorColor: AppColors.primaryBlueColor,

          onTap: onTap,
          onChanged: onChanges,
          decoration: InputDecoration(
            filled: true,
            fillColor:  fillColor ?? Colors.transparent,
            suffixIcon: suffixIcon,
            errorMaxLines: errorMxLines ?? 2,
            isDense: false,
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: height * 0.016),
            hintText: hintText,
            hintStyle: appTextStyle(14, FontWeight.w400, AppColors.hintTextColor),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: enabledBorderColor?? AppColors.shadowColor, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.8),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.shadowColor, width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.redColor, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.redColor, width: 1.8),
            ),

            counterText: ""
          ),
        ),
      ],
    );
  }
}