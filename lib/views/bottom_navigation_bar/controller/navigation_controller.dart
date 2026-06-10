import 'dart:developer';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class NavigationController extends ChangeNotifier {
  int currentIndex = 0;
  String? selectedMainMenu;
  String? selectedSubMenu;
  String? currentScreenRoute;

  // Navigation history stack to track sub-menu pages
  final List<Map<String, String?>> _navigationStack = [];

  void resetData() {
    currentIndex = 0;
    selectedMainMenu = null;
    selectedSubMenu = null;
    currentScreenRoute = null;
    _navigationStack.clear();
    notifyListeners();
  }

  void updateIndex(int index) {
    currentIndex = index;
    // Clear sub-menu when switching bottom nav
    selectedMainMenu = null;
    selectedSubMenu = null;
    currentScreenRoute = null;
    _navigationStack.clear();
    notifyListeners();
  }

  void handleSelectedSubMenu({
    required String master,
    required String subLabel,
    required BuildContext context,
  }) {
    try {
      selectedMainMenu = master;
      selectedSubMenu = subLabel;
      currentIndex = 0; // Ensure index is 0 to show sub-menu screen in IndexedStack

      switch (master) {
        case "Masters":
          _handleMastersNavigation(subLabel, context);
          break;
        case "Purchase":
          _handlePurchaseNavigation(subLabel);
          break;
        case "Sales":
          _handleSalesNavigation(subLabel);
          break;
        case "Rental":
          _handleSalesNavigation(subLabel);
          break;
        case "Inventory":
          _handleInventoryNavigation(subLabel);
          break;
        case "Utilities":
          _handleUtilitiesNavigation(subLabel);
          break;
        case "Accounts":
          _handleAccountsNavigation(subLabel);
          break;
        case "Reports":
          _handleReportsNavigation(subLabel);
          break;
        case "Users":
          _handleUsersNavigation(subLabel);
          break;
        case "Tools":
          _handleToolsNavigation(subLabel);
          break;
        default:
          log("Unknown master: $master");
      }
      notifyListeners();
    } catch (e) {
      log("Error in handleSelectedSubMenu: $e");
    }
  }

  void _handleMastersNavigation(String subLabel, BuildContext context) {
    switch (subLabel) {
      case "Items":
        currentScreenRoute = "masters_items";
        // Navigator.push(context, MaterialPageRoute(builder: (context) =>
        //   ItemsScreen(),));
        break;
      case "Customers":
        currentScreenRoute = "masters_customers";
        log("Navigate to Masters - Customers");
        break;
      case "Vendors":
        currentScreenRoute = "masters_vendors";
        log("Navigate to Masters - Vendors");
        break;
      case "Ledger":
        currentScreenRoute = "masters_ledger";
        log("Navigate to Masters - Ledger");
        break;
      case "Salesman":
        currentScreenRoute = "masters_salesman";
        log("Navigate to Masters - Salesman");
        break;
      case "Category":
        currentScreenRoute = "masters_category";
        log("Navigate to Masters - Category");
        break;
      case "Manufacture":
        currentScreenRoute = "masters_manufacture";
        log("Navigate to Masters - Manufacture");
        break;
      case "Tables":
        currentScreenRoute = "masters_tables";
        log("Navigate to Masters - Tables");
        break;
      case "Bulk Price Updater":
        currentScreenRoute = "masters_bulk_price_updater";
        log("Navigate to Masters - Bulk Price Updater");
        break;
      case "Area":
        currentScreenRoute = "masters_area";
        log("Navigate to Masters - Area");
        break;
      case "Stock Transfer":
        currentScreenRoute = "masters_stock_transfer";
        log("Navigate to Masters - Stock Transfer");
        break;
      case "Price Updater":
        currentScreenRoute = "masters_price_updater";
        log("Navigate to Masters - Price Updater");
        break;
      case "Offline Price Updater":
        currentScreenRoute = "masters_offline_price_updater";
        log("Navigate to Masters - Offline Price Updater");
        break;
      case "Price List":
        currentScreenRoute = "inventory_price_list";
        log("Navigate to Masters - Price List");
        break;
      default:
        log("Unknown Masters sub-label: $subLabel");
    }
  }

  void _handlePurchaseNavigation(String subLabel) {
    switch (subLabel) {
      case "Purchase Entry":
        currentScreenRoute = "purchase_entry";
        log("Navigate to Purchase - Entry");
        break;
      case "Purchase Return":
        currentScreenRoute = "purchase_return";
        log("Navigate to Purchase - Return");
        break;
      case "Purchase Order":
        currentScreenRoute = "purchase_order";
        log("Navigate to Purchase - Order");
        break;
      default:
        log("Unknown Purchase sub-label: $subLabel");
    }
  }

  void _handleSalesNavigation(String subLabel) {
    switch (subLabel) {
      case "POS Sales":
        currentScreenRoute = "sales_pos";
        log("Navigate to Sales - POS");
        break;
      case "Local Sales":
        currentScreenRoute = "sales_local";
        log("Navigate to Sales - Local");
        break;
      case "Rental Sales":
        currentScreenRoute = "sales_rental";
        log("Navigate to Sales - Rental");
        break;
      case "Rental History":
        currentScreenRoute = "sales_rental_history";
        log("Navigate to Sales - Rental History");
        break;
      case "Rental Return":
        currentScreenRoute = "sales_rental_return";
        log("Navigate to Sales - Rental Return");
        break;
      case "Sales Return":
        currentScreenRoute = "sales_return";
        log("Navigate to Sales - Return");
        break;
      case "Quotation":
        currentScreenRoute = "sales_quotation";
        log("Navigate to Sales - Quotation");
        break;
      default:
        log("Unknown Sales sub-label: $subLabel");
    }
  }

  void _handleInventoryNavigation(String subLabel) {
    switch (subLabel) {
      case "Delivery Note":
        currentScreenRoute = "inventory_delivery";
        log("Navigate to Inventory - Delivery Note");
        break;
      case "Receipt Note":
        currentScreenRoute = "inventory_receipt";
        log("Navigate to Inventory - Receipt Note");
        break;
      case "Opening Stock":
        currentScreenRoute = "inventory_opening_stock";
        log("Navigate to Inventory - Opening Stock");
        break;
      case "Stock Adjustment":
        final isOfflineAdj = OfflineManager.isOffline;
        currentScreenRoute = isOfflineAdj
            ? "inventory_offline_adjustment"
            : "inventory_adjustment";
        log("Navigate to Inventory - Stock Adjustment (${isOfflineAdj ? 'offline' : 'online'})");
        break;
      case "Stock Adjustment History":
        currentScreenRoute = "inventory_adjustment_history";
        log("Navigate to Inventory - Stock Adjustment History");
        break;
      case "Stock Transfer":
        currentScreenRoute = "inventory_stock_transfer";
        log("Navigate to Inventory - Stock Transfer");
        break;
      default:
        log("Unknown Inventory sub-label: $subLabel");
    }
  }

  void _handleUtilitiesNavigation(String subLabel) {
    switch (subLabel) {
      case "Serial No Tracking":
        currentScreenRoute = "inventory_serial_tracking";
        log("Navigate to Utilities - Serial No Tracking");
        break;
      case "Price Updater":
        currentScreenRoute = "masters_price_updater";
        log("Navigate to Utilities - Price Updater");
        break;
      case "Offline Price Updater":
        currentScreenRoute = "masters_offline_price_updater";
        log("Navigate to Utilities - Offline Price Updater");
        break;
      default:
        log("Unknown Utilities sub-label: $subLabel");
    }
  }

  void _handleAccountsNavigation(String subLabel) {
    switch (subLabel) {
      case "Payment Voucher":
        currentScreenRoute = "accounts_payment";
        log("Navigate to Accounts - Payment Voucher");
        break;
      case "Receipt Voucher":
        currentScreenRoute = "accounts_receipt";
        log("Navigate to Accounts - Receipt Voucher");
        break;
      case "Voucher History":
        currentScreenRoute = "accounts_voucher_history";
        log("Navigate to Accounts - Voucher History");
        break;
      default:
        log("Unknown Accounts sub-label: $subLabel");
    }
  }

  void _handleReportsNavigation(String subLabel) {
    switch (subLabel) {
      case "Sales Reports":
        currentScreenRoute = "reports_sales";
        log("Navigate to Reports - Sales");
        break;
      case "Purchase Reports":
        currentScreenRoute = "reports_purchase";
        log("Navigate to Reports - Purchase");
        break;
      case "Stock Reports":
        currentScreenRoute = "reports_stock";
        log("Navigate to Reports - Stock");
        break;
      case "Analysis Reports":
        currentScreenRoute = "reports_analysis";
        log("Navigate to Reports - Analysis");
        break;
      case "Customer Outstanding Report":
        currentScreenRoute = "reports_counter";
        log("Navigate to Reports - Customer Outstanding");
        break;
      case "Tax Reports":
        currentScreenRoute = "reports_tax";
        log("Navigate to Reports - Tax");
        break;
      case "Accounts Report":
        currentScreenRoute = "reports_accounts";
        log("Navigate to Reports - Accounts");
        break;
      case "Day End Report":
        currentScreenRoute = "reports_day_end";
        log("Navigate to Reports - Day End");
        break;
      default:
        log("Unknown Reports sub-label: $subLabel");
    }
  }

  void _handleUsersNavigation(String subLabel) {
    switch (subLabel) {
      case "Users":
        currentScreenRoute = "users_administrator";
        log("Navigate to Users Screen");
        break;
      default:
        log("Unknown Users sub-label: $subLabel");
    }
  }

  void _handleToolsNavigation(String subLabel) {
    switch (subLabel) {
      case "Bulk Price Updater":
        currentScreenRoute = "tools_price_updater";
        log("Navigate to Tools - Bulk Price Updater");
        break;
      case "Company Settings":
        currentScreenRoute = "tools_company_settings";
        log("Navigate to Tools - Company Settings");
        break;
      case "Master Settings":
      case "Import Data":
        currentScreenRoute = "tools_master_settings";
        log("Navigate to Tools - Import Data");
        break;
      case "Payment Services":
        currentScreenRoute = "tools_bill_settings";
        log("Navigate to Tools - Payment Services");
        break;
      case "Device Settings":
        currentScreenRoute = "tools_device_settings";
        log("Navigate to Tools - Device Settings");
        break;
      case "Default Settings":
        currentScreenRoute = "tools_default_settings";
        log("Navigate to Tools - Default Settings");
        break;
      case "Receipt Templates":
        currentScreenRoute = "tools_receipt_templates";
        log("Navigate to Tools - Receipt Templates");
        break;
      case "Printer Settings":
        currentScreenRoute = "tools_printer_settings";
        log("Navigate to Tools - Printer Settings");
        break;
       case "General Settings":
        currentScreenRoute = "tools_general_settings";
        log("Navigate to Tools - General Settings");
        break;
      case "Online Store":
        currentScreenRoute = "tools_online_store_settings";
        log("Navigate to Tools - Online Store Settings");
        break;
      case "Online Catalog":
        currentScreenRoute = "tools_online_catalog";
        log("Navigate to Tools - Online Catalog");
        break;
      case "Online Orders":
        currentScreenRoute = "tools_admin_online_orders";
        log("Navigate to Tools - Admin Online Orders");
        break;
      case "Barcode Settings":
        currentScreenRoute = "tools_barcode_settings";
        log("Navigate to Tools - Barcode Settings");
        break;
      case "Clear Invoice":
        currentScreenRoute = "tools_clear_invoice";
        log("Navigate to Tools - Clear Invoice");
        break;
      default:
        log("Unknown Tools sub-label: $subLabel");
    }
  }

  void clearSubMenu() {
    selectedMainMenu = null;
    selectedSubMenu = null;
    currentScreenRoute = null;
    notifyListeners();
  }

  // Save current sub-menu state before navigating away
  void saveSubMenuState() {
    if (selectedMainMenu != null && selectedSubMenu != null) {
      _navigationStack.add({
        'mainMenu': selectedMainMenu,
        'subMenu': selectedSubMenu,
        'route': currentScreenRoute,
      });
      log("Saved state: $selectedMainMenu - $selectedSubMenu");
    }
  }

  // Restore previous sub-menu state
  bool restorePreviousSubMenuState() {
    if (_navigationStack.isNotEmpty) {
      final previousState = _navigationStack.removeLast();
      selectedMainMenu = previousState['mainMenu'];
      selectedSubMenu = previousState['subMenu'];
      currentScreenRoute = previousState['route'];
      log("Restored state: $selectedMainMenu - $selectedSubMenu");
      notifyListeners();
      return true;
    }
    return false;
  }

  bool isSubMenuActive() {
    return selectedSubMenu != null;
  }

  bool hasNavigationHistory() {
    return _navigationStack.isNotEmpty;
  }

  String getScreenRoute() {
    return currentScreenRoute ?? "";
  }

  /// List of screen routes that should hide the bottom navigation bar
  /// These screens need more space (like POS Sales with side panel)
  static const List<String> _fullScreenRoutes = [
    'sales_pos',
    'sales_local',
    'sales_rental',
  ];

  /// Check if the current screen should hide the bottom navigation bar
  bool shouldHideBottomNav() {
    return _fullScreenRoutes.contains(currentScreenRoute);
  }
}
