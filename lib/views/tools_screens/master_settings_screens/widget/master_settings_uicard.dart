import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:flutter/material.dart';

class MasterSettingsUiCard extends StatelessWidget {
  final IconData leadingIcon;
  final String title;
  final String records;
  final String date;
  final VoidCallback? onTap;

  const MasterSettingsUiCard({
    super.key,
    required this.leadingIcon,
    required this.title,
    required this.records,
    required this.date,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left Icon
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(leadingIcon, color: AppColors.primaryBlueColor, size: 24),
          ),

          const SizedBox(width: 14),

          // Title + Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appTextStyle(14,  FontWeight.w700, AppColors.blackColor)
                 
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        "Records: $records",
                        style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text("•", style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        date,
                        style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

        ],
      ),
    );
  }
}


class MasterExportSettingsUiCard extends StatelessWidget {
  final IconData leadingIcon;
  final String title;
  final String records;
  final String date;

  const MasterExportSettingsUiCard({
    super.key,
    required this.leadingIcon,
    required this.title,
    required this.records,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left Icon
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(leadingIcon, color: AppColors.green, size: 24),
          ),

          const SizedBox(width: 14),

          // Title + Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:appTextStyle(14,  FontWeight.w700, AppColors.blackColor)
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      "Records: $records",
                      style: appTextStyle(12,  FontWeight.w500, AppColors.mediumGrey)
                     
                    ),
                    const SizedBox(width: 10),
                     Text("•", style:appTextStyle(12,  FontWeight.w500, AppColors.mediumGrey)),
                    const SizedBox(width: 10),
                    Text(
                      date,
                      style: appTextStyle(12,  FontWeight.w500, AppColors.mediumGrey)
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Right Action Button
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {},
            child: Container(
              height: 40,
              width: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBlueColor),
              ),
              child: Image.asset(AppAssets.exportIcon, 
              cacheHeight: 22 , color:AppColors.primaryBlueColor ,),
            ),
          ),
        ],
      ),
    );
  }
}
