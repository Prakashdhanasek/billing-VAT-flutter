import 'dart:developer';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/permission_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UserPermissionScreen extends StatefulWidget {
  final String userId;
  final String userName;

  const UserPermissionScreen({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<UserPermissionScreen> createState() => _UserPermissionScreenState();
}

class _UserPermissionScreenState extends State<UserPermissionScreen> {
  bool _isKotModule = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadModuleAndPermissions();
    });
  }

  Future<void> _loadModuleAndPermissions() async {
    final moduleName = await SecureStorage.getUserModuleName();
    log('UserPermissionScreen: moduleName=$moduleName, isKot=${moduleName != null && (moduleName.contains('kitchen') || moduleName.contains('kot'))}');
    if (mounted) {
      setState(() {
        _isKotModule = moduleName != null &&
            (moduleName.contains('kitchen') || moduleName.contains('kot'));
      });
    }
    await _fetchPermissions();
  }

  Future<void> _fetchPermissions() async {
    if (mounted) {
      await Provider.of<PermissionController>(
        context,
        listen: false,
      ).getUserPermission(context: context, userId: widget.userId);
    }
  }

  Future<void> _updatePermissions() async {
    final controller = Provider.of<PermissionController>(
      context,
      listen: false,
    );
    await controller.updateUserPermissions(
      context: context,
      userId: widget.userId,
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'User Permissions',
        showBackButton: true,
      ),
      bottomNavigationBar: Consumer<PermissionController>(
        builder: (context, controller, child) {
          if (controller.userPermission == null) {
            return const SizedBox.shrink();
          }

          return Container(
            padding: EdgeInsets.all(width * 0.05),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: ElevatedButton(
                onPressed: controller.hasModifications
                    ? _updatePermissions
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: controller.hasModifications
                      ? AppColors.primaryBlueColor
                      : AppColors.mediumGrey,
                  padding: EdgeInsets.symmetric(vertical: height * 0.018),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: AppColors.mediumGrey,
                ),
                child: AppText(
                  text: controller.hasModifications
                      ? 'Update Permissions (${controller.modifiedPermissions.length})'
                      : 'Update Permissions',
                  style: appTextStyle(16, FontWeight.w700, Colors.white),
                ),
              ),
            ),
          );
        },
      ),
      body: Consumer<PermissionController>(
        builder: (context, controller, child) {
          // Show loading state - LoaderOverlay is already shown in controller
          if (controller.isLoading && controller.userPermission == null) {
            return const SizedBox.shrink();
          }

          // Show error state if no data
          if (controller.userPermission == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: AppColors.mediumGrey,
                  ),
                  SizedBox(height: height * 0.02),
                  AppText(
                    text: 'Failed to load permissions',
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  ElevatedButton(
                    onPressed: _fetchPermissions,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }

          final permissions = (controller.userPermission!.permissions ?? [])
              .where((p) => !(_isKotModule && (p.permissionCode == 'MANAGE_DISCOUNT' || p.permissionCode == 'DELETE_INVOICE' || p.permissionCode == 'UPDATE_PRICE_IN_BILL')))
              .toList();

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.02,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Info Card
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.04,
                          vertical: height * 0.015,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withOpacity(0.1),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primaryBlueColor,
                                    AppColors.primaryBlueColor.withOpacity(0.8),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: AppText(
                                  text:
                                      (controller.userPermission!.userName ??
                                              'U')[0]
                                          .toUpperCase(),
                                  style: appTextStyle(
                                    18,
                                    FontWeight.w700,
                                    Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: width * 0.03),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text:
                                        controller.userPermission!.userName ??
                                        'Unknown User',
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w600,
                                      AppColors.primaryTextColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (controller.userPermission!.userEmail !=
                                      null)
                                    AppText(
                                      text:
                                          controller.userPermission!.userEmail!,
                                      style: appTextStyle(
                                        11,
                                        FontWeight.w500,
                                        AppColors.mediumGrey,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.02),

                // Permissions Header
                AppText(
                  text: 'Permissions (${permissions.length})',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                SizedBox(height: height * 0.015),

                // Permissions List
                Expanded(
                  child: permissions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: 'No permissions assigned',
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.mediumGrey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.withOpacity(0.2),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: permissions.length,
                            separatorBuilder: (context, index) => Divider(
                              color: Colors.grey.withOpacity(0.2),
                              height: 1,
                            ),
                            itemBuilder: (context, index) {
                              final permission = permissions[index];
                              final permissionId = permission.id ?? 0;
                              final originalValue =
                                  permission.isGranted ?? false;
                              final currentValue = controller
                                  .getPermissionValue(
                                    permissionId,
                                    originalValue,
                                  );

                              return Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: width * 0.04,
                                  vertical: height * 0.012,
                                ),
                                child: Row(
                                  children: [
                                    // Permission Details
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          AppText(
                                            text:
                                                permission.permissionName ??
                                                'Unknown Permission',
                                            style: appTextStyle(
                                              13,
                                              FontWeight.w600,
                                              AppColors.primaryTextColor,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (permission.description != null &&
                                              permission
                                                  .description!
                                                  .isNotEmpty) ...[
                                            SizedBox(height: height * 0.003),
                                            AppText(
                                              text: permission.description!,
                                              style: appTextStyle(
                                                11,
                                                FontWeight.w500,
                                                AppColors.mediumGrey,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: width * 0.02),

                                    // Toggle Switch
                                    Transform.scale(
                                      scale: 0.85,
                                      child: Switch(
                                        value: currentValue,
                                        onChanged: (value) {
                                          controller.togglePermission(
                                            permissionId,
                                            currentValue,
                                          );
                                        },
                                        activeColor: AppColors.primaryBlueColor,
                                        activeTrackColor: AppColors
                                            .primaryBlueColor
                                            .withOpacity(0.3),
                                        inactiveThumbColor:
                                            AppColors.mediumGrey,
                                        inactiveTrackColor: AppColors.mediumGrey
                                            .withOpacity(0.3),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
