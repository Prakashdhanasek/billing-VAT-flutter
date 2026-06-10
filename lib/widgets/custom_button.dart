import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';

class CustomButton extends StatelessWidget {
  final VoidCallback? onTap;
  final String? title;
 final double? fontSize;
 final FontWeight? fontWeight;
 final double? borderRadius;
 final Color? backgroundColor;
 final bool? boxShadow;
 final bool? isGradient;
 final Widget ? widget;
  final Color? textColor;
  const CustomButton({super.key,   this.title,this.textColor,
    this.onTap, this.fontSize, this.borderRadius, this.backgroundColor, this.widget, this.boxShadow, this.fontWeight, this.isGradient});

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height * 0.06,
        decoration: BoxDecoration(
            color: backgroundColor ?? AppColors.secondaryBlueColor,
            borderRadius: BorderRadius.circular(borderRadius ?? 10),
            boxShadow: [
     boxShadow== true? BoxShadow(
                  offset: Offset(0, 4),
                  color: AppColors.shadowColor,
                  spreadRadius: 2,
                  blurRadius: 10
              ) :
         BoxShadow()
            ],
               gradient: isGradient == true?    LinearGradient(
                  colors: [
                  AppColors.primaryBlueColor,
                    AppColors.primaryBlueColor,
                   Colors.grey.shade500 ,

            ] ,
          ) : LinearGradient(colors: [
            AppColors.primaryBlueColor,
            AppColors.primaryBlueColor,
               ]),
        ),
        child: Center(
            child:widget ??
            AppText(
            text: title ?? "",
            style: appTextStyle(
                fontSize ?? 14,
             fontWeight ??    FontWeight.bold,
                textColor?? AppColors.primaryTextColor)
        )
        ),
      ),
    );
  }
}
