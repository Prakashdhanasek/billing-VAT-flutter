import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/services/order_hub_service.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/controller/payment_voucher_controller.dart';
import 'package:accounting_flutter/views/accounts_screens/receipt_voucher_screen/controller/receipt_voucher_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/home_screen_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/held_cart_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/invoice_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/edit_invoice_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/personal_details_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/referral_and_earn_controller.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/add_item_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/controller/salesman_controller.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/controller/purchase_return_controller.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/controller/analysis_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/controller/customer_outstanding_controller.dart';
import 'package:accounting_flutter/views/reports_screens/day_end_report_screen/controller/day_end_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/controller/purchase_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/sales_report_screen/controller/sales_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/controller/stock_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/tax_report_screen/controller/tax_report_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/local_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/BranchPaymentSettings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/add_user_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/permission_controller.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Centralized logout helper to clear ALL tenant-specific data from every
/// Provider controller, preventing stale data when switching accounts.
class LogoutHelper {
  static Future<void> resetAllControllers(BuildContext context) async {
    // Capture offline state BEFORE clearing tokens (deleteAllTokens removes planTypeKey).
    final bool wasOffline = OfflineManager.isOffline;

    // Clear all stored tokens first
    await SecureStorage.deleteAllTokens();

    // Clear local database only for online accounts to prevent cross-account conflicts.
    // Offline mode users rely solely on local data – preserve it across logins.
    if (!wasOffline) {
      try {
        await AppDatabase.instance.clearAllData();
      } catch (_) {}
    }

    // Reset connectivity service state
    ConnectivityService().resetState();

    // Reset offline mode state
    OfflineManager.reset();

    if (!context.mounted) return;

    // --- Controllers with existing resetData() ---
    context.read<HomeScreenController>().resetData();
    context.read<BranchController>().resetData();
    context.read<ItemsController>().resetData();
    context.read<CompanySettingsController>().resetData();
    context.read<PlanController>().resetData();

    // --- Master controllers ---
    context.read<CustomerController>().resetData();
    context.read<VenderController>().resetData();
    context.read<CategoryController>().resetData();
    context.read<ManufactureController>().resetData();
    context.read<LedgerController>().resetData();
    context.read<SalesmanController>().resetData();
    context.read<AddItemController>().resetData();

    // --- Sales controllers ---
    context.read<PosSaleController>().resetData();
    context.read<LocalSaleController>().resetData();
    context.read<QuatationController>().resetData();
    context.read<SalesReturnController>().resetData();
    context.read<InvoiceController>().resetData();
    context.read<EditInvoiceController>().resetData();
    context.read<HeldCartController>().resetData();

    // --- Purchase controllers ---
    context.read<PurchaseEntryController>().resetData();
    context.read<PurchaseOrderController>().resetData();
    context.read<PurchaseReturnController>().resetData();

    // --- Report controllers ---
    context.read<SalesReportController>().resetData();
    context.read<PurchaseReportController>().resetData();
    context.read<StockReportController>().resetData();
    context.read<TaxReportController>().resetData();
    context.read<CustomerOutstandingController>().resetData();
    context.read<AnalysisReportController>().resetData();
    context.read<DayEndReportController>().resetData();

    // --- Account controllers ---
    context.read<PaymentVoucherController>().resetData();
    context.read<ReceiptVoucherController>().resetData();

    // --- Tools/Settings controllers ---
    context.read<GeneralSettingsController>().resetData();
    context.read<ReceiptTemplateController>().resetData();
    context.read<PaymentServicesController>().resetData();
    context.read<BranchpaymentsettingsController>().resetData();

    // --- User/Store controllers ---
    context.read<StoreController>().resetData();
    context.read<AddUserController>().resetData();
    context.read<PermissionController>().resetData();
    context.read<PersonalDetailsController>().resetData();
    context.read<ReferralAndEarnController>().resetData();

    // --- Navigation ---
    context.read<NavigationController>().resetData();

    // --- Disconnect order hub ---
    context.read<OrderHubService>().disconnect();
  }
}
