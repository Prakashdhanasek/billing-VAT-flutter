class ApiEndpoint {
  //prodution 
  //static const String baseUrl = "https://api.interface360.in";
  //UAT
  //static const String baseUrl = "https://api-uat.interface360.in";
  //development
  static const String baseUrl = "https://billingapi.cydeztechnologies.com";
  static const String signUp = "/api/Account/create-admin-manager";
  static const String signIn = "/api/Account/login";
  static const String forgotPassword = "/api/Account/forgot-password";
  static const String buyerRegister = "/api/Buyer/register";
  static const String buyerSendOtp = "/api/Buyer/send-otp";
  static const String iosLoginCheck = "/api/Account/iosLoginCheck";
  static const String iosLoginOtpVerify = "/api/Account/iosLoginOtpVerify";
  static const String refreshToken = "/api/Account/refresh-token";
  static const String getItems = "/api/Items";
  static const String getCategories = "/api/Category";
  static const String addItem = "/api/Items";
  static const String updateItem = "/api/Items/";
  static const String deleteItem = "/api/Items/";
  static const String getCustomers = "/api/Customer";
  static const String addCustomer = "/api/Customer/";
  static const String updateCustomer = "/api/Customer/";
  static const String deleteCustomer = "/api/Customer/";
  static const String getVendors = "/api/Vendor";
  static const String addVendor = "/api/Vendor/";
  static const String updateVendor = "/api/Vendor/";
  static const String deleteVendor = "/api/Vendor/";
  static const String getLedger = "/api/Ledger";
  static const String getLedgerDetail = "/api/Ledger/"; // Append ledgerId/transactions
  static const String addLedger = "/api/Ledger";
  static const String updateLedger = "/api/Ledger/";
  static const String deleteLedger = "/api/Ledger/";
  static const String getSalesmen = "/api/Salesman";
  static const String addSalesman = "/api/Salesman";
  static const String updateSalesman = "/api/Salesman/";
  static const String deleteSalesman = "/api/Salesman/";
  static const String receptNote = "/api/ReceiptNote";
  static const String getCategoriesWithItems = "/api/Pos/ItemsWithCategory";
  static const String posCategories = "/api/Pos/categories";
  static const String posCategoryItems = "/api/Pos/categories"; // Append /{categoryId}/items?page=&pageSize=
  static const String posItemsSearch = "/api/Pos/items/search"; // ?search=&page=&pageSize=
  static const String updateItemSaleRate = "/api/Pos/items/update-sale-rate";
  static const String createPosSale = "/api/Pos/sale";
  static const String getPosSalesByInvoice = "/api/Pos/sale/";
  static const String getPosSaleById = "/api/Pos/sale/"; // Append {id}
  static const String deletePosSale = "/api/Pos/sale/"; // Append {id}
  static const String holdPosSale = "/api/Pos/hold";
  static const String getHeldCarts = "/api/Pos/held"; // GET - fetch held carts
  static const String getHeldCartById = "/api/Pos/held/"; // GET - Append {id}
  static const String updateHeldCart = "/api/Pos/held/"; // PUT - Append {id}
  static const String deleteHeldCart = "/api/Pos/held/"; // DELETE - Append {id}
  static const String getBranch = "/api/Branch";
  static const String createStaffOrManager = "/api/Account/register";
  static const String createWaiter = "/api/Waiter";
  static const String getAllUsers = "/api/Account/users";
  static const String deleteUser = "/api/Account/users/"; // Append {userId}
  static const String createAdmin = "/api/Account/create-admin-manager";
  static const String getUserPermissionById = "/api/Permission/user/";
  static const String updateUserPermission = "/api/Permission/bulk-update/";
  static const String paymentServices = "/api/Permission/payment-services";
  static const String paymentServicesAllBranches = "/api/Permission/payment-services/all-branches";
  static const String createSalesReturn = "/api/SalesReturn";
  static const String createQuatation = "/api/Quotation/add";
  static const String updateQuatation = "/api/Quotation/update";
  static const String getQuatation = "/api/Quotation";
  static const String customerOutstatngList = "/api/Reports/OutstandingCustomersList";
  static const String customerOutstandingById = "/api/Reports/OutstandingCustomers";
  static const String getDayBook = "/api/Reports/DayBook";
  static const String getSalesByItem = "/api/Reports/SalesByItems";
  static const String categorySalesReport = "/api/Reports/SalesCategoryWiseProfit";
  static const String InvoiceWiseProfit = "/api/Reports/InvoiceWiseProfit";
  static const String SalesProfitAnalysisReport = "/api/Reports/SalesProfitAnalysisDetail";
  static const String areaWiseSalesReport = "/api/Reports/AreaWise";
  static const String areaWiseSummaryReport = "/api/Reports/AreaWiseSummary";
static const String salesRegister = "/api/Reports/SalesRegister";
static const String salesItemSummary = "/api/Reports/SalesItemSummary";
static const String salesReturnDetail = "/api/Reports/SalesReturnDetail";
static const String purchaseReturnDetail = "/api/Reports/PurchaseReturnDetail";
static const String purchaseRegister = "/api/Reports/PurchaseRegister";
static const String purchaseTaxSplitReport = "/api/Reports/PurchaseTaxSplit";
static const String salesTaxSplitReport = "/api/Reports/SalesTaxSplit";
static const String salesTaxSplitSummaryReport = "/api/Reports/SalesTaxSplitSummary";
static const String gstr1Report = "/api/Reports/GSTR1";
static const String closingStockReport = "/api/Reports/ClosingStock";
static const String stockManufaturer = "/api/Reports/StockManufacturer";
static const String stockHistory = "/api/Reports/StockHistory";
static const String stockCategory = "/api/Reports/StockCategory";  static const String negativeStock = "/api/Reports/NegativeStock";static const String dayEndReport = "/api/Reports/DayEndReport";
static const String dayEndClosing = "/api/Reports/DayEndClosing";
static const String billFifoSettlement = "/api/Reports/BillFifoSettlement";
static const String voucherHistory = "/api/Reports/VoucherHistory";
static const String paymentVoucher = "/api/PaymentVoucher";
static const String receiptVoucher = "/api/ReceiptVoucher";

  // Receipt Templates
  static const String receiptTemplates = "/api/receipt-templates";
  static const String receiptSettings = "/api/receipt-settings";

  // Store Setup
  static const String storeSetupWithBranches = "/api/StoreSetup/with-branches";

  // State and District
  static const String getStates = "/api/StateAndDistrict/states";
  static const String getDistrictsByState = "/api/StateAndDistrict/"; // Append stateName

  // Invoice Share
  static const String shareInvoiceWhatsApp = "/api/Invoice/share/"; // Append {billNo}/whatsapp/{phone}

  // Rental Sale
  static const String createRentalSale = "/api/Pos/rentalsale";
  static const String rentalSaleInvoice = "/api/Pos/rentalsaleinvoice";

  // Purchase Order
  static const String purchaseOrder = "/api/PurchaseOrder";

  // Invoice
  static const String invoice = "/api/Invoice";

  // Change Password
  static const String changePassword = "/api/Account/change-password";

  // Account
  static const String deleteAccount = "/api/Account/delete";

  // Update Profile
  static const String updateProfile = "/api/Account/profile";

  // Referral
  static const String storeOwnerInviteCode = "/api/Account/StoreOwner-invite-code";

  // Plan
  static const String plan = "/api/Plan/user-module";
  static const String supportContact = "/api/Plan/support-contact";

  // Subscription
  static const String checkSubscription = "/api/Subscription/check";
  static const String subscriptionStatusByBranch = "/api/Subscription/status/branch/"; // Append {branchId}

  // Razorpay
  static const String createSubscriptionOrder = "/api/Razorpay/create-subscription-order";
  static const String verifySubscriptionPayment = "/api/Razorpay/verify-subscription-payment";

  // Store Completion
  static const String storeCompletion = "/api/StoreSetup/"; // Append {id}/completion

  // Onboarding
  static const String sendOtp = "/api/Onboarding/send-otp";
  static const String createUserAndStore = "/api/Onboarding/create-user-and-store";

  // Stock Adjustment
  static const String stockAdjustmentUpdate = "/api/Items/adjust-stock"; // POST - bulk adjust stock quantities
  static const String stockAdjustmentHistory = "/api/Items/adjust-stock-History"; // GET - ?branchId=&fromDate=&toDate=

  // Stock Transfer
  static const String stockTransferItems = "/api/StockTransfer/items"; // GET - ?branchId=&page=&pageSize=&search=
  static const String stockTransferCreate = "/api/StockTransfer"; // POST - create stock transfer
  static const String stockTransferHistory = "/api/StockTransfer"; // GET - ?page=&pageSize=&branchId=&fromDate=&toDate=

  // Bulk Import
  static const String bulkImportItems = "/api/Items/bulk-import";

  // Customer Area
  static const String getCustomerArea = "/api/CustomerArea";
  static const String addCustomerArea = "/api/CustomerArea";
  static const String updateCustomerArea = "/api/CustomerArea/"; // Append {id}
  static const String deleteCustomerArea = "/api/CustomerArea/"; // Append {id}
  static const String bulkImportMappedItems = "/api/Items/bulk-import-mapped";
  static const String importHistory = "/api/Items/import-history";

  // Module
  static const String getModules = "/api/Module";
  static const String getUserModules = "/api/UserModule";
  static const String assignUserModule = "/api/UserModule";

  // Order Type
  static const String getOrderTypes = "/api/OrderType";

  // KOT
  static const String kotItemsSearch = "/api/Kot/items/search"; // ?search=&categoryId=&page=&pageSize=&branchId=&orderTypeId=
  static const String kotCategories = "/api/Kot/categories"; // ?branchId=
  static const String kotCategoryItems = "/api/Kot/categories/"; // GET - Append {categoryId}/items?orderTypeId=&page=&pageSize=
  static const String kotBulkUpdatePrices = "/api/Kot/item-prices/bulk-update"; // POST - bulk update item prices by order type
  static const String kotBulkUpdateAllPrices = "/api/Kot/item-prices/bulk-update-all"; // POST - bulk update all item prices by order type with adjustmentPercent
  static const String generateKot = "/api/Kot/generate-kot";
  static const String quickBill = "/api/Kot/quick-bill";
  static const String getKotByKotNo = "/api/Kot/"; // GET - Append {kotNo} - fetch KOT details
  static const String addItemsToKot = "/api/Kot/"; // POST - Append {kotId}/add-items - add items to existing KOT
  static const String addKotItem = "/api/Kot/items"; // POST - add item for KOT module
  static const String updateKotItem = "/api/Kot/items/"; // PUT - Append {id} - update item for KOT module
  static const String saveKotPrinter = "/api/kot/printer/save"; // POST - save KOT printer with category assignments
  static const String listKotPrinters = "/api/kot/printer/list"; // GET - ?branchId= - list KOT printers for a branch
  static const String updateKotPrinter = "/api/kot/printer/"; // PUT - Append {id} - update KOT printer
  static const String deleteKotPrinter = "/api/kot/printer/"; // DELETE - Append {id} - delete KOT printer
  static const String kotTableStatuses = "/api/Kot/table-statuses"; // GET - table statuses
  static const String kotTableKots = "/api/Kot/table-kots"; // GET - ?tableNo=&branchId= - all KOTs for a table
  static const String kotItemStatus = "/api/Kot/items/"; // PATCH - Append {kotItemId}/status - update item status
  static const String cancelKotItem = "/api/Kot/items/"; // PATCH - Append {kotItemId}/cancel - cancel KOT item
  static const String updateKotStatus = "/api/Kot/"; // PATCH - Append {kotId}/status - update KOT status
  static const String changeKotTable = "/api/Kot/"; // PATCH - Append {kotId}/change-table - change KOT table
  static const String generatedBills = "/api/Kot/generated-bills"; // GET - ?branchId= - generated bills for a branch
  static const String generateBillFromKot = "/api/Kot/generate-bill"; // POST - generate bill from existing KOT
  static const String generateBill = "/api/Kot/generate-bill"; // POST - generate bill for a KOT
  static const String settleBill = "/api/Kot/settle-bill"; // POST - settle bill for KOTs
  static const String deleteKot = "/api/Kot/"; // DELETE - Append {kotId} - delete a KOT
  static const String unbilledKots = "/api/Kot/unbilled/"; // GET - Append {branchId} - unbilled KOTs for all tables
  static const String mergeKots = "/api/Kot/merge-kots"; // POST - merge multiple KOTs
  static const String quickBillsTakeaway = "/api/Kot/quick-bills-takeaway"; // GET - ?branchId= - takeaway orders for a branch
  static const String getTakeawayOrderById = "/api/Kot/quick-bills-takeaway/"; // GET - Append {id} - single takeaway order
  static const String updateTakeawayStatus = "/api/Kot/"; // PATCH - Append {kotId}/takeaway-status - update takeaway status
  static const String quickBillsDelivery = "/api/Kot/quick-bills-delivery"; // GET - ?branchId= - delivery orders for a branch
  static const String quickBillDelivery = "/api/Kot/quick-bill-delivery"; // POST - create delivery quick bill
  static const String getDeliveryOrderById = "/api/Kot/quick-bills-delivery/"; // GET - Append {id} - single delivery order
  static const String updateDeliveryStatus = "/api/Kot/"; // PATCH - Append {kotId}/delivery-status - update delivery status

  // Waiter Toggle
  static const String toggleWaiter = "/api/Waiter/"; // PUT - Append {userId}/toggle

  // Branch Tables
  static const String getBranchTables = "/api/BranchTable/"; // GET - Append {branchId}
  static const String updateBranchTable = "/api/BranchTable/"; // PATCH - Append {id}

  // App Version
  static const String checkAppVersion = "/api/AppVersion/check"; // GET - returns { minVersion, latestVersion, forceUpdate }

  // Admin Online Orders
  static const String adminOnlineOrders = "/api/AdminOnlineOrders"; // GET - list all online orders
  // GET /{id} - order detail, PUT /{id}/status - update order status

  // Online Store
  static const String onlineStoreSettings = "/api/OnlineStore/settings/"; // GET/PUT - Append {branchId}
  static const String onlineStoreBanner = "/api/OnlineStore/settings/"; // POST - Append {branchId}/banner
  static const String onlineStoreDeliveryAreas = "/api/OnlineStore/delivery-areas/"; // GET - Append {branchId}
  static const String onlineStoreDeliveryAreasMap = "/api/OnlineStore/delivery-areas-map/"; // GET - Append {branchId}

  // Online Catalog
  static const String onlineCatalog = "/api/OnlineCatalog/"; // GET - Append {branchId}
  static const String onlineCatalogItem = "/api/OnlineCatalog/item/"; // PUT - Append {id}
  static const String onlineCatalogHighlights = "/api/OnlineCatalog/item/"; // PUT - Append {id}/highlights
  static const String onlineCatalogImages = "/api/OnlineCatalog/item/"; // POST - Append {catalogItemId}/images
  static const String onlineCatalogDeleteImage = "/api/OnlineCatalog/images/"; // DELETE - Append {imageId}
  static const String onlineCatalogVariants = "/api/OnlineCatalog/item/"; // PUT - Append {id}/variants

  // Branch Barcode Setting
  static const String branchBarcodeSetting = "/api/BranchBarcodeSetting/"; // GET/PUT - Append {branchId}

  // Price List
  static const String priceList = "/api/PriceList"; // POST - create price list
  static const String priceListNames = "/api/PriceList/names"; // GET - ?branchId=

  static const String deletePriceList = "/api/PriceList/"; // DELETE - Append {id}

  // Invoice Bulk Delete
  static const String bulkDeleteInvoice = "/api/Invoice/bulk-delete"; // POST - bulk delete invoices
}
