import 'dart:io';

import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/home_screen/controller/personal_details_controller.dart';
import 'package:accounting_flutter/views/home_screen/ui/plans_pricing_screen.dart';
import 'package:accounting_flutter/views/home_screen/ui/ReferralAndEarn_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PersonalDetailsScreen extends StatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PersonalDetailsController>().fetchPersonalDetails(
            context: context,
          );
      context.read<PersonalDetailsController>().fetchSupportContact();
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = size.width > size.height;
    final horizontalPadding = isTablet ? 40.0 : width * 0.05;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: const CustomAppBar(title: 'Profile'),
      body: Consumer<PersonalDetailsController>(
        builder: (context, controller, _) {
          if (controller.isLoading) {
            return const SizedBox.shrink();
          }

          if (controller.errorMessage != null) {
            return SafeArea(
              child: Column(
                children: [
                  _buildHeader(context, width, height, null, isTablet: isTablet),
                  const Spacer(),
                  Icon(Icons.error_outline, size: 48, color: AppColors.redColor),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Failed to load details',
                    style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const Spacer(),
                ],
              ),
            );
          }

          if (controller.getPersonalDetails.isEmpty) {
            return SafeArea(
              child: Center(
                child: AppText(
                  text: 'No details found',
                  style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                ),
              ),
            );
          }

          final details = controller.getPersonalDetails.first;
          final branchNames = details.branches
                  ?.map((b) => b.name ?? '')
                  .where((n) => n.isNotEmpty)
                  .join(', ') ??
              '-';

          final moduleNames = details.modules
                  ?.map((m) => m.replaceAll('_', ' ').split(' ').map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '').join(' '))
                  .where((n) => n.isNotEmpty)
                  .join(', ') ??
              '-';

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: isTablet ? 28 : height * 0.02),
            child: Column(
              children: [
                // ── User Info Card ──
                _buildHeader(context, width, height, details, isTablet: isTablet),

                SizedBox(height: isTablet ? 24 : height * 0.015),

                // ── Info Section ──
                Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Contact & Work Info - side by side on tablet landscape
                        if (isTablet && isLandscape) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _sectionCard(
                                  title: 'Contact Information',
                                  isTablet: true,
                                  children: [
                                    _infoRow(
                                      icon: Icons.email_outlined,
                                      iconBgColor: const Color(0xFFEEF2FF),
                                      iconColor: AppColors.primaryBlueColor,
                                      label: 'Email',
                                      value: details.email ?? '-',
                                      isTablet: true,
                                    ),
                                    _divider(),
                                    _infoRow(
                                      icon: Icons.phone_outlined,
                                      iconBgColor: const Color(0xFFE8FFF3),
                                      iconColor: AppColors.green,
                                      label: 'Phone',
                                      value: details.phone ?? '-',
                                      isTablet: true,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: _sectionCard(
                                  title: 'Work Information',
                                  isTablet: true,
                                  children: [
                                    _infoRow(
                                      icon: Icons.badge_outlined,
                                      iconBgColor: const Color(0xFFFFF4E5),
                                      iconColor: AppColors.yellow,
                                      label: 'Role',
                                      value: details.role ?? '-',
                                      isTablet: true,
                                    ),
                                    _divider(),
                                    _infoRow(
                                      icon: Icons.store_outlined,
                                      iconBgColor: const Color(0xFFF3EEFF),
                                      iconColor: AppColors.lightPurple,
                                      label: 'Store',
                                      value: details.storeName ?? '-',
                                      isTablet: true,
                                    ),
                                    _divider(),
                                    _infoRow(
                                      icon: Icons.account_tree_outlined,
                                      iconBgColor: const Color(0xFFFFECEC),
                                      iconColor: AppColors.lightRed,
                                      label: 'Branches',
                                      value: branchNames,
                                      isTablet: true,
                                    ),
                                    _divider(),
                                    _infoRow(
                                      icon: Icons.widgets_outlined,
                                      iconBgColor: const Color(0xFFE8F4FD),
                                      iconColor: AppColors.secondaryBlueColor,
                                      label: 'Modules',
                                      value: moduleNames,
                                      isTablet: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          // Stacked layout for phone & tablet portrait
                          _sectionCard(
                            title: 'Contact Information',
                            isTablet: isTablet,
                            children: [
                              _infoRow(
                                icon: Icons.email_outlined,
                                iconBgColor: const Color(0xFFEEF2FF),
                                iconColor: AppColors.primaryBlueColor,
                                label: 'Email',
                                value: details.email ?? '-',
                                isTablet: isTablet,
                              ),
                              _divider(),
                              _infoRow(
                                icon: Icons.phone_outlined,
                                iconBgColor: const Color(0xFFE8FFF3),
                                iconColor: AppColors.green,
                                label: 'Phone',
                                value: details.phone ?? '-',
                                isTablet: isTablet,
                              ),
                            ],
                          ),
                          SizedBox(height: isTablet ? 20 : height * 0.015),

                          _sectionCard(
                            title: 'Work Information',
                            isTablet: isTablet,
                            children: [
                              _infoRow(
                                icon: Icons.badge_outlined,
                                iconBgColor: const Color(0xFFFFF4E5),
                                iconColor: AppColors.yellow,
                                label: 'Role',
                                value: details.role ?? '-',
                                isTablet: isTablet,
                              ),
                              _divider(),
                              _infoRow(
                                icon: Icons.store_outlined,
                                iconBgColor: const Color(0xFFF3EEFF),
                                iconColor: AppColors.lightPurple,
                                label: 'Store',
                                value: details.storeName ?? '-',
                                isTablet: isTablet,
                              ),
                              _divider(),
                              _infoRow(
                                icon: Icons.account_tree_outlined,
                                iconBgColor: const Color(0xFFFFECEC),
                                iconColor: AppColors.lightRed,
                                label: 'Branches',
                                value: branchNames,
                                isTablet: isTablet,
                              ),
                              _divider(),
                              _infoRow(
                                icon: Icons.widgets_outlined,
                                iconBgColor: const Color(0xFFE8F4FD),
                                iconColor: AppColors.secondaryBlueColor,
                                label: 'Modules',
                                value: moduleNames,
                                isTablet: isTablet,
                              ),
                            ],
                          ),
                        ],
                        SizedBox(height: isTablet ? 24 : height * 0.015),

                        // Action buttons - side by side on tablet landscape
                        if (isTablet && isLandscape) ...[
                          Row(
                            children: [
                              if (!Platform.isIOS)
                              Expanded(
                                child: _actionButton(
                                  icon: Icons.workspace_premium_rounded,
                                  iconBgColor: AppColors.green.withOpacity(0.08),
                                  iconColor: AppColors.green,
                                  title: 'Plans & Pricing',
                                  subtitle: 'View and subscribe to plans',
                                  isTablet: true,
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansPricingScreen())),
                                ),
                              ),
                              if (!Platform.isIOS)
                              const SizedBox(width: 20),
                              Expanded(
                                child: _actionButton(
                                  icon: Icons.card_giftcard_rounded,
                                  iconBgColor: AppColors.yellow.withOpacity(0.08),
                                  iconColor: AppColors.yellow,
                                  title: 'Referral & Earn',
                                  subtitle: 'Invite friends & earn rewards',
                                  isTablet: true,
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReferralandearnScreen())),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: _actionButton(
                                  icon: Icons.lock_outline,
                                  iconBgColor: AppColors.primaryBlueColor.withOpacity(0.08),
                                  iconColor: AppColors.primaryBlueColor,
                                  title: 'Update Password',
                                  isTablet: true,
                                  onTap: () => _showChangePasswordSheet(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _actionButton(
                            icon: Icons.support_agent_rounded,
                            iconBgColor: const Color(0xFFFFF4E5),
                            iconColor: AppColors.yellow,
                            title: 'Contact Support',
                            subtitle: 'Get help from our support team',
                            isTablet: true,
                            onTap: () => _showContactSupportSheet(context, controller),
                          ),
                        ] else ...[
                          if (!Platform.isIOS)
                          _actionButton(
                            icon: Icons.workspace_premium_rounded,
                            iconBgColor: AppColors.green.withOpacity(0.08),
                            iconColor: AppColors.green,
                            title: 'Plans & Pricing',
                            subtitle: 'View and subscribe to plans',
                            isTablet: isTablet,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlansPricingScreen())),
                          ),
                          if (!Platform.isIOS)
                          SizedBox(height: isTablet ? 20 : height * 0.015),

                          _actionButton(
                            icon: Icons.card_giftcard_rounded,
                            iconBgColor: AppColors.yellow.withOpacity(0.08),
                            iconColor: AppColors.yellow,
                            title: 'Referral & Earn',
                            subtitle: 'Invite friends & earn rewards',
                            isTablet: isTablet,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReferralandearnScreen())),
                          ),
                          SizedBox(height: isTablet ? 20 : height * 0.015),

                          _actionButton(
                            icon: Icons.lock_outline,
                            iconBgColor: AppColors.primaryBlueColor.withOpacity(0.08),
                            iconColor: AppColors.primaryBlueColor,
                            title: 'Update Password',
                            isTablet: isTablet,
                            onTap: () => _showChangePasswordSheet(context),
                          ),
                          SizedBox(height: isTablet ? 20 : height * 0.015),

                          _actionButton(
                            icon: Icons.support_agent_rounded,
                            iconBgColor: const Color(0xFFFFF4E5),
                            iconColor: AppColors.yellow,
                            title: 'Contact Support',
                            subtitle: 'Get help from our support team',
                            isTablet: isTablet,
                            onTap: () => _showContactSupportSheet(context, controller),
                          ),
                        ],
                        SizedBox(height: isTablet ? 36 : height * 0.03),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double width, double height, dynamic details, {bool isTablet = false}) {
    final String name = (details?.fullName ?? '-').toString();
    final initials = name != '-'
        ? name.trim().split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join()
        : '?';
    final horizontalPadding = isTablet ? 40.0 : width * 0.05;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: horizontalPadding),
      padding: EdgeInsets.all(isTablet ? 24 : 18),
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
      child: Row(
        children: [
          Container(
            width: isTablet ? 60 : 50,
            height: isTablet ? 60 : 50,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(isTablet ? 16 : 14),
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
            ),
            child: Center(
              child: Text(
                initials,
                style: appTextStyle(isTablet ? 22 : 18, FontWeight.w700, AppColors.whiteColor),
              ),
            ),
          ),
          SizedBox(width: isTablet ? 18 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: name,
                  style: appTextStyle(isTablet ? 20 : 17, FontWeight.w700, AppColors.whiteColor),
                ),
                const SizedBox(height: 4),
                if (details?.role != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: AppText(
                      text: details.role,
                      style: appTextStyle(11, FontWeight.w600, Colors.white.withOpacity(0.9)),
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              _showEditProfileSheet(context, details);
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.edit_outlined,
                color: AppColors.whiteColor,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    String? subtitle,
    bool isTablet = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isTablet ? 20 : 18),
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
              padding: EdgeInsets.all(isTablet ? 12 : 10),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: isTablet ? 22 : 20),
            ),
            SizedBox(width: isTablet ? 16 : 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: title,
                    style: appTextStyle(isTablet ? 15 : 14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    AppText(
                      text: subtitle,
                      style: appTextStyle(isTablet ? 12 : 11, FontWeight.w400, AppColors.mediumGrey),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: AppColors.mediumGrey, size: isTablet ? 18 : 16),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
    bool isTablet = false,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isTablet ? 24 : 18),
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
            text: title,
            style: appTextStyle(isTablet ? 16 : 14, FontWeight.w700, AppColors.primaryTextColor),
          ),
          SizedBox(height: isTablet ? 20 : 16),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String label,
    required String value,
    bool isTablet = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTablet ? 8 : 6),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isTablet ? 12 : 10),
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: isTablet ? 22 : 20),
          ),
          SizedBox(width: isTablet ? 16 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: label,
                  style: appTextStyle(isTablet ? 12 : 11, FontWeight.w500, AppColors.mediumGrey),
                ),
                SizedBox(height: isTablet ? 4 : 3),
                AppText(
                  text: value,
                  style: appTextStyle(isTablet ? 15 : 14, FontWeight.w600, AppColors.primaryTextColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.only(left: 54),
      child: Divider(color: Colors.grey.shade200, height: 16),
    );
  }

  void _showContactSupportSheet(BuildContext context, PersonalDetailsController controller) {
    final phone = controller.supportPhone;
    final email = controller.supportEmail;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    if (phone == null && email == null) {
      NotifySnackBar.show('Support contact not available', SnackBarType.Fail);
      return;
    }

    Widget buildContent(BuildContext ctx) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isTablet) ...[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.support_agent_rounded, color: AppColors.yellow, size: 20),
              ),
              const SizedBox(width: 12),
              AppText(
                text: 'Contact Support',
                style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppText(
            text: 'Reach out to our support team for help',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          ),
          const SizedBox(height: 24),
          if (phone != null && phone.isNotEmpty) ...[
            _supportContactTile(
              icon: Icons.phone_outlined,
              iconBgColor: const Color(0xFFE8FFF3),
              iconColor: AppColors.green,
              label: 'Phone',
              value: phone,
              onTap: () async {
                final uri = Uri(scheme: 'tel', path: phone);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                }
              },
            ),
            if (email != null && email.isNotEmpty) const SizedBox(height: 12),
          ],
          if (email != null && email.isNotEmpty)
            _supportContactTile(
              icon: Icons.email_outlined,
              iconBgColor: const Color(0xFFEEF2FF),
              iconColor: AppColors.primaryBlueColor,
              label: 'Email',
              value: email,
              onTap: () async {
                final uri = Uri(scheme: 'mailto', path: email);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                }
              },
            ),
          const SizedBox(height: 8),
        ],
      );
    }

    if (isTablet) {
      showDialog(
        context: context,
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                child: buildContent(ctx),
              ),
            ),
          );
        },
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: buildContent(ctx),
            ),
          );
        },
      );
    }
  }

  Widget _supportContactTile({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: label,
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 3),
                  AppText(
                    text: value,
                    style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: AppColors.mediumGrey, size: 16),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordSheet(BuildContext context) {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isSubmitting = false;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    Widget buildContent(BuildContext ctx, StateSetter setSheetState) {
      return Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isTablet) ...[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.lock_outline, color: AppColors.primaryBlueColor, size: 20),
                ),
                const SizedBox(width: 12),
                AppText(
                  text: 'Update Password',
                  style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AppText(
              text: 'Enter your current password and choose a new one',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
            const SizedBox(height: 24),
            _passwordField(
              controller: currentPasswordController,
              label: 'Current Password',
              obscure: obscureCurrent,
              onToggle: () => setSheetState(() => obscureCurrent = !obscureCurrent),
              validator: (v) => (v == null || v.isEmpty) ? 'Enter current password' : null,
            ),
            const SizedBox(height: 16),
            _passwordField(
              controller: newPasswordController,
              label: 'New Password',
              obscure: obscureNew,
              onToggle: () => setSheetState(() => obscureNew = !obscureNew),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter new password';
                if (v.length < 6) return 'Minimum 6 characters required';
                if (!v.contains(RegExp(r'[A-Z]'))) return 'Must contain at least one uppercase letter';
                if (!v.contains(RegExp(r'[0-9]'))) return 'Must contain at least one number';
                if (!v.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`]'))) return 'Must contain at least one symbol';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _passwordField(
              controller: confirmPasswordController,
              label: 'Confirm Password',
              obscure: obscureConfirm,
              onToggle: () => setSheetState(() => obscureConfirm = !obscureConfirm),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Confirm your password';
                if (v != newPasswordController.text) return 'Passwords do not match';
                return null;
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (formKey.currentState!.validate()) {
                          setSheetState(() => isSubmitting = true);
                          final success = await context
                              .read<PersonalDetailsController>()
                              .changePassword(
                                context: context,
                                currentPassword: currentPasswordController.text,
                                newPassword: newPasswordController.text,
                                confirmPassword: confirmPasswordController.text,
                              );
                          setSheetState(() => isSubmitting = false);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: isSubmitting
                    ? SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: AppColors.whiteColor,
                          strokeWidth: 2.5,
                        ),
                      )
                    : AppText(
                        text: 'Update Password',
                        style: appTextStyle(15, FontWeight.w600, AppColors.whiteColor),
                      ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    if (isTablet) {
      showDialog(
        context: context,
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                  child: StatefulBuilder(
                    builder: (context, setSheetState) => buildContent(ctx, setSheetState),
                  ),
                ),
              ),
            ),
          );
        },
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              return Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: buildContent(ctx, setSheetState),
                ),
              );
            },
          );
        },
      );
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.redColor),
        ),
        suffixIcon: GestureDetector(
          onTap: onToggle,
          child: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: AppColors.mediumGrey,
            size: 20,
          ),
        ),
      ),
    );
  }

  void _showEditProfileSheet(BuildContext context, dynamic details) {
    final fullNameController = TextEditingController(text: details?.fullName ?? '');
    final phoneController = TextEditingController(text: details?.phone ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    Widget buildContent(BuildContext ctx, StateSetter setSheetState) {
      return Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isTablet) ...[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.person_outline, color: AppColors.primaryBlueColor, size: 20),
                ),
                const SizedBox(width: 12),
                AppText(
                  text: 'Edit Profile',
                  style: appTextStyle(18, FontWeight.w700, AppColors.primaryTextColor),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AppText(
              text: 'Update your name and phone number',
              style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: fullNameController,
              validator: (v) => (v == null || v.isEmpty) ? 'Enter full name' : null,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
              decoration: InputDecoration(
                labelText: 'Full Name',
                labelStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                prefixIcon: Icon(Icons.person_outline, color: AppColors.mediumGrey, size: 20),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.redColor),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Enter phone number';
                } else if (!RegExp(r'^[0-9]{10}$').hasMatch(v)) {
                  return 'Phone number must be exactly 10 digits';
                }
                return null;
              },
              autovalidateMode: AutovalidateMode.onUserInteraction,
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
              decoration: InputDecoration(
                labelText: 'Phone Number',
                labelStyle: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                prefixIcon: Icon(Icons.phone_outlined, color: AppColors.mediumGrey, size: 20),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.redColor),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (formKey.currentState!.validate()) {
                          setSheetState(() => isSubmitting = true);
                          final success = await context
                              .read<PersonalDetailsController>()
                              .updateProfile(
                                context: context,
                                fullName: fullNameController.text,
                                phone: phoneController.text,
                              );
                          if (!context.mounted) return;
                          setSheetState(() => isSubmitting = false);
                          if (ctx.mounted) {
                            Navigator.pop(ctx, success);
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: isSubmitting
                    ? SizedBox.shrink()
                    : AppText(
                        text: 'Update Profile',
                        style: appTextStyle(15, FontWeight.w600, AppColors.whiteColor),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: AppText(
                  text: 'Cancel',
                  style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    if (isTablet) {
      showDialog(
        context: context,
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 80, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                  child: StatefulBuilder(
                    builder: (context, setSheetState) => buildContent(ctx, setSheetState),
                  ),
                ),
              ),
            ),
          );
        },
      ).then((result) {
        if (result == true && context.mounted) {
          context.read<PersonalDetailsController>().fetchPersonalDetails(context: context);
        }
      });
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              return Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: buildContent(ctx, setSheetState),
                ),
              );
            },
          );
        },
      ).then((result) {
        if (result == true && context.mounted) {
          context.read<PersonalDetailsController>().fetchPersonalDetails(context: context);
        }
      });
    }
  }
}
