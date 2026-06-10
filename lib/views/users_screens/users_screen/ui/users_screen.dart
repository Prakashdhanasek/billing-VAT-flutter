import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/users_screen/widgets/add_user_dialog.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final ValueNotifier<int> _selectedTabIndex = ValueNotifier<int>(0);

  @override
  void dispose() {
    _selectedTabIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Administrator',
        showBackButton: true,
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height * 0.02,
        ),
        child: FloatingActionButton(
          backgroundColor: AppColors.primaryBlueColor,
          onPressed: () {
            // showModalBottomSheet(
            //   context: context,
            //   isScrollControlled: true,
            //   builder: (context) => const AddUserDialog(),
            // );
          },
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Padding(
        padding: EdgeInsets.only(
          top: height * 0.015,
          left: width * 0.05,
          right: width * 0.05,
          bottom: height * 0.06,
        ),
        child: Column(
          spacing: height * 0.02,
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search Users...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        // Handle search input change
                      },
                      onClear: () {
                        // Handle clear action
                      },
                    ),
                  ),
                ),
                //filter box
                GestureDetector(
                  onTap: () {
                    // showModalBottomSheet(
                    //   context: context,
                    //   isScrollControlled: true,
                    //   builder: (context) => const PurchaseEntryFilterDialog(),
                    // );
                  },
                  child: Container(
                    height: height * 0.06,
                    width: width * 0.12,
                    margin: EdgeInsets.only(left: width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Custom Tab Bar with Containers
            Container(
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.all(width * 0.01),
              child: ValueListenableBuilder<int>(
                valueListenable: _selectedTabIndex,
                builder: (context, selectedIndex, child) {
                  return Row(
                    children: [
                      _buildTabContainer('Admin', 0, selectedIndex),
                      SizedBox(width: width * 0.01),
                      _buildTabContainer('Manager', 1, selectedIndex),
                      SizedBox(width: width * 0.01),
                      _buildTabContainer('Staff', 2, selectedIndex),
                    ],
                  );
                },
              ),
            ),

            // Content View
            Expanded(
              child: ValueListenableBuilder<int>(
                valueListenable: _selectedTabIndex,
                builder: (context, selectedIndex, child) {
                  String userType = selectedIndex == 0
                      ? 'Admin'
                      : selectedIndex == 1
                      ? 'Manager'
                      : 'Staff';
                  return _buildUserList(userType, selectedIndex);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContainer(String title, int index, int selectedIndex) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final isSelected = index == selectedIndex;

    return GestureDetector(
      onTap: () {
        _selectedTabIndex.value = index;
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.012,
          horizontal: width * 0.06,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: AppText(
            text: title,
            style: appTextStyle(
              14,
              FontWeight.w600,
              isSelected ? Colors.white : AppColors.mediumGrey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserList(String userType, int selectedIndex) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: MediaQuery.of(context).size.height * 0.02,
      ),
      child: ListView.builder(
        itemCount: 15, // Demo item count
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              // Handle user tap
            },
            child: Container(
              margin: EdgeInsets.only(
                bottom: MediaQuery.of(context).size.height * 0.015,
              ),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: height * 0.015,
                ),
                child: Row(
                  children: [
                    // Leading Avatar
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.green, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 25,
                        backgroundColor: AppColors.primaryBlueColor.withOpacity(
                          0.1,
                        ),
                        child: selectedIndex == 0
                            ? Image.asset(AppAssets.admin, cacheHeight: 28)
                            : selectedIndex == 1
                            ? Image.asset(
                                AppAssets.person,
                                cacheHeight: 28,
                                color: AppColors.primaryBlueColor,
                              )
                            : Image.asset(
                                AppAssets.users,
                                cacheHeight: 28,
                                color: AppColors.primaryBlueColor,
                              ),
                      ),
                    ),
                    SizedBox(width: width * 0.04),

                    // Main Content Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppText(
                                text: '$userType ${index + 1}',
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.primaryTextColor,
                                ),
                              ),

                              Spacer(),
                              PopupMenuButton(
                                color: Colors.white,
                                onSelected: (value) {
                                  if (value == 'edit') {
                                  } else if (value == 'delete') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: AppText(
                                          text: 'Purchase entry deleted',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        backgroundColor: Colors.red,
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                itemBuilder: (BuildContext context) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit,
                                          color: AppColors.primaryBlueColor,
                                          size: 18,
                                        ),
                                        SizedBox(width: width * 0.03),
                                        AppText(
                                          text: 'Edit',
                                          style: appTextStyle(
                                            14,
                                            FontWeight.w500,
                                            AppColors.primaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                          size: 18,
                                        ),
                                        SizedBox(width: width * 0.03),
                                        AppText(
                                          text: 'Delete',
                                          style: appTextStyle(
                                            14,
                                            FontWeight.w500,
                                            Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                child: Icon(Icons.more_vert_outlined),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.008),
                          Container(
                            width: width * 0.15,
                            decoration: BoxDecoration(
                              color: selectedIndex == 0
                                  ? AppColors.lightRed.withOpacity(0.2)
                                  : selectedIndex == 1
                                  ? AppColors.yellow.withOpacity(0.2)
                                  : AppColors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: EdgeInsetsGeometry.symmetric(
                                vertical: height * 0.004,
                                horizontal: width * 0.02,
                              ),
                              child: Center(
                                child: AppText(
                                  text: 'user${index + 1}',
                                  style: appTextStyle(
                                    14,
                                    FontWeight.w500,
                                    selectedIndex == 0
                                        ? AppColors.redColor
                                        : selectedIndex == 1
                                        ? AppColors.yellow
                                        : AppColors.green,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
