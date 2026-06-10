import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:flutter/material.dart';


class DialogBox extends StatelessWidget {
  final String? image;
  final String? title;
  final String message;
  final Widget? additionWidget;
  final String leftButtonName;
  final String rightButtonName;
  final VoidCallback onApply;
  final VoidCallback onCancel;

  const DialogBox({
    super.key,
    this.image,
    this.title,
    required this.message,
    this.additionWidget,
    required this.leftButtonName,
    required this.rightButtonName,
    required this.onApply,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.whiteColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      contentPadding: EdgeInsets.symmetric(
          horizontal: 20, vertical: 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Warning Icon
          image != null
              ? Image.asset(
                  image!,
                  height: 24,
                  width:24,
                )
              : const SizedBox.shrink(),
          title != null
              ? Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Text(
                    title!,
                    style:appTextStyle(
                         14,
                        FontWeight.w700,
                        AppColors.mediumGrey,
                        ),
                  ),
                )
              : const SizedBox.shrink(),
          SizedBox(height: 6),
          // Message
          Text(
            message,
            textAlign: TextAlign.center,
             style:appTextStyle(
                         13,
                       FontWeight.w700,
                        AppColors.mediumGrey,
                        ),
           
          ),
          // Optional extra widget (Row/Column/etc.)
          if (additionWidget != null) ...[
            SizedBox(height: 10),
            additionWidget!,
          ],
          
          SizedBox(height: 10),
          // Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Cancel Button
              OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                      color: AppColors.primaryBlueColor,
                      width: 1),
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8),
                ),
                child: Text(
                  leftButtonName,
                   style:appTextStyle(
                         13,
                        FontWeight.w700,
                        AppColors.mediumGrey,
                        ),

                 
                ),
              ),
              // Apply Button
              ElevatedButton(
                onPressed: onApply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 8),
                ),
                child: Text(
                  rightButtonName,
                   style:appTextStyle(
                         13,
                        FontWeight.w700,
                        AppColors.whiteColor,
                        ),
                 
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
