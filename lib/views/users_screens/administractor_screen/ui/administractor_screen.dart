import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/add_user_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/widgets/add_admin_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/widgets/add_user_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/widgets/add_waiter_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/widgets/user_filter_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/user_permission_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final ValueNotifier<int> _selectedTabIndex = ValueNotifier<int>(0);
  String _searchQuery = '';
  int? _selectedBranchId;
  String? _currentUserRole;
  bool _isRetailModule = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentUserRoleAndFetch();
    });
  }

  Future<void> _loadCurrentUserRoleAndFetch() async {
    final role = await SecureStorage.getUserRole();
    final moduleName = await SecureStorage.getUserModuleName();
    if (mounted) {
      setState(() {
        _currentUserRole = role;
        _isRetailModule = moduleName?.toLowerCase() == 'retail';
      });
      final r = role?.toLowerCase();
      if (r != 'waiter' && r != 'staff') {
        _fetchUsers();
      }
    }
  }

  Future<void> _fetchUsers() async {
    if (mounted) {
      await Provider.of<AddUserController>(context, listen: false)
          .getAllUsers(context: context);
    }
  }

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
      backgroundColor: Color(0xFFF8F9FA),
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Users',
        showBackButton: true,
        callback: () {
          final navController = Provider.of<NavigationController>(
            context,
            listen: false,
          );
          navController.clearSubMenu();
        },
      ),
      body: Column(
        children: [
          // Tab Bar Container
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: 12,
            ),
            child: Container(
              height: 44,
              padding: EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ValueListenableBuilder<int>(
                valueListenable: _selectedTabIndex,
                builder: (context, selectedIndex, child) {
                  return Row(
                    children: [
                      _buildTabContainer('Admin', 0, selectedIndex),
                      SizedBox(width: 3),
                      _buildTabContainer('Manager', 1, selectedIndex),
                      SizedBox(width: 3),
                      _buildTabContainer('Staff', 2, selectedIndex),
                      if (!_isRetailModule) ...[
                        SizedBox(width: 3),
                        _buildTabContainer('Waiter', 3, selectedIndex),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),

          // Search and Filter Row
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: SearchFieldWidget(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                      backgroundColor: Colors.white,
                      hintText: 'Search users...',
                      iconSize: 18,
                      hintFontSize: 13,
                      textFontSize: 13,
                      boxShadow: [],
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      onClear: () {
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    ),
                  ),
                ),
                // Filter button - only show for Manager and Staff tabs
                ValueListenableBuilder<int>(
                  valueListenable: _selectedTabIndex,
                  builder: (context, selectedIndex, child) {
                    if (selectedIndex == 0) return SizedBox.shrink();
                    
                    return GestureDetector(
                      onTap: () async {
                        await Provider.of<BranchController>(context, listen: false)
                            .getBranches(context: context);
                        
                        if (context.mounted) {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (context) => UserFilterDialog(
                              selectedBranchId: _selectedBranchId,
                              onApplyFilter: (branchId) {
                                setState(() {
                                  _selectedBranchId = branchId;
                                });
                              },
                            ),
                          );
                        }
                      },
                      child: Container(
                        height: 44,
                        width: 44,
                        margin: EdgeInsets.only(left: 10),
                        decoration: BoxDecoration(
                          gradient: _selectedBranchId != null
                              ? LinearGradient(
                                  colors: [AppColors.primaryBlueColor, AppColors.primaryBlueColor.withOpacity(0.8)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: _selectedBranchId != null ? null : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: _selectedBranchId != null
                                  ? AppColors.primaryBlueColor.withOpacity(0.3)
                                  : Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: _selectedBranchId != null
                                  ? Colors.white
                                  : Colors.grey.shade600,
                            ),
                            if (_selectedBranchId != null)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 1),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Filter indicator chip
          if (_selectedBranchId != null)
            Padding(
              padding: EdgeInsets.only(left: width * 0.04, right: width * 0.04, bottom: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedBranchId = null;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryBlueColor.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.store_rounded,
                            color: AppColors.primaryBlueColor,
                            size: 14,
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Branch Filter",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryBlueColor,
                            ),
                          ),
                          SizedBox(width: 6),
                          Container(
                            padding: EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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
                    : selectedIndex == 2
                    ? 'Staff'
                    : 'Waiter';
                return _buildUserList(userType, selectedIndex);
              },
            ),
          ),
        ],
      ),
      
      // Bottom Add Button - hidden for Staff and Waiter roles
      bottomNavigationBar: (_currentUserRole?.toLowerCase() == 'staff' || _currentUserRole?.toLowerCase() == 'waiter')
          ? null
          : ValueListenableBuilder<int>(
        valueListenable: _selectedTabIndex,
        builder: (context, selectedIndex, child) {
          String userType = selectedIndex == 0
              ? 'Admin'
              : selectedIndex == 1
              ? 'Manager'
              : selectedIndex == 2
              ? 'Staff'
              : 'Waiter';

          IconData icon = selectedIndex == 0
              ? Icons.admin_panel_settings_rounded
              : selectedIndex == 1
              ? Icons.manage_accounts_rounded
              : selectedIndex == 2
              ? Icons.person_add_rounded
              : Icons.room_service_rounded;

          return Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: GestureDetector(
                onTap: () async {
                  if (selectedIndex == 0) {
                    if (context.mounted) {
                      await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => const AddAdminDialog(),
                      );
                      _fetchUsers();
                    }
                  } else if (selectedIndex == 3) {
                    // Waiter tab
                    if (context.mounted) {
                      await Provider.of<BranchController>(context, listen: false)
                          .getBranches(context: context);
                    }
                    if (context.mounted) {
                      await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => const AddWaiterDialog(),
                      );
                      _fetchUsers();
                    }
                  } else {
                    if (context.mounted) {
                      await Provider.of<BranchController>(context, listen: false)
                          .getBranches(context: context);
                    }
                    if (context.mounted) {
                      await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => AddUserDialog(userRole: userType),
                      );
                      _fetchUsers();
                    }
                  }
                },
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primaryBlueColor, AppColors.primaryBlueColor.withOpacity(0.85)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlueColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Add New $userType',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabContainer(String title, int index, int selectedIndex) {
    final isSelected = index == selectedIndex;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _selectedTabIndex.value = index;
        },
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlueColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserList(String userType, int selectedIndex) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;
    
    return Consumer<AddUserController>(
      builder: (context, userController, child) {
        // Filter users based on selected role
        final filteredUsers = userController.users
            .where((user) {
              final userRole = user.role?.toLowerCase() ?? '';
              final selectedRole = userType.toLowerCase();
              
              // Handle "Administrator" mapping to "Admin"
              if (selectedRole == 'admin' && userRole == 'administrator') {
                return true;
              }
              
              return userRole == selectedRole;
            })
            .toList();

        // Apply branch filter
        final branchFilteredUsers = _selectedBranchId == null
            ? filteredUsers
            : filteredUsers.where((user) => user.branchId == _selectedBranchId).toList();

        // Apply search filter
        final searchFilteredUsers = _searchQuery.isEmpty
            ? branchFilteredUsers
            : branchFilteredUsers.where((user) {
                final query = _searchQuery.toLowerCase();
                final fullName = user.fullName?.toLowerCase() ?? '';
                final phone = user.phone?.toLowerCase() ?? '';
                final email = user.email?.toLowerCase() ?? '';
                
                return fullName.contains(query) ||
                       phone.contains(query) ||
                       email.contains(query);
              }).toList();

        // Show loading state
        if (userController.isLoading && userController.users.isEmpty) {
          return  SizedBox.shrink();
        }

        // Show no permission state for Waiter/Staff
        final currentRole = _currentUserRole?.toLowerCase();
        if (currentRole == 'waiter' || currentRole == 'staff') {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 80,
                  color: AppColors.mediumGrey,
                ),
                SizedBox(height: height * 0.02),
                AppText(
                  text: "You don't have permission",
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                SizedBox(height: height * 0.01),
                AppText(
                  text: 'Contact your administrator for access',
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.hintTextColor,
                  ),
                ),
              ],
            ),
          );
        }

        // Show empty state
        if (searchFilteredUsers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _searchQuery.isEmpty
                      ? Icons.people_outline
                      : Icons.search_off,
                  size: 80,
                  color: AppColors.mediumGrey,
                ),
                SizedBox(height: height * 0.02),
                AppText(
                  text: _searchQuery.isEmpty
                      ? 'No ${userType}s found'
                      : 'No results found',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.mediumGrey,
                  ),
                ),
                SizedBox(height: height * 0.01),
                AppText(
                  text: _searchQuery.isEmpty
                      ? 'Add a new $userType to get started'
                      : 'Try a different search term',
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.hintTextColor,
                  ),
                ),
              ],
            ),
          );
        }

        // Show users list
        return ListView.builder(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.04,
            vertical: 8,
          ),
          itemCount: searchFilteredUsers.length,
          itemBuilder: (context, index) {
            final user = searchFilteredUsers[index];
            
            return GestureDetector(
              onTap: () {
                // No permission screen for waiters
                if (selectedIndex == 3) return;
                if (_currentUserRole?.toLowerCase() == 'staff' || _currentUserRole?.toLowerCase() == 'waiter') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("You don't have permission to access this"),
                      backgroundColor: Colors.red.shade600,
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => UserPermissionScreen(
                      userId: user.id?.toString() ?? '',
                      userName: user.fullName ?? 'Unknown User',
                    ),
                  ),
                );
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      // Avatar with gradient
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: selectedIndex == 0
                                ? [Color(0xFF6366F1), Color(0xFF8B5CF6)]
                                : selectedIndex == 1
                                ? [Color(0xFFF59E0B), Color(0xFFFBBF24)]
                                : selectedIndex == 2
                                ? [Color(0xFF10B981), Color(0xFF34D399)]
                                : [Color(0xFFEC4899), Color(0xFFF472B6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Icon(
                            selectedIndex == 0
                                ? Icons.admin_panel_settings_rounded
                                : selectedIndex == 1
                                ? Icons.manage_accounts_rounded
                                : selectedIndex == 2
                                ? Icons.person_rounded
                                : Icons.room_service_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      SizedBox(width: 14),

                      // User details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName?.capitalizeFirst() ?? 'Unknown',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.phone_rounded,
                                  size: 13,
                                  color: Colors.grey.shade500,
                                ),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    user.phone ?? 'No phone',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (selectedIndex != 0 && user.branchName != null) ...[
                              SizedBox(height: 6),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: selectedIndex == 1
                                      ? Color(0xFFFEF3C7)
                                      : selectedIndex == 3
                                      ? Color(0xFFFCE7F3)
                                      : Color(0xFFD1FAE5),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.store_rounded,
                                      size: 11,
                                      color: selectedIndex == 1
                                          ? Color(0xFFD97706)
                                          : selectedIndex == 3
                                          ? Color(0xFFDB2777)
                                          : Color(0xFF059669),
                                    ),
                                    SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        user.branchName!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: selectedIndex == 1
                                              ? Color(0xFFD97706)
                                              : selectedIndex == 3
                                              ? Color(0xFFDB2777)
                                              : Color(0xFF059669),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Toggle for waiter, arrow for others
                      if (selectedIndex == 3)
                        GestureDetector(
                          onTap: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  (user.isActive ?? true) ? 'Deactivate Waiter' : 'Activate Waiter',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                content: Text(
                                  (user.isActive ?? true)
                                      ? 'Are you sure you want to deactivate ${user.fullName ?? 'this waiter'}?'
                                      : 'Are you sure you want to activate ${user.fullName ?? 'this waiter'}?',
                                  style: TextStyle(fontSize: 14),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: (user.isActive ?? true)
                                          ? Colors.red.shade600
                                          : AppColors.green,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text((user.isActive ?? true) ? 'Deactivate' : 'Activate'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true && context.mounted) {
                              await Provider.of<AddUserController>(context, listen: false)
                                  .toggleWaiterStatus(
                                context: context,
                                userId: user.id ?? '',
                              );
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: (user.isActive ?? true)
                                  ? Colors.red.shade50
                                  : AppColors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: (user.isActive ?? true)
                                    ? Colors.red.shade200
                                    : AppColors.green.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  (user.isActive ?? true)
                                      ? Icons.toggle_on_rounded
                                      : Icons.toggle_off_rounded,
                                  size: 18,
                                  color: (user.isActive ?? true)
                                      ? Colors.red.shade600
                                      : AppColors.green,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  (user.isActive ?? true) ? 'Active' : 'Inactive',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: (user.isActive ?? true)
                                        ? Colors.red.shade600
                                        : AppColors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  'Delete User',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                content: Text(
                                  'Are you sure you want to delete ${user.fullName ?? 'this user'}?',
                                  style: TextStyle(fontSize: 14),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text('Cancel'),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red.shade600,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true && context.mounted) {
                              await Provider.of<AddUserController>(context, listen: false)
                                  .deleteUser(
                                context: context,
                                userId: user.id ?? '',
                              );
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: Colors.red.shade600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
