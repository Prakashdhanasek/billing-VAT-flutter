import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

class FeatureButton extends StatelessWidget {
  final String iconPath;
  final String label;
  final String sublabel;
  const FeatureButton({
    super.key,
    required this.iconPath,
    required this.label,
    this.sublabel = '',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // size icon relative to the cell we actually get
      final side = c.maxWidth * 0.8;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: side,
            height: side,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryTextColor.withAlpha(20)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryTextColor.withAlpha(25),
                    offset: Offset(0, 2),
                    blurRadius: 2,
                    spreadRadius: 0,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(10),
              child: Image.asset(iconPath, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              label,


              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
          ),
          if (sublabel.isNotEmpty)
            Flexible(
              child: Text(
                sublabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ),
        ],
      );
    });
  }
}