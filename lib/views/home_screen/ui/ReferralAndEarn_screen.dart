import 'dart:io';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/home_screen/controller/personal_details_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class ReferralandearnScreen extends StatefulWidget {
  const ReferralandearnScreen({super.key});

  @override
  State<ReferralandearnScreen> createState() => _ReferralandearnScreenState();
}

class _ReferralandearnScreenState extends State<ReferralandearnScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PersonalDetailsController>().fetchReferralAndEarn(
            context: context,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: const CustomAppBar(title: 'Referral & Earn'),
      body: Consumer<PersonalDetailsController>(
        builder: (context, controller, _) {
          if (controller.isLoading) {
            return const SizedBox.shrink();
          }

          if (controller.referralErrorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 56, color: Colors.grey.shade300),
                    const SizedBox(height: 20),
                    AppText(
                      text: 'Unable to load Referral & Earn',
                      style: appTextStyle(17, FontWeight.w600, AppColors.primaryTextColor),
                    ),
                    const SizedBox(height: 8),
                    AppText(
                      text: 'Please check your connection\nand try again',
                      style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => controller.fetchReferralAndEarn(context: context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                        ),
                        child: AppText(
                          text: 'Retry',
                          style: appTextStyle(14, FontWeight.w600, Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (controller.getReferralAndEarn.isEmpty) {
            return Center(
              child: AppText(
                text: 'No referral data found',
                style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
              ),
            );
          }

          final data = controller.getReferralAndEarn.first;
          final inviteCode = data.inviteCode ?? '-';
          final referralCount = data.referralCount ?? 0;
          final referrals = data.referrals ?? [];

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.02),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Invite Code Card ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primaryBlueColor,
                        AppColors.secondaryBlueColor,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlueColor.withOpacity(0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.card_giftcard_rounded, color: Colors.white.withOpacity(0.9), size: 36),
                      SizedBox(height: height * 0.012),
                      AppText(
                        text: 'Your Invite Code',
                        style: appTextStyle(13, FontWeight.w500, Colors.white.withOpacity(0.8)),
                      ),
                      SizedBox(height: height * 0.008),

                      // Code display
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withOpacity(0.25)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppText(
                              text: inviteCode,
                              style: appTextStyle(24, FontWeight.w800, AppColors.whiteColor),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: inviteCode));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Invite code copied!'),
                                    backgroundColor: AppColors.green,
                                    duration: const Duration(seconds: 2),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(Icons.copy_rounded, color: AppColors.whiteColor, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: height * 0.015),

                      // Share button
                      GestureDetector(
                        onTap: () {
                          const playStoreUrl = 'https://play.google.com/store/apps/details?id=com.cydez.interface360';
                          const appStoreUrl = 'https://apps.apple.com/in/app/interface-360/id6760805585';
                          final storeUrl = Platform.isIOS
                              ? appStoreUrl
                              : '$playStoreUrl&referrer=$inviteCode';
                          final shareText =
                              '🎉 Join Interface 360° and simplify your billing!\n\n'
                              'Use my invite code: *$inviteCode*\n\n'
                              '📲 Download now: $storeUrl';
                          Share.share(shareText);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.share_rounded, color: AppColors.primaryBlueColor, size: 18),
                              const SizedBox(width: 8),
                              AppText(
                                text: 'Share Code',
                                style: appTextStyle(13, FontWeight.w600, AppColors.primaryBlueColor),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.02),

                // ── Stats Card ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.green.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.people_outline_rounded, color: AppColors.green, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: 'Total Referrals',
                              style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                            ),
                            const SizedBox(height: 2),
                            AppText(
                              text: '$referralCount',
                              style: appTextStyle(22, FontWeight.w700, AppColors.primaryTextColor),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.02),

                // ── Referrals List ──
                if (referrals.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: 'Your Referrals',
                          style: appTextStyle(14, FontWeight.w700, AppColors.primaryTextColor),
                        ),
                        const SizedBox(height: 16),
                        ...referrals.asMap().entries.map((entry) {
                          final index = entry.key;
                          final referral = entry.value;
                          final joinedDate = referral.joinedAt != null
                              ? DateFormat('dd MMM yyyy').format(referral.joinedAt!)
                              : '-';
                          final String name = (referral.fullName ?? '?').toString();
                          final initial = name.isNotEmpty
                              ? name.trim().split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join()
                              : '?';

                          return Column(
                            children: [
                              if (index > 0)
                                Padding(
                                  padding: const EdgeInsets.only(left: 54),
                                  child: Divider(color: Colors.grey.shade200, height: 20),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryBlueColor.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          initial,
                                          style: appTextStyle(16, FontWeight.w700, AppColors.primaryBlueColor),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          AppText(
                                            text: referral.fullName ?? '-',
                                            style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                                          ),
                                          const SizedBox(height: 2),
                                          AppText(
                                            text: referral.email ?? '-',
                                            style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        AppText(
                                          text: 'Joined',
                                          style: appTextStyle(10, FontWeight.w400, AppColors.mediumGrey),
                                        ),
                                        const SizedBox(height: 2),
                                        AppText(
                                          text: joinedDate,
                                          style: appTextStyle(11, FontWeight.w600, AppColors.green),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ],

                if (referrals.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: height * 0.06),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.people_outline_rounded, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        AppText(
                          text: 'No referrals yet',
                          style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          text: 'Share your code to start earning!',
                          style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ),

                SizedBox(height: height * 0.03),
              ],
            ),
          );
        },
      ),
    );
  }
}