import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/ui/payment_voucher_screen.dart';
import 'package:accounting_flutter/views/accounts_screens/receipt_voucher_screen/ui/receipt_voucher_screen.dart';
import 'package:accounting_flutter/views/accounts_screens/voucher_history_screen/ui/voucher_history_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/widget/custom_nav_bar.dart';
import 'package:accounting_flutter/views/home_screen/ui/home_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/delivery_note_screen/ui/delivery_note_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/opening_stock_screen/ui/opening_stock_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/ui/receipt_note_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_screen/ui/stock_adjustment_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_history_screen/ui/stock_adjustment_history_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/serial_tracking_screen/ui/serial_tracking_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/price_list_screen/ui/price_list_screen.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/ui/category_screen.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/customers_screen.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/ui/ledger_screen.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/ui/manufacturer_screen.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/ui/table_screen.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/salesman_screen.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/area_screen.dart';
import 'package:accounting_flutter/views/master_screens/stock_transfer_screen/ui/stock_transfer_screen.dart';
import 'package:accounting_flutter/views/master_screens/price_updater_screen/ui/retail_price_updater_screen.dart';
import 'package:accounting_flutter/views/master_screens/price_updater_screen/ui/offline_price_updater_screen.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_screen/ui/offline_stock_adjustment_screen.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/vender_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/ui/purchase_entry_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/ui/purchase_order_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/ui/purchase_return_screen.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/ui/analysis_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/day_end_report_screen/ui/day_end_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/ui/customer_oustanding_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/ui/purchase_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/sales_report_screen/ui/sales_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/ui/stock_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/tax_report_screen/tax_report_screen.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/ui/accounts_report_screen.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/ui/pos_sales_return.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/pos_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/local_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/rental_sales_screen.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/rental_history_screen.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/rental_return_screen.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/ui/kot_bulk_price_updater_screen.dart';
import 'package:accounting_flutter/views/kot_screens/kot_screen.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/quatation_screen.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/ui/general_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/online_store_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/admin_online_orders_screen.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/online_catalog_screen.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/ui/payment_service_screen.dart';
import 'package:accounting_flutter/views/tools_screens/bulk_price_updater_screen/ui/bulk_price_updater_screen.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/ui/company_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/default_settings_screen/ui/default_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/device_settings_screen/ui/device_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/ui/master_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/ui/receipt_template_selection_screen.dart';
import 'package:accounting_flutter/views/tools_screens/printer_configuration_screen/ui/printer_configuration_screen.dart';
import 'package:accounting_flutter/views/tools_screens/barcode_settings_screen/ui/barcode_settings_screen.dart';
import 'package:accounting_flutter/views/tools_screens/clear_invoice_screen/ui/clear_invoice_screen.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/ui/administractor_screen.dart';
import 'package:accounting_flutter/views/Store_creation/ui/store_creation.dart';
import 'package:accounting_flutter/views/home_screen/controller/home_screen_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/custom_alertbox.dart';
import 'package:accounting_flutter/widgets/custom_drawer.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/google_drive_backup_service.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/initial_sync_service.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/ui/backup_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../master_screens/item_screen/ui/items_screen.dart';
import 'controller/navigation_controller.dart';

class BottomNavigationScreen extends StatefulWidget {
  const BottomNavigationScreen({super.key});

  @override
  State<BottomNavigationScreen> createState() => _BottomNavigationScreenState();
}

class _BottomNavigationScreenState extends State<BottomNavigationScreen> {
  bool _wasSubMenuActive = false;
  String? _userModuleName;
  static bool _reminderShownThisSession = false;

