import 'dart:developer';

import 'package:accounting_flutter/utils/app_text.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/app_colors.dart';
import '../utils/app_text_styles.dart';
import '../views/bottom_navigation_bar/controller/navigation_controller.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final bool showBackButton;
  final VoidCallback? callback;
  final bool? showNotification;
  final bool? centerTitle;
  final bool? showChatIcon;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final PreferredSizeWidget? bottom;

  const CustomAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.showBackButton = true,
    this.actions,
    this.backgroundColor,
    this.showNotification = false,
    this.showChatIcon = false,
    this.callback,
    this.centerTitle = false,
    this.bottom,
  });

  void _handleBackPress(BuildContext context) {
    final navController = Provider.of<NavigationController>(
      context,
      listen: false,
    );

    // Check if there are pages in the navigation stack
    if (Navigator.canPop(context)) {
      // If yes, just pop normally (e.g., going from Product Detail back to Purchase Entry)
      log("Popping screen from navigation stack");
      Navigator.pop(context);
    } else if (navController.isSubMenuActive()) {
      // If no pages in stack but sub-menu is active, clear sub-menu
      log("Clearing sub-menu, back to home");
      navController.clearSubMenu();
    } else {
      // If no sub-menu and no pages, execute callback or pop
      if (callback != null) {
        callback!();
      } else {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;

    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.whiteColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
              spreadRadius: 0,
            ),
          ],
        ),
        child: AppBar(
          backgroundColor: backgroundColor ?? AppColors.whiteColor,
          surfaceTintColor: backgroundColor ?? AppColors.whiteColor,
          elevation: 0,
          centerTitle: centerTitle ?? false,
          automaticallyImplyLeading: false,
          actionsPadding: EdgeInsets.only(right: width * 0.03),
          actions: [...?actions],
          bottom: bottom,
          title: titleWidget ?? AppText(
            text: title,
            style: appTextStyle(
              16,
              FontWeight.w700,
              AppColors.primaryTextColor,
            ),
          ),
          leading: showBackButton
              ? SizedBox(
                  width: 48,
                  height: 48,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _handleBackPress(context),
                    child: const Center(
                      child: Icon(Icons.arrow_back, size: 24),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );
}
