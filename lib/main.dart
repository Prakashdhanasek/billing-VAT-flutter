import 'dart:developer';

import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/accounts_screens/payment_voucher_screen/controller/payment_voucher_controller.dart';
import 'package:accounting_flutter/views/accounts_screens/receipt_voucher_screen/controller/receipt_voucher_controller.dart';
import 'package:accounting_flutter/views/accounts_screens/voucher_history_screen/controller/voucher_history_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_history_screen/controller/stock_adjustment_history_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_history_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_return_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/splash_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/home_screen_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/held_cart_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/personal_details_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/plan_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/referral_and_earn_controller.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/controller/branch_table_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/delivery_note_screen/controller/delivery_note_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/opening_stock_screen/controller/opening_stock_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/controller/receipt_note_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_screen/controller/stock_adjustment_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_screen/controller/offline_stock_adjustment_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/serial_tracking_screen/controller/serial_tracking_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/price_list_screen/controller/price_list_controller.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/views/master_screens/customers_screen/controller/customer_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/add_item_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/ledger_screen/controller/ledger_controller.dart';
import 'package:accounting_flutter/views/master_screens/salesman_screen/controller/salesman_controller.dart';
import 'package:accounting_flutter/views/master_screens/area_screen/controller/area_controller.dart';
import 'package:accounting_flutter/views/master_screens/stock_transfer_screen/controller/stock_transfer_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/controller/purchase_entry_controller.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/controller/purchase_return_controller.dart';
import 'package:accounting_flutter/views/reports_screens/analysis_report_screen/controller/analysis_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/day_end_report_screen/controller/day_end_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/purchase_report_screen/controller/purchase_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/stock_report_screen/controller/stock_report_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/add_pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/add_local_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/local_sales_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/local_sales_screen/controller/local_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/add_rental_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_sales_invoice_controller.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/controller/rental_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/quatation_screen/controller/quatation_controller.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/controller/sales_return_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/kot_screens/kot_bulk_price_updater/controller/kot_bulk_price_updater_controller.dart';
import 'package:accounting_flutter/views/tools_screens/bulk_price_updater_screen/controller/bulk_price_updater_controller.dart';
import 'package:accounting_flutter/views/master_screens/price_updater_screen/controller/retail_price_updater_controller.dart';
import 'package:accounting_flutter/views/master_screens/price_updater_screen/controller/offline_price_updater_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/controller/master_settings_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/invoice_controller.dart';
import 'package:accounting_flutter/views/home_screen/controller/edit_invoice_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/BranchPaymentSettings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/views/tools_screens/payment_service_screen/controller/payment_services_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_store_settings_controller.dart';
import 'package:accounting_flutter/services/order_hub_service.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/admin_online_orders_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_catalog_controller.dart';
import 'package:accounting_flutter/views/tools_screens/barcode_settings_screen/controller/barcode_settings_controller.dart';
import 'package:accounting_flutter/views/module_screen/controller/module_controller.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/add_user_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/permission_controller.dart';
import 'package:accounting_flutter/views/reports_screens/customer_outstanding_report_screen/controller/customer_outstanding_controller.dart';
import 'package:accounting_flutter/views/reports_screens/sales_report_screen/controller/sales_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/tax_report_screen/controller/tax_report_controller.dart';
import 'package:accounting_flutter/views/reports_screens/accounts_report_screen/controller/accounts_report_controller.dart';
import 'package:accounting_flutter/services/google_drive_backup_service.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Default to portrait only; tablets will unlock orientations dynamically in builder
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationController()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
        ChangeNotifierProvider(create: (_) => GoogleDriveBackupService()),
        ChangeNotifierProvider(create: (_) => DeliveryNoteController()),
        ChangeNotifierProvider(create: (_) => ReceiptNoteController()),
        ChangeNotifierProvider(create: (_) => OpeningStockController()),
        ChangeNotifierProvider(create: (_) => StockAdjustmentController()),
        ChangeNotifierProvider(create: (_) => OfflineStockAdjustmentController()),
        ChangeNotifierProvider(create: (_) => SerialTrackingController()),
        ChangeNotifierProvider(create: (_) => PriceListController()),
        ChangeNotifierProvider(create: (_) => BulkPriceUpdaterController()),
        ChangeNotifierProvider(create: (_) => MasterSettingsController()),
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => ItemsController()),
        ChangeNotifierProvider(create: (_) => AddItemController()),
        ChangeNotifierProvider(create: (_) => PurchaseEntryController()),
        ChangeNotifierProvider(create: (_) => CustomerController()),
        ChangeNotifierProvider(create: (_) => VenderController()),
        ChangeNotifierProvider(create: (_) => CategoryController()),
        ChangeNotifierProvider(create: (_) => ManufactureController()),
        ChangeNotifierProvider(create: (_) => LedgerController()),
        ChangeNotifierProvider(create: (_) => SalesReturnController()),
        ChangeNotifierProvider(create: (_) => SalesmanController()),
        ChangeNotifierProvider(create: (_) => AreaController()),
        ChangeNotifierProvider(create: (_) => StockTransferController()),
        ChangeNotifierProvider(create: (_) => QuatationController()),
        ChangeNotifierProvider(create: (_) => PosSaleController()),
        ChangeNotifierProvider(create: (_) => PosInvoiceController()),
        ChangeNotifierProvider(create: (_) => AddPosSaleController()),
        ChangeNotifierProvider(create: (_) => LocalSaleController()),
        ChangeNotifierProvider(create: (_) => LocalSalesInvoiceController()),
        ChangeNotifierProvider(create: (_) => AddLocalSaleController()),
        ChangeNotifierProvider(create: (_) => RentalSaleController()),
        ChangeNotifierProvider(create: (_) => RentalSalesInvoiceController()),
        ChangeNotifierProvider(create: (_) => AddRentalSaleController()),
        ChangeNotifierProvider(create: (_) => PurchaseOrderController()),
        ChangeNotifierProvider(create: (_) => StoreController()),
        ChangeNotifierProvider(create: (_) => ModuleController()),
        ChangeNotifierProvider(create: (_) => BranchController()),
        ChangeNotifierProvider(create: (_) => AddUserController()),
        ChangeNotifierProvider(create: (_) => PermissionController()),
        ChangeNotifierProvider(create: (_) => PurchaseReturnController()),
        ChangeNotifierProvider(create: (_) => CustomerOutstandingController()),
        ChangeNotifierProvider(create: (_) => SalesReportController()),
        ChangeNotifierProvider(create: (_) => PurchaseReportController()),
        ChangeNotifierProvider(create: (_) => TaxReportController()),
        ChangeNotifierProvider(create: (_) => AccountsReportController()),
        ChangeNotifierProvider(create: (_) => StockReportController()),
        ChangeNotifierProvider(create: (_) => AnalysisReportController()),
        ChangeNotifierProvider(create: (_) => DayEndReportController()),
        ChangeNotifierProvider(create: (_) => PaymentVoucherController()),
        ChangeNotifierProvider(create: (_) => ReceiptVoucherController()),
        ChangeNotifierProvider(create: (_) => VoucherHistoryController()),
        ChangeNotifierProvider(create: (_) => StockAdjustmentHistoryController()),
        ChangeNotifierProvider(create: (_) => RentalHistoryController()),
        ChangeNotifierProvider(create: (_) => RentalInvoiceController()),
        ChangeNotifierProvider(create: (_) => RentalReturnController()),
        ChangeNotifierProvider(create: (_) => CompanySettingsController()),
        ChangeNotifierProvider(create: (_) => ReceiptTemplateController()),
        ChangeNotifierProvider(create: (_) => PaymentServicesController()),
        ChangeNotifierProvider(create: (_) => GeneralSettingsController()),
        ChangeNotifierProvider(create: (_) => BranchpaymentsettingsController()),
        ChangeNotifierProvider(create: (_) => InvoiceController()),
        ChangeNotifierProvider(create: (_) => EditInvoiceController()),
        ChangeNotifierProvider(create: (_) => HomeScreenController()),
        ChangeNotifierProvider(create: (_) => HeldCartController()),
        ChangeNotifierProvider(create: (_) => PersonalDetailsController()),
        ChangeNotifierProvider(create: (_) => ReferralAndEarnController()),
        ChangeNotifierProvider(create: (_) => PlanController()),
        ChangeNotifierProvider(create: (_) => KotController()),
        ChangeNotifierProvider(create: (_) => KotBulkPriceUpdaterController()),
        ChangeNotifierProvider(create: (_) => RetailPriceUpdaterController()),
        ChangeNotifierProvider(create: (_) => OfflinePriceUpdaterController()),
        ChangeNotifierProvider(create: (_) => BranchTableController()),
        ChangeNotifierProvider(create: (_) => OnlineStoreSettingsController()),
        ChangeNotifierProvider(create: (_) => OnlineCatalogController()),
        ChangeNotifierProvider(create: (_) => AdminOnlineOrdersController()),
        ChangeNotifierProvider(create: (_) => OrderHubService()),
        ChangeNotifierProvider(create: (_) => BarcodeSettingsController()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Interface 360',
        theme: ThemeData(scaffoldBackgroundColor: Colors.white),
        navigatorKey: ApiProvider.navigatorKey,
        home: const SplashScreen(),
        scaffoldMessengerKey: NotifySnackBar.scaffoldMessengerKey,
        builder: (context, child) {
          // Get screen dimensions
          double height = MediaQuery.of(context).size.height;
          double width = MediaQuery.of(context).size.width;

          // Set orientation based on device type
          final shortestSide = MediaQuery.of(context).size.shortestSide;
          if (shortestSide >= 600) {
            // Tablet: allow both portrait and landscape
            SystemChrome.setPreferredOrientations([
              DeviceOrientation.portraitUp,
              DeviceOrientation.portraitDown,
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);
          } else {
            // Mobile: portrait only
            SystemChrome.setPreferredOrientations([
              DeviceOrientation.portraitUp,
              DeviceOrientation.portraitDown,
            ]);
          }

          // Decide scaling based on small device
          double scale;

          if (height <= 640 && width <= 320) {
            scale = 0.7;
            log("very small phone");
          } else if (height <= 800 && width <= 480) {
            scale = 0.8;
            log("small phone");
          } else if ((height == 1136 && width == 640) ||
              (height == 1334 && width == 750)) {
            scale = 0.95;
            log("iPhone SE / iPhone 6/7/8");
          } else if ((height == 1792 && width == 828) ||
              (height == 2436 && width == 1125)) {
            scale = 1.0;
            log("iPhone XR / iPhone X / XS / 11 Pro");
          } else if ((height == 2532 && width == 1170) ||
              (height == 2778 && width == 1284) ||
              (height == 2796 && width == 1290)) {
            scale = 1.1;
            log("iPhone 12/13/14 Pro Max");
          } else if (height <= 1280 && width <= 720) {
            scale = 0.9;
            log("normal phone");
          } else if (height <= 1920 && width <= 1080) {
            scale = 1.0;
            log("large phone (phablet)");
          } else if (height <= 2048 && width <= 1536) {
            scale = 1.2;
            log("small tablet");
          } else if (height <= 2560 && width <= 2048) {
            scale = 1.5;
            log("large tablet");
          } else if (height <= 2960 && width <= 1440) {
            scale = 1.3;
            log("high-res large phone");
          } else if (height <= 2200 && width <= 1080) {
            scale = 1.1;
            log("foldable phone");
          } else if (height > 2560 || width > 1600) {
            scale = 1.6;
            log("ultra-large device");
          } else {
            scale = 1.0;
            log("default device scale");
          }

          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          );
        },
      ),
    );
  }
}