  @override
  void initState() {
    super.initState();
    _loadUserModule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!OfflineManager.isOffline) {
        context.read<PlanController>().checkSubscription(context: context);
        // Initialize connectivity monitoring and auto-sync for online module
        final connectivityService = context.read<ConnectivityService>();
        connectivityService.init();
        // Cache master data in background for offline fallback
        _cacheMasterDataInBackground();
      }
      if (OfflineManager.isOffline) {
        final backupService = context.read<GoogleDriveBackupService>();
        backupService.checkAndPerformAutoBackup();
        _showBackupReminderIfNeeded(backupService);
      }
    });
  }

  /// Cache master data in background for offline fallback (online module)
  void _cacheMasterDataInBackground() {
    Future(() async {
      try {
        final syncService = InitialSyncService();
        await syncService.syncCategories();
        await syncService.syncItems();
        await syncService.syncUserModules();
      } catch (_) {}
    });
  }

  void _showBackupReminderIfNeeded(GoogleDriveBackupService backupService) {
    if (_reminderShownThisSession) return;
    if (!backupService.shouldShowBackupReminder()) return;
    _reminderShownThisSession = true;

    final lastBackup = backupService.lastManualBackupTime ?? backupService.lastAutoBackupTime;
    final daysAgo = lastBackup != null
        ? DateTime.now().difference(lastBackup).inDays
        : 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.backup, color: Colors.orange),
            SizedBox(width: 8),
            Text('Backup Reminder'),
          ],
        ),
        content: Text(
          lastBackup == null
              ? 'You haven\'t backed up your data yet. Back up now to keep your data safe.'
              : 'Your last backup was $daysAgo days ago. Back up now to keep your data safe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BackupSettingsScreen()),
              );
            },
            child: const Text('Backup Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    if (mounted) {
      setState(() {
        _userModuleName = moduleName;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<NavigationController>();

    // Detect transition from sub-menu back to home and trigger refresh
    final isSubMenuActive = controller.isSubMenuActive();
    if (_wasSubMenuActive && !isSubMenuActive && controller.currentIndex == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _refreshHomeData();
      });
    }
    _wasSubMenuActive = isSubMenuActive;

    return PopScope(
     canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final navProvider =
            Provider.of<NavigationController>(context, listen: false);

        // 1) If drawer is open -> close it
        final scaffoldState = Scaffold.maybeOf(context);
        if (scaffoldState != null && scaffoldState.isDrawerOpen) {
          Navigator.of(context).pop(); // closes drawer
          return;
        }

        // 2) If sub-menu is active -> clear sub-menu and return to main tabs
        if (navProvider.isSubMenuActive()) {
          navProvider.clearSubMenu(); // you implement this method
          return;
        }

        // 3) If not on Home tab -> go to Home tab
        if (navProvider.currentIndex != 0) {
          navProvider.updateIndex(0);
          // If you need: resetPageState(selectedIndex: 0);
          return;
        }

        // 4) If already on Home tab -> show exit dialog
        final shouldExit = await _handleExitDialog(context);
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        drawer: CustomDrawerMenu(
          onSubMenuTap: (mainMenu, subMenu) {
            // Close drawer first
            Navigator.pop(context);

            // Handle sub-menu tap
            controller.handleSelectedSubMenu(
              master: mainMenu,
              subLabel: subMenu,
              context: context,
            );
          },
        ),
        body: IndexedStack(
          index: controller.currentIndex,
          children: [
            // Main screens (bottom nav)
            if (!controller.isSubMenuActive()) ...[
              const HomeScreen(),
              const DayEndReportScreen(),
              const AddScreen(),
              const GeneralSettingsScreen(),
              const PrinterConfigurationScreen(),
            ] else ...[
              // Sub-menu screens (when a sub-menu is selected)
              _buildSubMenuScreen(controller.getScreenRoute()),
              const SizedBox.shrink(),
              const SizedBox.shrink(),
              const SizedBox.shrink(),
              const SizedBox.shrink(),
            ],
          ],
        ),
        bottomNavigationBar: controller.shouldHideBottomNav()
            ? null
            : SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Removed bottom back button when in sub-menu
              // Bottom Navigation Bar
              CustomBottomNavBarWithFAB(
                currentIndex: controller.currentIndex,
                onTabChange: (index) {
                  // Clear sub-menu when switching bottom nav tabs
                  controller.updateIndex(index);
                },
                onFABPressed: () {
                  if (_userModuleName == 'kitchen_order_ticket') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const KotScreen(),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PosSalesScreen(),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refreshHomeData() async {
    if (OfflineManager.isOffline) return;
    final branchController = context.read<BranchController>();
    final homeController = context.read<HomeScreenController>();

    // Re-fetch branches (branch names, invoice prefix, etc.)
    await branchController.getBranches(context: context);

    // Re-fetch daily summary for the selected branch
    if (homeController.selectedBranchId != null) {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      homeController.fetchDailySummary(
        context: context,
        branchId: homeController.selectedBranchId!,
        date: today,
      );
    }

    // Re-fetch store completion
    homeController.fetchStoreCompletion(context: context);

    // Re-fetch permissions
    context.read<ItemsController>().fetchAllPermissions(
      context: context,
      showLoader: false,
    );
  }

  Widget _buildSubMenuScreen(String screenRoute) {
    switch (screenRoute) {
      // Masters screens
      case "masters_items":
        return ItemsScreen();
      case "masters_customers":
        return const CustomerScreen();
      case "masters_vendors":
        return const VenderScreen();
      case "masters_ledger":
        return const LedgerScreen();
      case "masters_salesman":
        return const SalesmanScreens();
      case "masters_category":
        return const CategoryScreen();
      case "masters_manufacture":
        return const ManufacturerScreen();
      case "masters_tables":
        return const TableScreen();
      case "masters_bulk_price_updater":
        return const KotBulkPriceUpdaterScreen();
      case "masters_area":
        return const AreaScreen();
      case "masters_stock_transfer":
        return const StockTransferScreen();
      case "masters_price_updater":
        return const RetailPriceUpdaterScreen();
      case "masters_offline_price_updater":
        return const OfflinePriceUpdaterScreen();

      // Purchase screens
      case "purchase_entry":
        return const PurchaseEntryScreen();
      case "purchase_return":
        return const PurchaseReturnScreen();
      case "purchase_order":
        return const PurchaseOrderScreen();

      // Sales screens
      case "sales_pos":
        return const PosSalesScreen();
      case "sales_local":
        return const LocalSalesScreen();
      case "sales_rental":
        return const RentalSalesScreen();
      case "sales_rental_history":
        return const RentalHistoryScreen();
      case "sales_rental_return":
        return const RentalReturnScreen();
      case "sales_return":
        return const PosSalesReturnScreen();
      case "sales_quotation":
        return const QuatationScreen();

      // Inventory screens
      case "inventory_delivery":
        return const DeliveryNoteScreen();
      case "inventory_receipt":
        return const ReceiptNoteScreen();
      case "inventory_opening_stock":
        return const OpeningStockScreen();
      case "inventory_adjustment":
        return const StockAdjustmentScreen();
      case "inventory_offline_adjustment":
        return const OfflineStockAdjustmentScreen();
      case "inventory_adjustment_history":
        return const StockAdjustmentHistoryScreen();
      case "inventory_stock_transfer":
        return const StockTransferScreen();
      case "inventory_serial_tracking":
        return const SerialTrackingScreen();
      case "inventory_price_list":
        return const PriceListScreen();

      // Accounts screens
      case "accounts_payment":
        return const PaymentVoucherScreen();
      case "accounts_receipt":
        return const ReceiptVoucherScreen();
      case "accounts_voucher_history":
        return const VoucherHistoryScreen();

      // Reports screens
      case "reports_sales":
        return const SalesReportScreen();
      case "reports_purchase":
        return const PurchaseReportScreen();
      case "reports_stock":
        return const StockReportScreen();
      case "reports_analysis":
        return const AnalysisReportScreen();
      case "reports_counter":
        return const CustomerOutstandingReportScreen();
      case "reports_tax":
        return const TaxReportScreen();
      case "reports_accounts":
        return const AccountsReportScreen();
      case "reports_day_end":
        return const DayEndReportScreen();

      // Users screens
      case "users_administrator":
        return const UsersScreen();
      case "users_manager":
        return const UsersManagerScreen();
      case "users_staff":
        return const UsersStaffScreen();

      // Tools screens
      case "tools_price_updater":
        return const BulkPriceUpdaterScreen();
      case "tools_company_settings":
        return const CompanySettingScreen();
      case "tools_master_settings":
        return const MasterSettingsScreen();
      case "tools_bill_settings":
        return const BillSettingsScreen();
      case "tools_device_settings":
        return const DeviceSettingsScreen();
      case "tools_default_settings":
        return const DefaultSettingsScreen();
      case "tools_receipt_templates":
        return const ReceiptTemplateSelectionScreen();
      case "tools_printer_settings":
        return const PrinterConfigurationScreen();
      case "tools_general_settings":
        return const GeneralSettingsScreen();
      case "tools_online_store_settings":
        return const OnlineStoreSettingsScreen();
      case "tools_online_catalog":
        return const OnlineCatalogScreen();
      case "tools_admin_online_orders":
        return const AdminOnlineOrdersScreen();
      case "tools_barcode_settings":
        return const BarcodeSettingsScreen();
      case "tools_clear_invoice":
        return const ClearInvoiceScreen();

      default:
        return const Scaffold(body: Center(child: Text('Screen not found')));
    }
  }

  Future<bool> _handleExitDialog(BuildContext context) async {
    final bool? exit = await showDialog<bool>(
      context: context,
      builder: (context) {
        return DialogBox(
          image: AppAssets.warning,
          title: 'Exit App',
          message: "Are you sure you want to exit the app?",
          leftButtonName: "Cancel",
          rightButtonName: "Exit",
          onApply: () {
            Navigator.of(context).pop(true);
          },
          onCancel: () {
            Navigator.of(context).pop(false);
          },
        );
      },
    );

    if (exit == true) {
      SystemNavigator.pop();
      return true;
    }
    return false;
  }
}

// Main Screens
class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Receipt')));
}

class AddScreen extends StatelessWidget {
  const AddScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Add - FAB Screen')));
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Profile')));
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('More')));
}





// Users Screens

class UsersManagerScreen extends StatelessWidget {
  const UsersManagerScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Users - Manager')));
}

class UsersStaffScreen extends StatelessWidget {
  const UsersStaffScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Users - Staff')));
}
