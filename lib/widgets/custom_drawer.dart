import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/helper/logout_helper.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/sync_back_service.dart';
import 'package:accounting_flutter/views/authentication_screens/login_screen.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CustomDrawerMenu extends StatefulWidget {
  final Function(String mainMenu, String subMenu)? onSubMenuTap;

  const CustomDrawerMenu({super.key, this.onSubMenuTap});

  @override
  State<CustomDrawerMenu> createState() => _CustomDrawerMenuState();
}

class _CustomDrawerMenuState extends State<CustomDrawerMenu>
    with TickerProviderStateMixin {
  int? expandedIndex;
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _menuItemKeys = {};
  final Map<int, AnimationController> _expandControllers = {};
  final Map<int, Animation<double>> _expandAnimations = {};
  final Map<int, Animation<double>> _fadeAnimations = {};
  bool _isKotModule = false;
  bool _isRetailModule = false;

  // Use the app's primary blue color
  static const Color _primaryBlue = AppColors.primaryBlueColor;

  final List<Map<String, dynamic>> menuItems = [
    {
      'icon': AppAssets.masters,
      'label': 'Masters',
      'subtitle': 'Items, Vendors & more',
      "sub_labels": [
        'Items',
        'Customers',
        'Vendors',
        'Ledger',
        'Category',
        'Manufacture',
        'Price List',
      ],
      'sub_icons': [
        Icons.inventory_2_outlined,
        Icons.people_outline_rounded,
        Icons.store_outlined,
        Icons.menu_book_outlined,
        Icons.category_outlined,
        Icons.factory_outlined,
        Icons.price_change_outlined,
      ],
    },
    {
      'icon': AppAssets.purchase,
      'label': 'Purchase',
      'subtitle': 'Entries & returns',
      "sub_labels": ['Purchase Entry', 'Purchase Return', 'Purchase Order'],
      'sub_icons': [
        Icons.add_shopping_cart_rounded,
        Icons.assignment_return_outlined,
        Icons.receipt_long_outlined,
      ],
    },
    {
      'icon': AppAssets.sales,
      'label': 'Sales',
      'subtitle': 'POS, returns & quotes',
      "sub_labels": ['POS Sales', 'Sales Return', 'Quotation'],
      'sub_icons': [
        Icons.point_of_sale_rounded,
        Icons.assignment_return_outlined,
        Icons.request_quote_outlined,
      ],
    },
    {
      'icon': AppAssets.sales,
      'label': 'Rental',
      'subtitle': 'Rental sales & returns',
      "sub_labels": ['Rental Sales', 'Rental History', 'Rental Return'],
      'sub_icons': [
        Icons.event_available_outlined,
        Icons.history_outlined,
        Icons.assignment_return_outlined,
      ],
    },
    {
      'icon': AppAssets.inventory,
      'label': 'Inventory',
      'subtitle': 'Stock transfers & more',
      "sub_labels": ['Stock Transfer', 'Stock Adjustment', 'Stock Adjustment History'],
      'sub_icons': [
        Icons.swap_horiz_outlined,
        Icons.tune_outlined,
        Icons.history_outlined,
      ],
    },
    {
      'icon': AppAssets.utilitiesIcon,      
      'label': 'Utilities',
      'subtitle': 'Tracking & pricing tools',
      "sub_labels": ['Serial No Tracking', 'Price Updater'],
      'sub_icons': [
        Icons.qr_code_rounded,
        Icons.price_change_outlined,
      ],
    },
    {
      'icon': AppAssets.accounts,
      'label': 'Accounts',
      'subtitle': 'Payments & receipts',
      "sub_labels": ['Payment Voucher', 'Receipt Voucher', 'Voucher History'],
      'sub_icons': [
        Icons.payments_outlined,
        Icons.receipt_outlined,
        Icons.history_rounded,
      ],
    },
    {
      'icon': AppAssets.graph,
      'label': 'Reports',
      'subtitle': 'Analytics & insights',
      "sub_labels": [
        'Sales Reports',
        'Purchase Reports',
        'Stock Reports',
        'Analysis Reports',
        'Customer Outstanding Report',
        'Tax Reports',
        'Accounts Report',
        'Day End Report',
      ],
      'sub_icons': [
        Icons.trending_up_rounded,
        Icons.shopping_bag_outlined,
        Icons.warehouse_outlined,
        Icons.analytics_outlined,
        Icons.account_balance_wallet_outlined,
        Icons.receipt_long_outlined,
        Icons.account_balance_outlined,
        Icons.summarize_outlined,
      ],
    },
    {
      'icon': AppAssets.users,
      'label': 'Users',
      'subtitle': 'Manage team',
      "sub_labels": ['Users'],
      'sub_icons': [
        Icons.manage_accounts_outlined,
      ],
    },
    {
      'icon': AppAssets.settings,
      'label': 'Tools',
      'subtitle': 'Settings & config',
      "sub_labels": [
        'General Settings',
        'Company Settings',
        'Online Store',
        'Online Catalog',
        'Online Orders',
        'Payment Services',
        'Receipt Templates',
        'Printer Settings',
        'Barcode Settings',
        'Import Data',
        'Clear Invoice',
      ],
      'sub_icons': [
        Icons.tune_rounded,
        Icons.business_outlined,
        Icons.store_outlined,
        Icons.menu_book_outlined,
        Icons.account_balance_outlined,
        Icons.description_outlined,
        Icons.print_outlined,
        Icons.upload_file_outlined,
        Icons.qr_code_rounded,
        Icons.delete_sweep_outlined,
        // 'Bulk Price Updater',
        
        // 'Device Settings',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUserModule();
    for (int i = 0; i < menuItems.length; i++) {
      _menuItemKeys[i] = GlobalKey();
      _expandControllers[i] = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );
      _expandAnimations[i] = CurvedAnimation(
        parent: _expandControllers[i]!,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      _fadeAnimations[i] = CurvedAnimation(
        parent: _expandControllers[i]!,
        curve: const Interval(0.3, 1.0, curve: Curves.easeIn),
        reverseCurve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      );
    }
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    if (mounted) {
      setState(() {
        _isKotModule = moduleName == 'kitchen_order_ticket';
        _isRetailModule = moduleName?.toLowerCase() == 'retail';
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    for (final controller in _expandControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _scrollToItem(int index) async {
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    final key = _menuItemKeys[index];
    if (key?.currentContext != null) {
      await Scrollable.ensureVisible(
        key!.currentContext!,
        alignment: 0.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _autoScrollAfterExpansion(int index) {
    void onStatus(AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        _expandControllers[index]?.removeStatusListener(onStatus);
        if (!mounted) return;
        final key = _menuItemKeys[index];
        if (key?.currentContext != null) {
          Scrollable.ensureVisible(
            key!.currentContext!,
            alignment: 0.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      }
    }
    _expandControllers[index]?.addStatusListener(onStatus);
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    final isTablet = shortestSide > 600;

    return Drawer(
      width: isTablet ? width * 0.35 : null,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: _primaryBlue.withOpacity(0.85),
        ),
        child: Column(
          children: [
            // ── Profile Header ──
            _buildProfileHeader(context, width, height, isTablet),

            // ── Menu Items ──
            Expanded(
              child: Builder(
                builder: (context) {
                  // Offline mode: show all modules same as online

                  List<Map<String, dynamic>> filteredMenuItems;
                  final isOffline = OfflineManager.isOffline;
                  if (_isKotModule) {
                    filteredMenuItems = menuItems.where((item) => item['label'] != 'Sales' && item['label'] != 'Rental' && !(isOffline && item['label'] == 'Users')).map((item) {
                          if (item['label'] == 'Masters') {
                            return <String, dynamic>{
                              ...item,
                              'sub_labels': <String>[...(item['sub_labels'] as List).cast<String>(), 'Tables', 'Bulk Price Updater'],
                              'sub_icons': <IconData>[...(item['sub_icons'] as List).cast<IconData>(), Icons.table_restaurant_outlined, Icons.price_change_outlined],
                            };
                          }
                          if (item['label'] == 'Utilities') {
                            // Remove 'Serial No Tracking' for KOT module
                            final labels = (item['sub_labels'] as List).cast<String>().where((l) => l != 'Serial No Tracking').toList();
                            final icons = <IconData>[...(item['sub_icons'] as List).cast<IconData>()];
                            final origLabels = (item['sub_labels'] as List).cast<String>();
                            final idx = origLabels.indexOf('Serial No Tracking');
                            if (idx >= 0 && idx < icons.length) icons.removeAt(idx);
                            return <String, dynamic>{
                              ...item,
                              'sub_labels': labels,
                              'sub_icons': icons,
                            };
                          }
                          return item;
                        }).toList();
                  } else if (_isRetailModule) {
                    final base = isOffline
                        ? menuItems.where((item) => item['label'] != 'Users').toList()
                        : menuItems;
                    filteredMenuItems = base.map((item) {
                      if (item['label'] == 'Masters') {
                        return <String, dynamic>{
                          ...item,
                          'sub_labels': <String>[...(item['sub_labels'] as List).cast<String>(), 'Area'],
                          'sub_icons': <IconData>[...(item['sub_icons'] as List).cast<IconData>(), Icons.location_on_outlined],
                        };
                      }
                      if (item['label'] == 'Utilities' && isOffline) {
                        // Replace 'Price Updater' with 'Offline Price Updater' when offline
                        final labels = (item['sub_labels'] as List).cast<String>().map((l) => l == 'Price Updater' ? 'Offline Price Updater' : l).toList();
                        return <String, dynamic>{
                          ...item,
                          'sub_labels': labels,
                        };
                      }
                      if (item['label'] == 'Sales') {
                        return <String, dynamic>{
                          ...item,
                          'sub_labels': <String>[...(item['sub_labels'] as List).cast<String>(), 'Local Sales'],
                          'sub_icons': <IconData>[...(item['sub_icons'] as List).cast<IconData>(), Icons.storefront_outlined],
                        };
                      }
                      return item;
                    }).toList();
                  } else {
                    filteredMenuItems = isOffline
                        ? menuItems.where((item) => item['label'] != 'Users').toList()
                        : menuItems;
                  }
                  return ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.only(
                  top: isTablet ? 12 : 8,
                  bottom: isTablet ? 16 : height * 0.01,
                ),
                itemCount: filteredMenuItems.length,
                itemBuilder: (context, index) {
                  final item = filteredMenuItems[index];
                  final bool isExpanded = expandedIndex == index;

                  return Column(
                    key: _menuItemKeys[index],
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Main menu item
                      _buildMainMenuItem(
                        item: item,
                        index: index,
                        isExpanded: isExpanded,
                        width: width,
                        isTablet: isTablet,
                      ),

                      // Sub-menu items
                      SizeTransition(
                        sizeFactor: _expandAnimations[index]!,
                        axisAlignment: -1.0,
                        child: FadeTransition(
                          opacity: _fadeAnimations[index]!,
                          child: _buildSubMenu(item, width, isTablet),
                        ),
                      ),
                    ],
                  );
                },
              );
                },
              ),
            ),

            // ── Logout Button ──
            _buildLogoutButton(width, height, isTablet),
          ],
        ),
      ),
    );
  }

  // ─── Profile Header ───────────────────────────────────────────────
  Widget _buildProfileHeader(
    BuildContext context,
    double width,
    double height,
    bool isTablet,
  ) {
    return Consumer<ItemsController>(
      builder: (context, value, child) {
        final userName = value.getAllPermissions.isNotEmpty
            ? value.getAllPermissions[0].userName ?? ''
            : '';
        final email = value.getAllPermissions.isNotEmpty
            ? value.getAllPermissions[0].userEmail ?? ''
            : '';
        final initials = userName.isNotEmpty
            ? userName
                .split(' ')
                .where((w) => w.isNotEmpty)
                .take(2)
                .map((w) => w[0].toUpperCase())
                .join()
            : 'U';

        return Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + (isTablet ? 20 : 16),
            bottom: isTablet ? 24 : 20,
            left: isTablet ? 28 : 20,
            right: isTablet ? 28 : 20,
          ),
          decoration: BoxDecoration(
            color: _primaryBlue.withOpacity(0.15),
          ),
          child: Column(
            children: [
              // Close button row
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: isTablet ? 36 : 32,
                      height: isTablet ? 36 : 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: isTablet ? 20 : 18,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isTablet ? 12 : 10),

              // Avatar + Info Row
              Row(
                children: [
                  // Avatar
                  Container(
                    width: isTablet ? 56 : 50,
                    height: isTablet ? 56 : 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: TextStyle(
                          fontSize: isTablet ? 20 : 18,
                          fontWeight: FontWeight.w700,
                          color: _primaryBlue,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: isTablet ? 16 : 14),

                  // Name & Email
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName.capitalizeFirst(),
                          style: TextStyle(
                            fontSize: isTablet ? 18 : 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          email,
                          style: TextStyle(
                            fontSize: isTablet ? 13 : 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white60,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Main Menu Item ───────────────────────────────────────────────
  Widget _buildMainMenuItem({
    required Map<String, dynamic> item,
    required int index,
    required bool isExpanded,
    required double width,
    required bool isTablet,
  }) {
    return GestureDetector(
      onTap: () async {
        if (isExpanded) {
          // Collapse current
          _expandControllers[index]?.reverse();
          setState(() => expandedIndex = null);
        } else {
          // Collapse previous if any
          if (expandedIndex != null) {
            _expandControllers[expandedIndex!]?.reverse();
          }
          setState(() => expandedIndex = index);
          // Scroll to item first, then expand, then auto-scroll after done
          await _scrollToItem(index);
          if (mounted) {
            _autoScrollAfterExpansion(index);
            _expandControllers[index]?.forward();
          }
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: EdgeInsets.symmetric(
          horizontal: isTablet ? 16 : 12,
          vertical: isTablet ? 3 : 2,
        ),
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 14 : 12,
          horizontal: isTablet ? 16 : 14,
        ),
        decoration: BoxDecoration(
          color: isExpanded
              ? Colors.white.withOpacity(0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: isExpanded
              ? Border.all(color: Colors.white.withOpacity(0.2), width: 1)
              : null,
        ),
        child: Row(
          children: [
            // Icon container
            Container(
              width: isTablet ? 40 : 36,
              height: isTablet ? 40 : 36,
              decoration: BoxDecoration(
                color: isExpanded
                    ? Colors.white.withOpacity(0.2)
                    : Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Image.asset(
                  item['icon'],
                  color: Colors.white,
                  width: isTablet ? 21 : 19,
                ),
              ),
            ),
            SizedBox(width: isTablet ? 14 : 12),

            // Label + subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['label'],
                    style: TextStyle(
                      fontSize: isTablet ? 17 : 16,
                      fontWeight: isExpanded ? FontWeight.w700 : FontWeight.w600,
                      color: isExpanded ? Colors.white : Colors.white.withOpacity(0.9),
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['subtitle'] ?? '',
                    style: TextStyle(
                      fontSize: isTablet ? 13 : 12,
                      fontWeight: FontWeight.w400,
                      color: isExpanded
                          ? Colors.white54
                          : Colors.white.withOpacity(0.35),
                    ),
                  ),
                ],
              ),
            ),

            // Expand arrow
            AnimatedRotation(
              turns: isExpanded ? 0.25 : 0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                color: isExpanded ? Colors.white : Colors.white54,
                size: isTablet ? 16 : 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Sub Menu ─────────────────────────────────────────────────────
  Widget _buildSubMenu(
    Map<String, dynamic> item,
    double width,
    bool isTablet,
  ) {
    final subLabels = item['sub_labels'] as List;
    final subIcons = item['sub_icons'] as List<IconData>? ?? [];

    return Container(
      margin: EdgeInsets.only(
        left: isTablet ? 40 : 34,
        right: isTablet ? 20 : 16,
        bottom: 8,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Vertical connector line
            Container(
              width: 2,
              margin: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 12),

            // Sub-menu labels
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(subLabels.length, (subIndex) {
                  final subLabel = subLabels[subIndex];
                  final hasIcon = subIndex < subIcons.length;

                  return GestureDetector(
                    onTap: () {
                      widget.onSubMenuTap?.call(item['label'], subLabel);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        vertical: isTablet ? 11 : 10,
                        horizontal: isTablet ? 14 : 12,
                      ),
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          // Dot / Icon
                          if (hasIcon)
                            Icon(
                              subIcons[subIndex],
                              size: isTablet ? 19 : 17,
                              color: Colors.white54,
                            )
                          else
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                            ),
                          SizedBox(width: isTablet ? 14 : 12),
                          Expanded(
                            child: Text(
                              subLabel,
                              style: TextStyle(
                                fontSize: isTablet ? 15 : 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.75),
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.white24,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Logout Button ────────────────────────────────────────────────
  Widget _buildLogoutButton(double width, double height, bool isTablet) {
    return Container(
      margin: EdgeInsets.only(
        left: isTablet ? 16 : 12,
        right: isTablet ? 16 : 12,
        bottom: MediaQuery.of(context).padding.bottom + (isTablet ? 16 : 12),
        top: 4,
      ),
      child: GestureDetector(
        onTap: () async {
          // Check for unsynced pending data before showing logout dialog
          if (!OfflineManager.isOffline) {
            final syncService = SyncBackService();
            final pendingCount = await syncService.pendingCount();
            final pendingItemsCount = await syncService.pendingItemsCount();
            final pendingPurchasesCount = await syncService.pendingPurchasesCount();
            final totalPending = pendingCount + pendingItemsCount + pendingPurchasesCount;

            if (totalPending > 0 && mounted) {
              final action = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.cloud_upload_outlined, color: Colors.orange.shade700, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Pending Data'),
                    ],
                  ),
                  content: Text(
                    'You have $totalPending unsynced record${totalPending == 1 ? '' : 's'}. '
                    'If you logout now, this data will be lost.\n\n'
                    'Would you like to sync before logging out?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Cancel', style: TextStyle(color: AppColors.mediumGrey)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, 'force'),
                      child: Text('Logout Anyway', style: TextStyle(color: Colors.red.shade600)),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx, 'sync'),
                      icon: const Icon(Icons.sync, size: 16, color: Colors.white),
                      label: const Text('Sync & Logout', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              );

              if (action == null || !mounted) return;

              if (action == 'sync') {
                // Try to sync first
                if (ConnectivityService().isConnected) {
                  NotifySnackBar.show('Syncing pending data...', SnackBarType.Success);
                  await ConnectivityService().triggerSync();

                  // Recheck
                  final remaining = await syncService.pendingCount() + await syncService.pendingItemsCount() + await syncService.pendingPurchasesCount();
                  if (remaining > 0 && mounted) {
                    NotifySnackBar.show(
                      '$remaining record${remaining == 1 ? '' : 's'} failed to sync. Please try again.',
                      SnackBarType.Fail,
                    );
                    return;
                  }
                } else {
                  if (mounted) {
                    NotifySnackBar.show(
                      'No internet connection. Connect to sync before logging out.',
                      SnackBarType.Fail,
                    );
                  }
                  return;
                }
              }
              // action == 'force' falls through to logout
            }
          }

          if (!mounted) return;
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.logout_rounded, color: AppColors.primaryBlueColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Text('Logout'),
                ],
              ),
              content: const Text('Are you sure you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.mediumGrey),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await LogoutHelper.resetAllControllers(context);
                    NotifySnackBar.show(
                      "Logged out successfully",
                      SnackBarType.Success,
                    );
                    if (context.mounted) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => LoginScreen()),
                        (route) => false,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: const Text('Logout', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: isTablet ? 14 : 13,
            horizontal: isTablet ? 20 : 16,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.logout_rounded,
                color: Colors.white,
                size: isTablet ? 22 : 20,
              ),
              SizedBox(width: isTablet ? 12 : 10),
              Text(
                'Logout',
                style: TextStyle(
                  fontSize: isTablet ? 16 : 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
