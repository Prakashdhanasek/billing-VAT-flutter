import 'dart:convert';
import 'dart:developer';
import 'package:accounting_flutter/database/app_database.dart' hide ItemVariant, PurchaseItem;
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/purchase_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetAllVendors_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetPurchaseEntryInvoice_model.dart' hide PurchaseItem;
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetPurchaseEntryInvoice_model.dart' as invoiceModel show PurchaseItem;
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/GetPurchaseEntry_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_items_response_model.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllProduct_model.dart';
import 'package:accounting_flutter/widgets/extentions.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

/// Cart item for purchase entry with correct calculation logic
/// Based on AddPurchaseEntryDialog calculations:
/// - Cost = purchaseRate / (1 + tax/100) for inclusive, purchaseRate for exclusive
/// - Gross = Cost × Quantity
/// - Discount Amount = Gross × (discountPercent/100)
/// - Taxable Amount = Gross - Discount Amount
/// - Tax Amount = Taxable Amount × (tax/100)
/// - Total = Taxable Amount + Tax Amount
class PurchaseCartItem {
  final Items item;
  double quantity;
  double discount; // Discount percent (0-100)
  double? customPurchaseRate; // Custom purchase rate override
  double? customSaleRate; // Custom sale rate override
  double? customMrp; // Custom MRP override
  int? variantId; // Variant ID if this is a variant item (for API submission)
  double? multiplier; // Multiplier for qty variants
  String? variantName; // Variant name for display
  List<String>? serialNumbers; // Serial numbers for serialNumberAvailable items

  PurchaseCartItem({
    required this.item,
    this.quantity = 1,
    this.discount = 0.0,
    this.customPurchaseRate,
    this.customSaleRate,
    this.customMrp,
    this.variantId,
    this.multiplier,
    this.variantName,
    this.serialNumbers,
  });

  // Check if product is purchase tax inclusive
  bool get isPurchaseInclusive => item.purchaseInclusive == true;

  // Check if product is sales tax inclusive
  bool get isSalesInclusive => item.salesInclusive == true;

  // Get the purchase rate - for inclusive use gstInPurchaseRate, for exclusive use purchaseRate
  double get purchaseRate {
    if (customPurchaseRate != null) {
      return customPurchaseRate!;
    }
    // For inclusive items: use gstInPurchaseRate (price includes tax)
    // For exclusive items: use purchaseRate (base price, tax added separately)
    if (isPurchaseInclusive) {
      return (item.gstInPurchaseRate ?? item.purchaseRate ?? 0).toDouble();
    }
    return (item.purchaseRate ?? 0).toDouble();
  }

  // Get the sale rate - for inclusive use gstInSalesRate, for exclusive use salesRate
  double get saleRate {
    if (customSaleRate != null) {
      return customSaleRate!;
    }
    // For inclusive items: use gstInSalesRate (price includes tax)
    // For exclusive items: use salesRate (base price, tax added separately)
    if (isSalesInclusive) {
      return (item.gstInSalesRate ?? item.salesRate ?? 0).toDouble();
    }
    return (item.salesRate ?? 0).toDouble();
  }

  // Get MRP
  double get mrp {
    if (customMrp != null) {
      return customMrp!;
    }
    return (item.mrp ?? 0).toDouble();
  }

  // Get tax rate
  double get taxRate => (item.tax ?? 0).toDouble();

  // Calculate Cost (base price before tax for inclusive, same as price for exclusive)
  // Formula from AddPurchaseEntryDialog: Cost = Price / (1 + GST/100) for inclusive
  double get cost {
    if (isPurchaseInclusive && taxRate > 0) {
      return purchaseRate / (1 + taxRate / 100);
    }
    return purchaseRate;
  }

  // Cost Inc = Cost + Tax on Cost (tax inclusive cost per unit)
  double get costInc => cost * (1 + taxRate / 100);

  // Gross Amount = Cost × Quantity
  double get grossAmount => cost * quantity;

  // Discount Amount = Gross × (discountPercent/100)
  double get discountAmount => grossAmount * (discount / 100);

  // Taxable Amount = Gross - Discount Amount
  double get taxableAmount => grossAmount - discountAmount;

  // Tax Amount = Taxable Amount × (tax/100)
  double get taxAmount => taxableAmount * (taxRate / 100);

  // Total = Taxable Amount + Tax Amount
  double get totalPrice => taxableAmount + taxAmount;
}

class PurchaseEntryController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<GetAllPurchaseEntry> _getAllPurchaseEntry = [];
  List<GetAllPurchaseEntry> get getAllPurchaseEntry => _getAllPurchaseEntry;

  // Full unfiltered offline cache (used for local search/filter in offline mode)
  List<GetAllPurchaseEntry> _offlineAllEntries = [];

  // ---------------- PURCHASE LIST PAGINATION ----------------
  int _purchaseListPage = 1;
  int _purchaseListTotalPages = 1;
  int _purchaseListTotalCount = 0;
  bool _purchaseListHasNextPage = false;
  bool _isLoadingPurchaseList = false;
  bool _isSearchingPurchaseList = false;
  String _purchaseSearchQuery = '';

  int get purchaseListPage => _purchaseListPage;
  int get purchaseListTotalPages => _purchaseListTotalPages;
  int get purchaseListTotalCount => _purchaseListTotalCount;
  bool get purchaseListHasNextPage => _purchaseListHasNextPage;
  bool get isLoadingPurchaseList => _isLoadingPurchaseList;
  bool get isSearchingPurchaseList => _isSearchingPurchaseList;
  String get purchaseSearchQuery => _purchaseSearchQuery;

  // ---------------- FILTER STATE ----------------
  int? _filterVendorId;
  int? _filterBranchId;
  String? _invoiceNo;
  DateTime? _invoiceDate;
  bool _isFilterActive = false;

  int? get filterVendorId => _filterVendorId;
  int? get filterBranchId => _filterBranchId;
  String? get invoiceNo => _invoiceNo;
  DateTime? get invoiceDate => _invoiceDate;

  bool get hasActiveFilters => _isFilterActive;

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllPurchaseEntry = [];
    _purchaseListPage = 1;
    _purchaseListTotalPages = 1;
    _purchaseListTotalCount = 0;
    _purchaseListHasNextPage = false;
    _isLoadingPurchaseList = false;
    _isSearchingPurchaseList = false;
    _purchaseSearchQuery = '';
    _filterVendorId = null;
    _filterBranchId = null;
    _invoiceNo = null;
    _invoiceDate = null;
    _isFilterActive = false;
    _getAllVendor = [];
    _getAllProduct = [];
    _lastCreatedPurchaseId = null;
    _getAllProductbyBranch = [];
    _categories = [];
    _cart.clear();
    _showRegionalName = false;
    _getAllPurchaseEntryInvoice = [];
    _posCategories = [];
    _posCategoryItems = [];
    _offlineAllEntries = [];
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
    _selectedCategoryId = 0;
    _isLoadingItems = false;
    _isSearching = false;
    _searchQuery = '';
    notifyListeners();
  }

  /// Apply filters using server-side /api/Purchase/filter API
  Future<void> applyFilters({
    required BuildContext context,
    int? vendorId,
    int? branchId,
    String? invoiceNumber,
    DateTime? invoiceDate,
  }) async {
    if (OfflineManager.isOffline) {
      _filterVendorId = vendorId;
      _filterBranchId = branchId;
      _invoiceNo = (invoiceNumber == null || invoiceNumber.trim().isEmpty)
          ? null
          : invoiceNumber.trim();
      _invoiceDate = invoiceDate;
      _isFilterActive = vendorId != null ||
          branchId != null ||
          _invoiceNo != null ||
          invoiceDate != null;
      final q = _invoiceNo?.toLowerCase();
      _getAllPurchaseEntry = _offlineAllEntries.where((e) {
        if (vendorId != null && e.vendorId != vendorId) return false;
        if (branchId != null && e.branchId != branchId) return false;
        if (q != null &&
            !(e.invoiceNumber?.toLowerCase().contains(q) ?? false)) {
          return false;
        }
        if (invoiceDate != null) {
          final d = e.invoiceDate;
          if (d == null ||
              d.year != invoiceDate.year ||
              d.month != invoiceDate.month ||
              d.day != invoiceDate.day) return false;
        }
        return true;
      }).toList();
      _purchaseListTotalCount = _getAllPurchaseEntry.length;
      _purchaseListPage = 1;
      _purchaseListTotalPages = 1;
      _purchaseListHasNextPage = false;
      notifyListeners();
      return;
    }
    _filterVendorId = vendorId;
    _filterBranchId = branchId;
    _invoiceNo = (invoiceNumber == null || invoiceNumber.trim().isEmpty)
        ? null
        : invoiceNumber.trim();
    _invoiceDate = invoiceDate;
    _isFilterActive = true;

    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseEntry = [];
    _purchaseListPage = 1;
    _purchaseListHasNextPage = false;
    notifyListeners();

    try {
      final queryParams = <String, String>{};
      if (vendorId != null) queryParams['vendorId'] = vendorId.toString();
      if (branchId != null) queryParams['branchId'] = branchId.toString();
      if (_invoiceNo != null) queryParams['invoiceNumber'] = _invoiceNo!;
      if (invoiceDate != null) {
        queryParams['invoiceDate'] =
            '${invoiceDate.year}-${invoiceDate.month.toString().padLeft(2, '0')}-${invoiceDate.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = '1';
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/Purchase/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseEntry = paginatedResponse.data;
      _purchaseListPage = paginatedResponse.page;
      _purchaseListTotalPages = paginatedResponse.totalPages;
      _purchaseListTotalCount = paginatedResponse.totalCount;
      _purchaseListHasNextPage = paginatedResponse.hasNextPage;

      log('FilterPurchaseEntry count=${_getAllPurchaseEntry.length} / $_purchaseListTotalCount');
    } catch (e) {
      _errorMessage = e.toString();
      log('FilterPurchaseEntry error ---> $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more filtered purchase entries (next page)
  Future<void> loadMoreFilteredEntries({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    if (_isLoadingPurchaseList || !_purchaseListHasNextPage) return;

    _isLoadingPurchaseList = true;
    notifyListeners();

    try {
      final nextPage = _purchaseListPage + 1;
      final queryParams = <String, String>{};
      if (_filterVendorId != null) queryParams['vendorId'] = _filterVendorId.toString();
      if (_filterBranchId != null) queryParams['branchId'] = _filterBranchId.toString();
      if (_invoiceNo != null) queryParams['invoiceNumber'] = _invoiceNo!;
      if (_invoiceDate != null) {
        queryParams['invoiceDate'] =
            '${_invoiceDate!.year}-${_invoiceDate!.month.toString().padLeft(2, '0')}-${_invoiceDate!.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = nextPage.toString();
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/Purchase/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseEntry.addAll(paginatedResponse.data);
      _purchaseListPage = paginatedResponse.page;
      _purchaseListTotalPages = paginatedResponse.totalPages;
      _purchaseListTotalCount = paginatedResponse.totalCount;
      _purchaseListHasNextPage = paginatedResponse.hasNextPage;

      log('LoadMoreFilter page=$nextPage, total=${_getAllPurchaseEntry.length}');
    } catch (e) {
      log('LoadMoreFilter error ---> $e');
    } finally {
      _isLoadingPurchaseList = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _filterVendorId = null;
    _filterBranchId = null;
    _invoiceNo = null;
    _invoiceDate = null;
    _isFilterActive = false;
    notifyListeners();
  }

  /// ✅ Get the current purchase entry list directly
  List<GetAllPurchaseEntry> get filteredEntries => _getAllPurchaseEntry;

  // ---------------- API ----------------
  Future<void> fetchAllPurchaseEntry({
    required BuildContext context,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseEntry = [];
    _purchaseListPage = 1;
    _purchaseListHasNextPage = false;
    _isSearchingPurchaseList = false;
    _purchaseSearchQuery = '';
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final purchaseDao = PurchaseDao(db);
        final vendorDao = VendorDao(db);
        final itemDao = ItemDao(db);
        final storeDataDao = StoreDataDao(db);

        final headers = await purchaseDao.getAllHeaders();
        final vendors = await vendorDao.getAll();
        final allItems = await itemDao.getAll();
        final allBranches = await storeDataDao.getAllBranches();
        final allVariants = await db.select(db.itemVariants).get();
        final currentUserName = await SecureStorage.getUserName();

        final vendorMap = {for (final v in vendors) v.id: v.vendorName};
        final branchMap = {for (final b in allBranches) b.id: b.branchName ?? ''};
        final itemMap = {for (final i in allItems) i.id: i};
        final variantMap = {for (final v in allVariants) v.id: v.name};

        // Build return lookup maps per purchaseId and per purchaseItemId
        final allPurchaseReturns = await db.select(db.purchaseReturns).get();
        final allPurchaseReturnItems = await db.select(db.purchaseReturnItems).get();
        final returnHeaderMap = {for (final r in allPurchaseReturns) r.purchaseReturnId: r.purchaseId};

        // returnedQtyByPurchase: total returned qty per purchase (for header-level badge)
        final Map<int, double> returnedQtyByPurchase = {};
        // returnedQtyByPurchaseItem: returned qty per purchaseItemId
        final Map<int, double> returnedQtyByPurchaseItem = {};
        // returnSubTotalByPurchase / returnTaxAmountByPurchase: aggregated per purchaseId
        final Map<int, double> returnSubTotalByPurchase = {};
        final Map<int, double> returnTaxAmountByPurchase = {};

        for (final ri in allPurchaseReturnItems) {
          final purchaseId = returnHeaderMap[ri.purchaseReturnId];
          if (purchaseId != null) {
            returnedQtyByPurchase[purchaseId] = (returnedQtyByPurchase[purchaseId] ?? 0) + ri.quantity;
            returnedQtyByPurchaseItem[ri.purchaseItemId] = (returnedQtyByPurchaseItem[ri.purchaseItemId] ?? 0) + ri.quantity;
            // lineTotal = subTotal+tax; compute subTotal portion
            final taxPct = ri.taxPercent;
            final lineTotal = ri.lineTotal;
            final lineTax = taxPct > 0 ? lineTotal * taxPct / (100 + taxPct) : 0.0;
            final lineSub = lineTotal - lineTax;
            returnSubTotalByPurchase[purchaseId] = (returnSubTotalByPurchase[purchaseId] ?? 0) + lineSub;
            returnTaxAmountByPurchase[purchaseId] = (returnTaxAmountByPurchase[purchaseId] ?? 0) + ri.taxAmount;
          }
        }

        final entries = <GetAllPurchaseEntry>[];
        for (final h in headers) {
          final dbItems = await purchaseDao.getItemsByHeader(h.purchaseId);
          final modelItems = dbItems.map((i) {
            final dbItem = itemMap[i.itemId];
            final returnedQty = returnedQtyByPurchaseItem[i.purchaseItemId] ?? 0.0;
            final availableQty = (i.quantity - returnedQty).clamp(0, i.quantity);
            return PurchaseItem(
              purchaseItemId: i.purchaseItemId,
              itemId: i.itemId,
              itemName: dbItem?.itemName,
              itemCode: dbItem?.itemCode,
              itemImageUrl: dbItem?.imageUrl,
              returnedQuantity: returnedQty,
              availableQuantity: availableQty,
              quantity: i.quantity,
              rate: i.rate,
              saleRate: i.saleRate,
              mrp: i.mrp,
              cost: i.cost,
              costInc: i.costInc,
              gross: i.gross,
              // Read tax percent & inclusive flag from item master (authoritative)
              // so the badge and tax display are always correct even if the stored
              // purchase item had a stale/default value.
              taxPercent: dbItem?.tax ?? i.taxPercent,
              taxAmount: i.taxAmount,
              discountPercent: i.discountPercent,
              discountAmount: i.discountAmount,
              lineTotal: i.lineTotal,
              batchNo: i.batchNo,
              receivedDate: i.receivedDate,
              saleTaxInclusive: dbItem?.salesInclusive ?? i.saleTaxInclusive,
              purchaseTaxInclusive: dbItem?.purchaseInclusive ?? i.purchaseTaxInclusive,
              variantId: i.variantId,
              variantName: i.variantId != null ? variantMap[i.variantId] : null,
              multiplier: i.multiplier,
            );
          }).toList();

          entries.add(GetAllPurchaseEntry(
            purchaseId: h.purchaseId,
            branchId: h.branchId,
            branchName: h.branchId != null ? branchMap[h.branchId!] : null,
            vendorId: h.vendorId,
            vendorName: vendorMap[h.vendorId],
            invoiceNumber: h.invoiceNumber,
            invoiceDate: h.invoiceDate,
            batchNo: () {
                if (modelItems.isEmpty) return null;
                final joined = modelItems
                    .map((i) => i.batchNo)
                    .whereType<String>()
                    .toSet()
                    .join(', ');
                return joined.isEmpty ? null : joined;
              }(),
            subTotal: h.subTotal,
            taxAmount: h.taxAmount,
            discountAmount: h.discountAmount,
            grandTotal: h.grandTotal,
            finalSubTotal: h.subTotal,
            finalTaxAmount: h.taxAmount,
            finalGrandTotal: h.grandTotal,
            paymentType: h.paymentType,
            taxType: h.taxType,
            remarks: h.remarks,
            createdDate: h.createdDate,
            createdByUserId: h.createdByUserId,
            createdByUserName: currentUserName,
            returnedQuantityTotal: returnedQtyByPurchase[h.purchaseId] ?? 0,
            returnSubTotal: returnSubTotalByPurchase[h.purchaseId] ?? 0,
            returnTaxAmount: returnTaxAmountByPurchase[h.purchaseId] ?? 0,
            purchaseItems: modelItems,
          ));
        }

        _getAllPurchaseEntry = entries;
        _offlineAllEntries = entries;
        _purchaseListTotalCount = entries.length;
        _purchaseListPage = 1;
        _purchaseListTotalPages = 1;
        _purchaseListHasNextPage = false;
        log("Offline PurchaseEntry count ---> ${_getAllPurchaseEntry.length}");
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/Purchase?page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseEntry = paginatedResponse.data;
      _purchaseListPage = paginatedResponse.page;
      _purchaseListTotalPages = paginatedResponse.totalPages;
      _purchaseListTotalCount = paginatedResponse.totalCount;
      _purchaseListHasNextPage = paginatedResponse.hasNextPage;

      log("PurchaseEntry count ---> ${_getAllPurchaseEntry.length} / $_purchaseListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("PurchaseEntry error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more purchase entries (next page)
  Future<void> loadMorePurchaseEntries({required BuildContext context}) async {
    if (_isLoadingPurchaseList || !_purchaseListHasNextPage) return;

    // Delegate to filter-specific loader when filters are active
    if (_isFilterActive) {
      return loadMoreFilteredEntries(context: context);
    }

    _isLoadingPurchaseList = true;
    notifyListeners();

    try {
      final nextPage = _purchaseListPage + 1;
      final apiProvider = ApiProvider();

      final String url;
      if (_isSearchingPurchaseList && _purchaseSearchQuery.isNotEmpty) {
        url = "/api/Purchase/search?search=${Uri.encodeComponent(_purchaseSearchQuery)}&page=$nextPage&pageSize=20";
      } else {
        url = "/api/Purchase?page=$nextPage&pageSize=20";
      }

      final response = await apiProvider.get(url, requiresAuth: true);

      final paginatedResponse = PurchaseListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseEntry.addAll(paginatedResponse.data);
      _purchaseListPage = paginatedResponse.page;
      _purchaseListTotalPages = paginatedResponse.totalPages;
      _purchaseListTotalCount = paginatedResponse.totalCount;
      _purchaseListHasNextPage = paginatedResponse.hasNextPage;

      log("LoadMore PurchaseEntry page=$nextPage, total=${_getAllPurchaseEntry.length}");
    } catch (e) {
      log("LoadMore PurchaseEntry error ---> $e");
    } finally {
      _isLoadingPurchaseList = false;
      notifyListeners();
    }
  }

  /// Search purchase entries using server-side search API
  Future<void> searchPurchaseEntries({
    required BuildContext context,
    required String query,
  }) async {
    if (OfflineManager.isOffline) {
      _isSearchingPurchaseList = true;
      _purchaseSearchQuery = query;
      final q = query.toLowerCase();
      _getAllPurchaseEntry = _offlineAllEntries.where((e) =>
          (e.invoiceNumber?.toLowerCase().contains(q) ?? false) ||
          (e.vendorName?.toLowerCase().contains(q) ?? false)).toList();
      _purchaseListTotalCount = _getAllPurchaseEntry.length;
      notifyListeners();
      return;
    }
    _isSearchingPurchaseList = true;
    _purchaseSearchQuery = query;
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseEntry = [];
    _purchaseListPage = 1;
    _purchaseListHasNextPage = false;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/Purchase/search?search=${Uri.encodeComponent(query)}&page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseEntry = paginatedResponse.data;
      _purchaseListPage = paginatedResponse.page;
      _purchaseListTotalPages = paginatedResponse.totalPages;
      _purchaseListTotalCount = paginatedResponse.totalCount;
      _purchaseListHasNextPage = paginatedResponse.hasNextPage;

      log("SearchPurchaseEntry query='$query' count=${_getAllPurchaseEntry.length} / $_purchaseListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("SearchPurchaseEntry error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear purchase search and reload all entries
  Future<void> clearPurchaseSearch({required BuildContext context}) async {
    _isSearchingPurchaseList = false;
    _purchaseSearchQuery = '';
    if (OfflineManager.isOffline) {
      _getAllPurchaseEntry = _offlineAllEntries;
      _purchaseListTotalCount = _offlineAllEntries.length;
      notifyListeners();
      return;
    }
    await fetchAllPurchaseEntry(context: context);
  }

  // delete

  /// Returns null on success, or an error message string on failure.
  Future<String?> deletePurchaseEntry({
    required BuildContext context,
    required int id,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final dao = PurchaseDao(db);
        // Delete items first, then header
        await (db.delete(db.purchaseItems)
              ..where((t) => t.purchaseId.equals(id)))
            .go();
        await (db.delete(db.purchaseHeaders)
              ..where((t) => t.purchaseId.equals(id)))
            .go();
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseEntry(context: context);
        log("Offline deleted purchase entry id=$id");
        return null;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline delete purchase error ---> $_errorMessage");
        return _errorMessage;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.delete("/api/Purchase/$id", requiresAuth: true);

      // Check if the response contains an error message (400 etc.)
      if (response is Map<String, dynamic> && response.containsKey('message')) {
        final msg = response['message']?.toString() ?? 'Failed to delete purchase entry';
        _errorMessage = msg;
        log("Delete failed ---> $msg");
        return msg;
      }

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseEntry(context: context);

      log("Deleted purchase entry id=$id (refetched list)");
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      log("Delete error ---> $_errorMessage");
      return _errorMessage;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //---------api get  allVendor-----------

  List<GetAllVendor> _getAllVendor = [];
  List<GetAllVendor> get getAllVendor => _getAllVendor;

  Future<void> fetchAllVendor({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllVendor = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final vendorDao = VendorDao(AppDatabase.instance);
        final rows = await vendorDao.getAll();
        _getAllVendor = rows.map((r) => GetAllVendor(
              id: r.id,
              vendorCode: r.vendorCode,
              vendorName: r.vendorName,
              contactPerson: r.contactPerson,
              mobileNumber: r.mobileNumber,
              email: r.email,
              gstNumber: r.gstNumber,
              address: r.address,
              openingBalance: r.openingBalance,
              currentBalance: r.currentBalance,
              creditLimit: r.creditLimit,
              bankName: r.bankName,
              accountNumber: r.accountNumber,
              ifscCode: r.ifscCode,
              vendorType: r.vendorType,
            )).toList();
        log("Offline fetchAllVendor count ---> ${_getAllVendor.length}");
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Vendor", requiresAuth: true);

      if (response != null) {
        final jsonString = jsonEncode(response);
        _getAllVendor = getAllVendorFromJson(jsonString);
      } else {
        // API returned null — no internet, fallback to local DB
        await _loadVendorsFromLocal();
        log("fetchAllVendor: No internet, loaded ${_getAllVendor.length} vendors from local DB");
        return;
      }

      log("fetchAllVendor count ---> ${_getAllVendor.length}");
      log(
        "fetchAllVendor vendors ---> ${_getAllVendor.map((v) => v.vendorName).toList()}",
      );
    } catch (e) {
      // On error, try local fallback
      await _loadVendorsFromLocal();
      if (_getAllVendor.isNotEmpty) {
        log("fetchAllVendor: API error, loaded ${_getAllVendor.length} vendors from local DB");
      } else {
        _errorMessage = e.toString();
        log("fetchAllVendor error ---> $_errorMessage");
      }
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //---------api get  allProduct-----------

  List<GetAllProduct> _getAllProduct = [];
  List<GetAllProduct> get getAllProduct => _getAllProduct;

  Future<void> fetchAllProduct({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    _getAllProduct = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Items", requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getAllProduct = getAllProductFromJson(jsonString);

      log("fetchAllProduct count ---> ${_getAllProduct.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchAllProduct error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //------------ add purchaseEntry----------

  int? _lastCreatedPurchaseId;
  int? get lastCreatedPurchaseId => _lastCreatedPurchaseId;

  Future<int?> addPurchaseEntry({
    required BuildContext context,
    required int branchId,
    required int vendorId,
    required DateTime invoiceDate,
    required num subTotal,
    required num taxAmount,
    required num discountAmount,
    required num grandTotal,
    required String paymentType,
    required String taxType,
    required String remarks,
    required List<Map<String, dynamic>> purchaseItems,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _lastCreatedPurchaseId = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final dao = PurchaseDao(db);
        // Generate invoice number
        final existing = await dao.getAllHeaders();
        final seq = (existing.length + 1).toString();
        final invoiceNumber = 'INO$seq';
        final now = DateTime.now();
        final headerId = await dao.insertHeader(PurchaseHeadersCompanion(
          branchId: Value(branchId),
          vendorId: Value(vendorId),
          invoiceNumber: Value(invoiceNumber),
          invoiceDate: Value(invoiceDate),
          subTotal: Value(subTotal.toDouble()),
          taxAmount: Value(taxAmount.toDouble()),
          discountAmount: Value(discountAmount.toDouble()),
          grandTotal: Value(grandTotal.toDouble()),
          returnedQuantityTotal: const Value(0.0),
          paymentType: Value(paymentType),
          taxType: Value(taxType),
          remarks: Value(remarks.isEmpty ? null : remarks),
          createdDate: Value(now),
          updatedAt: Value(now),
        ));
        _lastCreatedPurchaseId = headerId;
        // Auto-generate a batch number for this offline purchase
        final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final seqLetter = String.fromCharCode('A'.codeUnitAt(0) + (existing.length % 26));
        final autoBatchNo = 'BATCH-$dateStr-$seqLetter';
        final itemCompanions = purchaseItems.map((item) {
          final qty = (item['quantity'] as num?)?.toDouble() ?? 1.0;
          final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
          final saleRate = (item['saleRate'] as num?)?.toDouble() ?? 0.0;
          final mrp = (item['mrp'] as num?)?.toDouble() ?? 0.0;
          final discPct = (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
          final taxPct = (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
          final isPurchaseInclusive = item['purchaseTaxInclusive'] as bool? ?? false;
          // For inclusive items, rate already includes tax — extract base cost.
          // For exclusive items, rate is the base price.
          final cost = (isPurchaseInclusive && taxPct > 0)
              ? rate / (1 + taxPct / 100)
              : rate;
          final gross = cost * qty;
          final discAmt = gross * (discPct / 100);
          final taxable = gross - discAmt;
          final txAmt = taxable * (taxPct / 100);
          final lineTotal = taxable + txAmt;
          return PurchaseItemsCompanion(
            purchaseId: Value(headerId),
            itemId: Value((item['itemId'] as num).toInt()),
            quantity: Value(qty),
            rate: Value(rate),
            saleRate: Value(saleRate),
            mrp: Value(mrp),
            cost: Value(cost),
            costInc: Value(cost * (1 + taxPct / 100)),
            gross: Value(gross),
            taxPercent: Value(taxPct),
            taxAmount: Value(txAmt),
            discountPercent: Value(discPct),
            discountAmount: Value(discAmt),
            lineTotal: Value(lineTotal),
            batchNo: Value(autoBatchNo),
            saleTaxInclusive: Value(item['saleTaxInclusive'] as bool? ?? false),
            purchaseTaxInclusive: Value(item['purchaseTaxInclusive'] as bool? ?? false),
            variantId: Value(item['variantId'] as int?),
            multiplier: Value((item['multiplier'] as num?)?.toDouble() ?? 1.0),
          );
        }).toList();
        await dao.insertAllItems(itemCompanions);
        // Update item stock: add purchased quantities to Items table
        for (final item in purchaseItems) {
          final itemId = (item['itemId'] as num).toInt();
          final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
          final variantId = item['variantId'] as int?;
          if (variantId != null) {
            final varRow = await (db.select(db.itemVariants)
                  ..where((t) => t.id.equals(variantId)))
                .getSingleOrNull();
            if (varRow != null) {
              await (db.update(db.itemVariants)
                    ..where((t) => t.id.equals(variantId)))
                  .write(ItemVariantsCompanion(stock: Value(varRow.stock + qty)));
            }
          } else {
            final itemRow = await (db.select(db.items)
                  ..where((t) => t.id.equals(itemId)))
                .getSingleOrNull();
            if (itemRow != null) {
              await (db.update(db.items)..where((t) => t.id.equals(itemId)))
                  .write(ItemsCompanion(stock: Value(itemRow.stock + qty)));
            }
          }
        }
        // Create journal entries for the purchase
        // Debit: Purchase ledger (expense), Credit: Cash or Vendor ledger
        final purchaseLedger = await (db.select(db.ledgers)
          ..where((l) => l.title.equals('Purchase'))
          ..where((l) => l.branchId.equals(branchId))
          ..limit(1))
          .getSingleOrNull();

        if (purchaseLedger != null) {
          final journalId = await db.into(db.journalEntries).insert(
            JournalEntriesCompanion(
              storeId: Value(await SecureStorage.getStoreId().then((s) => s != null ? int.tryParse(s) : null)),
              branchId: Value(branchId),
              voucherNo: Value(invoiceNumber),
              voucherDate: Value(invoiceDate),
              description: Value('Purchase - $invoiceNumber'),
              referenceType: Value('Purchase'),
              referenceId: Value(headerId),
              createdDate: Value(now),
            ),
          );

          // Debit: Purchase ledger
          await db.into(db.journalEntryDetails).insert(
            JournalEntryDetailsCompanion(
              journalEntryId: Value(journalId),
              ledgerId: Value(purchaseLedger.id),
              debitAmount: Value(grandTotal.toDouble()),
              creditAmount: const Value(0),
              narration: Value('Purchase $invoiceNumber'),
            ),
          );

          // Credit: Vendor ledger (for credit) or Cash ledger (for cash/others)
          if (paymentType == 'Credit') {
            final vendorRow = await (db.select(db.vendors)
              ..where((v) => v.id.equals(vendorId))
              ..limit(1))
              .getSingleOrNull();
            final vendorLedgerId = vendorRow?.ledgerId;
            if (vendorLedgerId != null) {
              await db.into(db.journalEntryDetails).insert(
                JournalEntryDetailsCompanion(
                  journalEntryId: Value(journalId),
                  ledgerId: Value(vendorLedgerId),
                  debitAmount: const Value(0),
                  creditAmount: Value(grandTotal.toDouble()),
                  narration: Value('Purchase $invoiceNumber'),
                ),
              );
            } else {
              // Fallback to default Vendor ledger
              final defaultVendorLedger = await (db.select(db.ledgers)
                ..where((l) => l.title.equals('Vendor'))
                ..where((l) => l.branchId.equals(branchId))
                ..limit(1))
                .getSingleOrNull();
              if (defaultVendorLedger != null) {
                await db.into(db.journalEntryDetails).insert(
                  JournalEntryDetailsCompanion(
                    journalEntryId: Value(journalId),
                    ledgerId: Value(defaultVendorLedger.id),
                    debitAmount: const Value(0),
                    creditAmount: Value(grandTotal.toDouble()),
                    narration: Value('Purchase $invoiceNumber'),
                  ),
                );
              }
            }
          } else {
            // Cash / Bank / UPI → credit Cash ledger
            final cashLedger = await (db.select(db.ledgers)
              ..where((l) => l.title.equals('Cash'))
              ..where((l) => l.branchId.equals(branchId))
              ..limit(1))
              .getSingleOrNull();
            if (cashLedger != null) {
              await db.into(db.journalEntryDetails).insert(
                JournalEntryDetailsCompanion(
                  journalEntryId: Value(journalId),
                  ledgerId: Value(cashLedger.id),
                  debitAmount: const Value(0),
                  creditAmount: Value(grandTotal.toDouble()),
                  narration: Value('Purchase $invoiceNumber'),
                ),
              );
            }
          }
        }

        // ignore: use_build_context_synchronously
        await fetchAllPurchaseEntry(context: context);
        log("Offline purchase entry created id=$headerId invoice=$invoiceNumber");

        // Queue the full request for API sync when internet returns
        // (serial numbers are included in purchaseItems but not stored in local DB)
        final apiPurchaseItemsForSync = purchaseItems.map((item) {
          final Map<String, dynamic> apiItem = {
            'itemId': item['itemId'],
            'quantity': item['quantity'],
            'rate': item['rate'],
            'saleRate': item['saleRate'] ?? 0,
            'mrp': item['mrp'] ?? 0,
            'discountPercent': item['discountPercent'] ?? 0,
            'saleTaxInclusive': item['saleTaxInclusive'] ?? true,
            'purchaseTaxInclusive': item['purchaseTaxInclusive'] ?? true,
          };
          if (item['variantId'] != null) {
            apiItem['variantId'] = item['variantId'];
          }
          if (item['variantName'] != null) {
            apiItem['variantName'] = item['variantName'];
          }
          if (item['multiplier'] != null) {
            apiItem['multiplier'] = item['multiplier'];
          }
          if (item['serialNumbers'] != null) {
            apiItem['serialNumbers'] = item['serialNumbers'];
          }
          return apiItem;
        }).toList();

        await _queuePurchaseForSync({
          "branchId": branchId,
          "vendorId": vendorId,
          "invoiceDate": invoiceDate.toIso8601String(),
          "subTotal": subTotal,
          "taxAmount": taxAmount,
          "discountAmount": discountAmount,
          "grandTotal": grandTotal,
          "paymentType": paymentType,
          "taxType": taxType,
          "remarks": remarks,
          "purchaseItems": apiPurchaseItemsForSync,
        });

        return headerId;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline purchase entry add error ---> $_errorMessage");
        return null;
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
    }
    _isLoading = true;
    _errorMessage = null;
    _lastCreatedPurchaseId = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();

      // Filter purchaseItems to only include API-required fields
      final apiPurchaseItems = purchaseItems
          .map(
            (item) {
              final Map<String, dynamic> apiItem = {
                'itemId': item['itemId'],
                'quantity': item['quantity'],
                'rate': item['rate'],
                'saleRate': item['saleRate'] ?? 0,
                'mrp': item['mrp'] ?? 0,
                'discountPercent': item['discountPercent'] ?? 0,
                'saleTaxInclusive': item['saleTaxInclusive'] ?? true,
                'purchaseTaxInclusive': item['purchaseTaxInclusive'] ?? true,
              };
              
              // Include variant metadata whenever a variant is selected.
              if (item['variantId'] != null) {
                apiItem['variantId'] = item['variantId'];
              }
              if (item['variantName'] != null) {
                apiItem['variantName'] = item['variantName'];
              }
              if (item['multiplier'] != null) {
                apiItem['multiplier'] = item['multiplier'];
              }

              // Include serial numbers if provided
              if (item['serialNumbers'] != null) {
                apiItem['serialNumbers'] = item['serialNumbers'];
              }

              return apiItem;
            },
          )
          .toList();

      final requestBody = {
          "branchId": branchId,
          "vendorId": vendorId,
          "invoiceDate": invoiceDate.toIso8601String(),
          "subTotal": subTotal,
          "taxAmount": taxAmount,
          "discountAmount": discountAmount,
          "grandTotal": grandTotal,
          "paymentType": paymentType,
          "taxType": taxType,
          "remarks": remarks,
          "purchaseItems": apiPurchaseItems,
        };

      final response = await apiProvider.post(
        "/api/Purchase",
        body: requestBody,
        requiresAuth: true,
      );

      log("Purchase entry created response ---> ${jsonEncode(response)}");

      if (response != null && response['purchaseId'] != null) {
        // API succeeded
        _lastCreatedPurchaseId = response['purchaseId'];
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseEntry(context: context);
        return _lastCreatedPurchaseId;
      } else {
        // API returned null — network is down, queue for sync
        final result = await _queuePurchaseForSync(requestBody);
        if (result != null && result['queued'] == true) {
          return -1; // Sentinel value indicating queued
        }
        return null;
      }
    } catch (e) {
      // Exception (e.g. DioException) — queue for sync
      log("Purchase entry API error, queuing: $e");
      final requestBody = {
        "branchId": branchId,
        "vendorId": vendorId,
        "invoiceDate": invoiceDate.toIso8601String(),
        "subTotal": subTotal,
        "taxAmount": taxAmount,
        "discountAmount": discountAmount,
        "grandTotal": grandTotal,
        "paymentType": paymentType,
        "taxType": taxType,
        "remarks": remarks,
        "purchaseItems": purchaseItems
            .map((item) {
              final Map<String, dynamic> apiItem = {
                'itemId': item['itemId'],
                'quantity': item['quantity'],
                'rate': item['rate'],
                'saleRate': item['saleRate'] ?? 0,
                'mrp': item['mrp'] ?? 0,
                'discountPercent': item['discountPercent'] ?? 0,
                'saleTaxInclusive': item['saleTaxInclusive'] ?? true,
                'purchaseTaxInclusive': item['purchaseTaxInclusive'] ?? true,
              };
              if (item['variantId'] != null) {
                apiItem['variantId'] = item['variantId'];
              }
              if (item['variantName'] != null) {
                apiItem['variantName'] = item['variantName'];
              }
              if (item['multiplier'] != null) {
                apiItem['multiplier'] = item['multiplier'];
              }
              if (item['serialNumbers'] != null) {
                apiItem['serialNumbers'] = item['serialNumbers'];
              }
              return apiItem;
            })
            .toList(),
      };
      final result = await _queuePurchaseForSync(requestBody);
      if (result != null && result['queued'] == true) {
        return -1; // Sentinel value indicating queued
      }
      _errorMessage = e.toString();
      log("Purchase entry add error ---> $_errorMessage");
      return null;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //---------api get  allProduct by Branch-----------

  List<GetAllProduct> _getAllProductbyBranch = [];
  List<GetAllProduct> get getAllProductbyBranch => _getAllProductbyBranch;

  Future<void> fetchAllProductbyBranch({
    required BuildContext context,
    required int branchId,
  }) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    _errorMessage = null;
    _getAllProductbyBranch = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/Items/by-branch/$branchId",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getAllProductbyBranch = getAllProductFromJson(jsonString);

      log("_getAllProductbyBranch count ---> ${_getAllProductbyBranch.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllProductbyBranch error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== CART FUNCTIONALITY ====================

  List<CategoriesItemsResponseModel> _categories = [];
  List<CategoriesItemsResponseModel> get categories => _categories;

  final Map<int, PurchaseCartItem> _cart = {};
  Map<int, PurchaseCartItem> get cart => _cart;

  // Regional name display toggle (kept for backward compatibility)
  bool _showRegionalName = false;
  bool get showRegionalName => _showRegionalName;

  void toggleRegionalName() {
    _showRegionalName = !_showRegionalName;
    notifyListeners();
  }

  /// Get display name for an item based on item's switchToRegionalLanguage setting
  String getItemDisplayName(Items item) {
    if (item.switchToRegionalLanguage == true &&
        item.regionalName != null &&
        item.regionalName!.isNotEmpty) {
      return item.regionalName!;
    }
    return item.itemName?.capitalizeFirst() ?? 'Item';
  }

  // Cart totals
  int get totalItems => _cart.length;
  double get totalQuantity =>
      _cart.values.fold(0, (sum, item) => sum + item.quantity);

  // Simple total (costInc × quantity) - used for bottom bar display
  // Shows tax-inclusive amount for all items
  double get simpleTotal =>
      _cart.values.fold(0.0, (sum, item) => sum + (item.costInc * item.quantity));

  // Total gross amount (Cost × Quantity for all items)
  double get totalGrossAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.grossAmount);

  // Total discount amount
  double get totalDiscount =>
      _cart.values.fold(0, (sum, item) => sum + item.discountAmount);

  // Total taxable amount (Gross - Discount)
  double get totalTaxableAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.taxableAmount);

  // Total tax amount
  double get totalTax =>
      _cart.values.fold(0, (sum, item) => sum + item.taxAmount);

  // Grand total (Taxable + Tax)
  double get totalAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.totalPrice);

  /// Fetch categories with items from API (legacy - kept for backward compatibility)
  Future<void> getCategoriesWithItems({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    _isLoading = true;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final response = await ApiProvider().get(
        ApiEndpoint.getCategoriesWithItems,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _categories = CategoriesItemsResponseModel.fromJsonList(response);
        log('Fetched ${_categories.length} categories with items for purchase');
        notifyListeners();
      } else {
        log('Failed to fetch categories with items: Invalid response');
        if (context.mounted) {
          NotifySnackBar.show('Failed to load categories');
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching categories with items: $e');
      log('StackTrace: $stackTrace');
      if (context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== NEW POS CATEGORY APIs ====================

  List<PosCategory> _posCategories = [];
  List<PosCategory> get posCategories => _posCategories;

  List<Items> _posCategoryItems = [];
  List<Items> get posCategoryItems => _posCategoryItems;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  int _totalPages = 1;
  int get totalPages => _totalPages;

  bool _hasNextPage = false;
  bool get hasNextPage => _hasNextPage;

  int _selectedCategoryId = 0;
  int get selectedCategoryId => _selectedCategoryId;

  bool _isLoadingItems = false;
  bool get isLoadingItems => _isLoadingItems;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  /// Fetch POS categories from /api/Pos/categories
  Future<void> fetchPosCategories({required BuildContext context}) async {
    _isLoading = true;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.categories).get();
        final allItems = await db.select(db.items).get();
        // Count items per categoryId
        final countMap = <int, int>{};
        for (final item in allItems) {
          countMap[item.categoryId] = (countMap[item.categoryId] ?? 0) + 1;
        }
        final totalCount = allItems.length;
        _posCategories = rows.map((r) => PosCategory(
              id: r.id,
              categoryCode: r.categoryCode,
              categoryName: r.categoryName,
              // "ALL" category shows total item count; individual categories
              // use the per-category count from the items table.
              itemCount: (r.categoryCode.toUpperCase() == 'ALL')
                  ? totalCount
                  : (countMap[r.id] ?? 0),
            )).toList();
        log('Offline fetchPosCategories count=${_posCategories.length}');
        return;
      }

      String categoriesUrl = ApiEndpoint.posCategories;
      if (_selectedBranchId != null) {
        categoriesUrl += "?branchId=$_selectedBranchId&type=purchase";
      }
      final response = await ApiProvider().get(
        categoriesUrl,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _posCategories = PosCategory.fromJsonList(response);
        log('Fetched ${_posCategories.length} POS categories');
      } else {
        // API returned null or invalid — no internet, fallback to local DB
        await _loadCategoriesFromLocal();
        if (_posCategories.isNotEmpty) {
          log('fetchPosCategories: No internet, loaded ${_posCategories.length} categories from local DB');
        } else {
          log('Failed to fetch POS categories: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to load categories');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching POS categories: $e');
      log('StackTrace: $stackTrace');
      // Fallback to local DB on error
      await _loadCategoriesFromLocal();
      if (_posCategories.isEmpty && context.mounted) {
        NotifySnackBar.show('Error loading categories');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch items by category from /api/Pos/categories/{categoryId}/items
  Future<void> fetchCategoryItems({
    required BuildContext context,
    required int categoryId,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _selectedCategoryId = categoryId;
      _isSearching = false;
      _searchQuery = '';
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final itemDao = ItemDao(AppDatabase.instance);
        final db = AppDatabase.instance;
        final rows = await (categoryId == 0
            ? itemDao.getAll()
            : itemDao.getByCategory(categoryId));
        // Pre-fetch all variants and group by itemId for variant type 2 items
        final allDbVariants = await db.select(db.itemVariants).get();
        final variantsByItemId = <int, List<ItemVariant>>{};
        for (final v in allDbVariants) {
          variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
            id: v.id,
            itemId: v.itemId,
            name: v.name,
            multiplier: v.multiplier,
            price: v.price,
            mrp: v.mrp,
            saleRate: v.saleRate,
            purchaseRate: v.purchaseRate,
            tax: v.tax,
            stock: v.stock,
            barcode: v.barcode,
            gstInSalesRate: v.gstInSalesRate,
            gstInPurchaseRate: v.gstInPurchaseRate,
            sortOrder: v.sortOrder,
            isActive: v.isActive,
          ));
        }
        final items = rows.map((r) => Items(
              id: r.id,
              itemCode: r.itemCode,
              barcode: r.barcode,
              itemName: r.itemName,
              categoryId: r.categoryId,
              salesRate: r.salesRate,
              purchaseRate: r.purchaseRate,
              mrp: r.mrp,
              stock: r.stock,
              tax: r.tax,
              imageUrl: r.imageUrl,
              branchId: r.branchId,
              isActive: r.isActive,
              variantType: r.variantType.index,
              baseUnit: r.baseUnit,
              hasVariants: r.hasVariants,
              salesInclusive: r.salesInclusive,
              purchaseInclusive: r.purchaseInclusive,
              gstType: r.gstType,
              // Compute tax-inclusive purchase rate for display:
              // Inclusive items: purchaseRate already includes tax.
              // Exclusive items: add tax to get the tax-included rate.
              gstInPurchaseRate: r.gstInPurchaseRate ??
                  (r.purchaseInclusive
                      ? r.purchaseRate
                      : r.purchaseRate * (1 + r.tax / 100)),
              variants: (r.hasVariants == true && r.variantType.index == 2)
                  ? variantsByItemId[r.id]
                  : null,
            )).toList();
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('Offline fetchCategoryItems category=$categoryId count=${items.length}');
        return;
      }

      String url = "${ApiEndpoint.posCategoryItems}/$categoryId/items?page=$page&pageSize=$pageSize";
      if (_selectedBranchId != null) {
        url += "&branchId=$_selectedBranchId&type=purchase";
      }
      final response = await ApiProvider().get(
        url,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        if (loadMore) {
          _posCategoryItems.addAll(parsed.data ?? []);
        } else {
          _posCategoryItems = parsed.data ?? [];
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('Fetched ${parsed.data?.length ?? 0} items for category $categoryId (page $page/$_totalPages)');
      } else {
        // API returned null — no internet, fallback to local DB
        await _loadCategoryItemsFromLocal(categoryId, loadMore);
        if (_posCategoryItems.isNotEmpty) {
          log('fetchCategoryItems: No internet, loaded ${_posCategoryItems.length} items from local DB');
        } else {
          log('Failed to fetch category items: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to load items');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error fetching category items: $e');
      log('StackTrace: $stackTrace');
      // Fallback to local DB on error
      await _loadCategoryItemsFromLocal(categoryId, loadMore);
      if (_posCategoryItems.isEmpty && context.mounted) {
        NotifySnackBar.show('Error loading items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Load next page of items for current category
  Future<void> loadMoreCategoryItems({required BuildContext context}) async {
    if (!_hasNextPage || _isLoadingItems) return;

    if (_isSearching && _searchQuery.isNotEmpty) {
      await searchItems(
        context: context,
        query: _searchQuery,
        page: _currentPage + 1,
        loadMore: true,
      );
    } else {
      await fetchCategoryItems(
        context: context,
        categoryId: _selectedCategoryId,
        page: _currentPage + 1,
        loadMore: true,
      );
    }
  }

  /// Search items from /api/Pos/items/search
  Future<void> searchItems({
    required BuildContext context,
    required String query,
    int page = 1,
    int pageSize = 30,
    bool loadMore = false,
  }) async {
    if (query.trim().isEmpty) {
      // If search cleared, reload category items
      _isSearching = false;
      _searchQuery = '';
      await fetchCategoryItems(
        context: context,
        categoryId: _selectedCategoryId,
      );
      return;
    }

    if (!loadMore) {
      _isLoadingItems = true;
      _posCategoryItems = [];
      _currentPage = 1;
      _isSearching = true;
      _searchQuery = query;
    } else {
      _isLoadingItems = true;
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final itemDao = ItemDao(AppDatabase.instance);
        final db = AppDatabase.instance;
        final rows = await itemDao.search(query.trim());
        // Pre-fetch all variants and group by itemId for variant type 2 items
        final allDbVariants = await db.select(db.itemVariants).get();
        final variantsByItemId = <int, List<ItemVariant>>{};
        for (final v in allDbVariants) {
          variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
            id: v.id,
            itemId: v.itemId,
            name: v.name,
            multiplier: v.multiplier,
            price: v.price,
            mrp: v.mrp,
            saleRate: v.saleRate,
            purchaseRate: v.purchaseRate,
            tax: v.tax,
            stock: v.stock,
            barcode: v.barcode,
            gstInSalesRate: v.gstInSalesRate,
            gstInPurchaseRate: v.gstInPurchaseRate,
            sortOrder: v.sortOrder,
            isActive: v.isActive,
          ));
        }
        final items = rows.map((r) => Items(
              id: r.id,
              itemCode: r.itemCode,
              barcode: r.barcode,
              itemName: r.itemName,
              categoryId: r.categoryId,
              salesRate: r.salesRate,
              purchaseRate: r.purchaseRate,
              mrp: r.mrp,
              stock: r.stock,
              tax: r.tax,
              imageUrl: r.imageUrl,
              branchId: r.branchId,
              isActive: r.isActive,
              variantType: r.variantType.index,
              baseUnit: r.baseUnit,
              hasVariants: r.hasVariants,
              salesInclusive: r.salesInclusive,
              purchaseInclusive: r.purchaseInclusive,
              gstType: r.gstType,
              variants: (r.hasVariants == true && r.variantType.index == 2)
                  ? variantsByItemId[r.id]
                  : null,
            )).toList();
        if (loadMore) {
          _posCategoryItems.addAll(items);
        } else {
          _posCategoryItems = items;
        }
        _currentPage = 1;
        _totalPages = 1;
        _hasNextPage = false;
        log('Offline searchItems "$query" count=${items.length}');
        return;
      }

      String searchUrl = "${ApiEndpoint.posItemsSearch}?search=${Uri.encodeComponent(query)}&page=$page&pageSize=$pageSize";
      if (_selectedBranchId != null) {
        searchUrl += "&branchId=$_selectedBranchId";
      }
      final response = await ApiProvider().get(
        searchUrl,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final parsed = PosCategoryItemsResponse.fromJson(response);
        if (loadMore) {
          _posCategoryItems.addAll(parsed.data ?? []);
        } else {
          _posCategoryItems = parsed.data ?? [];
        }
        _currentPage = parsed.page ?? 1;
        _totalPages = parsed.totalPages ?? 1;
        _hasNextPage = parsed.hasNextPage ?? false;

        log('Search "$query" returned ${parsed.data?.length ?? 0} items (page $page/$_totalPages)');
      } else {
        // API returned null — no internet, fallback to local search
        await _loadSearchItemsFromLocal(query, loadMore);
        if (_posCategoryItems.isNotEmpty) {
          log('searchItems: No internet, loaded ${_posCategoryItems.length} items from local DB');
        } else {
          log('Failed to search items: Invalid response');
          if (context.mounted) {
            NotifySnackBar.show('Failed to search items');
          }
        }
      }
    } catch (e, stackTrace) {
      log('Error searching items: $e');
      log('StackTrace: $stackTrace');
      // Fallback to local search on error
      await _loadSearchItemsFromLocal(query, loadMore);
      if (_posCategoryItems.isEmpty && context.mounted) {
        NotifySnackBar.show('Error searching items');
      }
    } finally {
      _isLoadingItems = false;
      notifyListeners();
    }
  }

  /// Add item to cart or increment quantity
  void addToCart(Items item, BuildContext context) {
    if (item.id == null) return;

    // Only block for Feature type variants (variantType == 2)
    // Qty type variants (variantType == 1) and None (variantType == 0) should add directly
    if (item.hasVariants == true && 
        item.variantType == 2 && 
        item.variants != null && 
        item.variants!.isNotEmpty) {
      // Don't add directly - caller should show variant selection dialog
      return;
    }

    if (_cart.containsKey(item.id)) {
      _cart[item.id]!.quantity++;
    } else {
      _cart[item.id!] = PurchaseCartItem(item: item, quantity: 1);
    }
    notifyListeners();
  }

  /// Add variant to cart (creates unique cart ID for variant)
  void addVariantToCart(Items item, ItemVariant variant, BuildContext context) {
    if (item.id == null || variant.id == null) return;

    // Create a unique ID for the variant combination (item.id * 10000 + variant.id)
    final variantCartId = (item.id! * 10000) + variant.id!;

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity++;
    } else {
      // Create a modified item with variant details
      // Use variant's own purchaseRate, mrp, saleRate, tax if available
      final effectivePurchaseRate = variant.purchaseRate ?? item.purchaseRate;
      final effectiveMrp = variant.mrp ?? item.mrp;
      final effectiveTax = variant.tax ?? item.tax;
      final effectiveSaleRate = variant.saleRate ?? variant.price ?? item.salesRate;
      final effectiveGstInPurchaseRate = variant.purchaseRate ?? item.gstInPurchaseRate;
      final effectiveGstInSalesRate = variant.saleRate ?? 
          (item.salesInclusive == true
              ? (variant.price ?? item.gstInSalesRate)
              : ((variant.price ?? 0) * (1 + (effectiveTax ?? 0) / 100)));

      final variantItem = Items(
        id: item.id, // Use ORIGINAL item ID for API submission
        itemCode: item.itemCode,
        barcode: variant.barcode ?? item.barcode,
        itemName: '${item.itemName} (${variant.name})',
        regionalName: item.regionalName != null
            ? '${item.regionalName} (${variant.name})'
            : null,
        itemClass: item.itemClass,
        stock: variant.stock?.toDouble(),
        salesRate: effectiveSaleRate,
        purchaseRate: effectivePurchaseRate,
        mrp: effectiveMrp,
        tax: effectiveTax,
        imageUrl: item.imageUrl,
        branchId: item.branchId,
        gstType: item.gstType,
        gstInPurchaseRate: effectiveGstInPurchaseRate,
        gstInSalesRate: effectiveGstInSalesRate,
        salesInclusive: item.salesInclusive,
        purchaseInclusive: item.purchaseInclusive,
        costValue: item.costValue,
        saleValue: effectiveSaleRate,
        switchToRegionalLanguage: item.switchToRegionalLanguage,
        negativeStockEntry: item.negativeStockEntry,
        serialNumberAvailable:
            variant.serialNumberAvailable ?? item.serialNumberAvailable,
        variantType: item.variantType,
        baseUnit: item.baseUnit,
        hasVariants: false, // This is the variant item itself
        variants: null,
      );

      _cart[variantCartId] = PurchaseCartItem(
        item: variantItem,
        quantity: 1,
        variantId: variant.id,
        multiplier: variant.multiplier?.toDouble(),
        variantName: variant.name,
      );
    }
    notifyListeners();
  }

  /// Set variant item quantity directly (for variant selection sheet)
  void setVariantItemQuantity(
    Items item,
    ItemVariant variant,
    double quantity,
    BuildContext context,
  ) {
    if (item.id == null || variant.id == null) return;

    // Create a unique ID for the variant combination
    final variantCartId = (item.id! * 10000) + variant.id!;

    if (quantity <= 0) {
      _cart.remove(variantCartId);
      notifyListeners();
      return;
    }

    if (_cart.containsKey(variantCartId)) {
      _cart[variantCartId]!.quantity = quantity;
    } else {
      // Create a modified item with variant details
      // Use variant's own purchaseRate, mrp, saleRate, tax if available
      final effectivePurchaseRate = variant.purchaseRate ?? item.purchaseRate;
      final effectiveMrp = variant.mrp ?? item.mrp;
      final effectiveTax = variant.tax ?? item.tax;
      final effectiveSaleRate = variant.saleRate ?? variant.price ?? item.salesRate;
      final effectiveGstInPurchaseRate = variant.purchaseRate ?? item.gstInPurchaseRate;
      final effectiveGstInSalesRate = variant.saleRate ?? 
          (item.salesInclusive == true
              ? (variant.price ?? item.gstInSalesRate)
              : ((variant.price ?? 0) * (1 + (effectiveTax ?? 0) / 100)));

      final variantItem = Items(
        id: item.id, // Use ORIGINAL item ID for API submission
        itemCode: item.itemCode,
        barcode: variant.barcode ?? item.barcode,
        itemName: '${item.itemName} (${variant.name})',
        regionalName: item.regionalName != null
            ? '${item.regionalName} (${variant.name})'
            : null,
        itemClass: item.itemClass,
        stock: variant.stock?.toDouble(),
        salesRate: effectiveSaleRate,
        purchaseRate: effectivePurchaseRate,
        mrp: effectiveMrp,
        tax: effectiveTax,
        imageUrl: item.imageUrl,
        branchId: item.branchId,
        gstType: item.gstType,
        gstInPurchaseRate: effectiveGstInPurchaseRate,
        gstInSalesRate: effectiveGstInSalesRate,
        salesInclusive: item.salesInclusive,
        purchaseInclusive: item.purchaseInclusive,
        costValue: item.costValue,
        saleValue: effectiveSaleRate,
        switchToRegionalLanguage: item.switchToRegionalLanguage,
        negativeStockEntry: item.negativeStockEntry,
        serialNumberAvailable:
            variant.serialNumberAvailable ?? item.serialNumberAvailable,
        variantType: item.variantType,
        baseUnit: item.baseUnit,
        hasVariants: false,
        variants: null,
      );

      _cart[variantCartId] = PurchaseCartItem(
        item: variantItem,
        quantity: quantity,
        variantId: variant.id,
        multiplier: variant.multiplier?.toDouble(),
        variantName: variant.name,
      );
    }
    notifyListeners();
  }

  /// Remove item from cart or decrement quantity
  void removeFromCart(int? itemId) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (_cart[itemId]!.quantity > 1) {
      _cart[itemId]!.quantity--;
    } else {
      _cart.remove(itemId);
    }
    notifyListeners();
  }

  /// Remove item from cart completely (regardless of quantity)
  void deleteFromCart(int? itemId) {
    if (itemId == null || !_cart.containsKey(itemId)) return;
    _cart.remove(itemId);
    notifyListeners();
  }

  /// Get quantity of item in cart
  double getItemQuantity(int? itemId) {
    if (itemId == null) return 0;
    return _cart[itemId]?.quantity ?? 0;
  }

  /// Set item quantity directly
  void setItemQuantity(int? itemId, double quantity) {
    if (itemId == null) return;

    if (quantity <= 0) {
      _cart.remove(itemId);
      notifyListeners();
      return;
    }

    if (_cart.containsKey(itemId)) {
      _cart[itemId]!.quantity = quantity;
    }
    notifyListeners();
  }

  /// Update discount for an item in cart
  void updateDiscount(int? itemId, double discount) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (discount < 0) {
      NotifySnackBar.show('Discount cannot be negative');
      return;
    }

    // Allow setting the value even if > 100, so error UI can display
    // Show warning snackbar for invalid values
    if (discount > 100) {
      NotifySnackBar.show('Discount cannot exceed 100%');
    }

    // Update the discount value to trigger error display in UI
    _cart[itemId]!.discount = discount;
    notifyListeners();
  }

  /// Update purchase rate for an item in cart
  void updatePurchaseRate(int? itemId, double newRate) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (newRate < 0) {
      NotifySnackBar.show('Rate cannot be negative');
      return;
    }

    _cart[itemId]!.customPurchaseRate = newRate;
    log('Updated purchase rate for item $itemId to $newRate');
    notifyListeners();
  }

  /// Update sale rate for an item in cart
  void updateSaleRate(int? itemId, double newRate) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (newRate < 0) {
      NotifySnackBar.show('Rate cannot be negative');
      return;
    }

    _cart[itemId]!.customSaleRate = newRate;
    log('Updated sale rate for item $itemId to $newRate');
    notifyListeners();
  }

  /// Update MRP for an item in cart
  void updateMrp(int? itemId, double newMrp) {
    if (itemId == null || !_cart.containsKey(itemId)) return;

    if (newMrp < 0) {
      NotifySnackBar.show('MRP cannot be negative');
      return;
    }

    _cart[itemId]!.customMrp = newMrp;
    log('Updated MRP for item $itemId to $newMrp');
    notifyListeners();
  }

  /// Update serial numbers for an item in cart
  void updateSerialNumbers(int cartKey, List<String> serialNumbers) {
    if (!_cart.containsKey(cartKey)) return;
    _cart[cartKey]!.serialNumbers = List<String>.from(serialNumbers);
    notifyListeners();
  }

  /// Clear cart
  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

//------fetch purchase entry by id api------
  List<GetPurchaseEntryInvoice> _getAllPurchaseEntryInvoice = [];
  List<GetPurchaseEntryInvoice> get getAllPurchaseEntryInvoice =>_getAllPurchaseEntryInvoice;
    Future<void> fetchPurchaseEntryInvoiceByparchaseId({required BuildContext context, required int id}) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      _getAllPurchaseEntryInvoice = [];
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final purchaseDao = PurchaseDao(db);
        final vendorDao = VendorDao(db);
        final itemDao = ItemDao(db);
        final storeDataDao = StoreDataDao(db);

        final header = await purchaseDao.getById(id);
        final vendors = await vendorDao.getAll();
        final allItems = await itemDao.getAll();
        final allBranches = await storeDataDao.getAllBranches();
        final allVariants = await db.select(db.itemVariants).get();
        final currentUserName = await SecureStorage.getUserName();

        final vendorMap = {for (final v in vendors) v.id: v.vendorName};
        final branchMap = {for (final b in allBranches) b.id: b.branchName ?? ''};
        final itemMap = {for (final i in allItems) i.id: i};
        final variantMap = {for (final v in allVariants) v.id: v.name};

        final dbItems = await purchaseDao.getItemsByHeader(id);
        final modelItems = dbItems.map((i) {
          final dbItem = itemMap[i.itemId];
          return invoiceModel.PurchaseItem(
            purchaseItemId: i.purchaseItemId,
            itemId: i.itemId,
            itemName: dbItem?.itemName,
            itemCode: dbItem?.itemCode,
            itemImageUrl: dbItem?.imageUrl,
            quantity: i.quantity,
            rate: i.rate,
            saleRate: i.saleRate,
            mrp: i.mrp,
            cost: i.cost,
            costInc: i.costInc,
            gross: i.gross,
            taxPercent: dbItem?.tax ?? i.taxPercent,
            taxAmount: i.taxAmount,
            discountPercent: i.discountPercent,
            discountAmount: i.discountAmount,
            lineTotal: i.lineTotal,
            batchNo: i.batchNo,
            receivedDate: i.receivedDate,
            saleTaxInclusive: dbItem?.salesInclusive ?? i.saleTaxInclusive,
            purchaseTaxInclusive: dbItem?.purchaseInclusive ?? i.purchaseTaxInclusive,
            variantId: i.variantId,
            variantName: i.variantId != null ? variantMap[i.variantId] : null,
            multiplier: i.multiplier,
          );
        }).toList();

        final batchNo = () {
          if (modelItems.isEmpty) return null;
          final joined = modelItems
              .map((i) => i.batchNo)
              .whereType<String>()
              .toSet()
              .join(', ');
          return joined.isEmpty ? null : joined;
        }();

        final invoice = GetPurchaseEntryInvoice(
          purchaseId: header.purchaseId,
          branchId: header.branchId,
          branchName: header.branchId != null ? branchMap[header.branchId!] : null,
          vendorId: header.vendorId,
          vendorName: vendorMap[header.vendorId],
          invoiceNumber: header.invoiceNumber,
          invoiceDate: header.invoiceDate,
          batchNo: batchNo,
          subTotal: header.subTotal,
          taxAmount: header.taxAmount,
          cgstAmount: (header.taxType?.toUpperCase() == 'GST') ? (header.taxAmount ?? 0) / 2 : 0,
          sgstAmount: (header.taxType?.toUpperCase() == 'GST') ? (header.taxAmount ?? 0) / 2 : 0,
          igstAmount: (header.taxType?.toUpperCase() == 'IGST') ? header.taxAmount : 0,
          discountAmount: header.discountAmount,
          grandTotal: header.grandTotal,
          finalSubTotal: header.subTotal,
          finalTaxAmount: header.taxAmount,
          finalGrandTotal: header.grandTotal,
          paymentType: header.paymentType,
          taxType: header.taxType,
          remarks: header.remarks,
          createdDate: header.createdDate,
          createdByUserId: header.createdByUserId,
          createdByUserName: currentUserName,
          purchaseItems: modelItems,
        );

        _getAllPurchaseEntryInvoice = [invoice];
        log("Offline fetchPurchaseEntryInvoiceByparchaseId id=$id items=${modelItems.length}");
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline fetchPurchaseEntryInvoiceByparchaseId error ---> $_errorMessage");
      } finally {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseEntryInvoice = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get("/api/Purchase/$id",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getAllPurchaseEntryInvoice = [getPurchaseEntryInvoiceFromJson(jsonString)];

      log("_getAllPurchaseEntryInvoice count ---> ${_getAllPurchaseEntryInvoice.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllPurchaseEntryInvoice error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ==================== OFFLINE HELPERS ====================

  /// Load vendors from local Drift DB (used when API is unreachable)
  Future<void> _loadVendorsFromLocal() async {
    final vendorDao = VendorDao(AppDatabase.instance);
    final rows = await vendorDao.getAll();
    _getAllVendor = rows.map((r) => GetAllVendor(
          id: r.id,
          vendorCode: r.vendorCode,
          vendorName: r.vendorName,
          contactPerson: r.contactPerson,
          mobileNumber: r.mobileNumber,
          email: r.email,
          gstNumber: r.gstNumber,
          address: r.address,
          openingBalance: r.openingBalance,
          currentBalance: r.currentBalance,
          creditLimit: r.creditLimit,
          bankName: r.bankName,
          accountNumber: r.accountNumber,
          ifscCode: r.ifscCode,
          vendorType: r.vendorType,
        )).toList();
  }

  /// Queue a purchase entry for later sync when internet is restored
  Future<Map<String, dynamic>?> _queuePurchaseForSync(
      Map<String, dynamic> requestBody) async {
    try {
      final db = AppDatabase.instance;
      final payload = jsonEncode(requestBody);

      await db.into(db.pendingPurchases).insert(PendingPurchasesCompanion(
        jsonPayload: Value(payload),
        createdAt: Value(DateTime.now()),
      ));

      ConnectivityService().refreshPendingCount();

      final count = await (db.select(db.pendingPurchases)
            ..where((t) => t.isSynced.equals(false)))
          .get();

      log('PurchaseEntryController: Purchase queued for sync (${count.length} pending)');

      return {
        'success': true,
        'queued': true,
        'message': 'Purchase saved locally. Will sync when online.',
        'offlinePendingCount': count.length,
      };
    } catch (e) {
      log('PurchaseEntryController: Failed to queue purchase — $e');
      NotifySnackBar.show(
        'Failed to save purchase locally: $e',
        SnackBarType.Fail,
      );
      return null;
    }
  }

  /// Load categories from local Drift DB (used when API is unreachable)
  Future<void> _loadCategoriesFromLocal() async {
    final db = AppDatabase.instance;
    final rows = await db.select(db.categories).get();
    final allItems = await db.select(db.items).get();
    final countMap = <int, int>{};
    for (final item in allItems) {
      countMap[item.categoryId] = (countMap[item.categoryId] ?? 0) + 1;
    }
    final totalCount = allItems.length;
    _posCategories = rows.map((r) => PosCategory(
          id: r.id,
          categoryCode: r.categoryCode,
          categoryName: r.categoryName,
          itemCount: (r.categoryCode.toUpperCase() == 'ALL')
              ? totalCount
              : (countMap[r.id] ?? 0),
        )).toList();
  }

  /// Load category items from local Drift DB (used when API is unreachable)
  Future<void> _loadCategoryItemsFromLocal(int categoryId, bool loadMore) async {
    final itemDao = ItemDao(AppDatabase.instance);
    final db = AppDatabase.instance;
    final rows = await (categoryId == 0
        ? itemDao.getAll()
        : itemDao.getByCategory(categoryId));
    final allDbVariants = await db.select(db.itemVariants).get();
    final variantsByItemId = <int, List<ItemVariant>>{};
    for (final v in allDbVariants) {
      variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
        id: v.id,
        itemId: v.itemId,
        name: v.name,
        multiplier: v.multiplier,
        price: v.price,
        mrp: v.mrp,
        saleRate: v.saleRate,
        purchaseRate: v.purchaseRate,
        tax: v.tax,
        stock: v.stock,
        barcode: v.barcode,
        gstInSalesRate: v.gstInSalesRate,
        gstInPurchaseRate: v.gstInPurchaseRate,
        sortOrder: v.sortOrder,
        isActive: v.isActive,
        serialNumberAvailable: v.serialNumberAvailable,
      ));
    }
    final items = rows.map((r) => Items(
          id: r.id,
          itemCode: r.itemCode,
          barcode: r.barcode,
          itemName: r.itemName,
          categoryId: r.categoryId,
          salesRate: r.salesRate,
          purchaseRate: r.purchaseRate,
          mrp: r.mrp,
          stock: r.stock,
          tax: r.tax,
          imageUrl: r.imageUrl,
          branchId: r.branchId,
          isActive: r.isActive,
          serialNumberAvailable: r.serialNumberAvailable,
          variantType: r.variantType.index,
          baseUnit: r.baseUnit,
          hasVariants: r.hasVariants,
          salesInclusive: r.salesInclusive,
          purchaseInclusive: r.purchaseInclusive,
          gstType: r.gstType,
          gstInPurchaseRate: r.gstInPurchaseRate ??
              (r.purchaseInclusive
                  ? r.purchaseRate
                  : r.purchaseRate * (1 + r.tax / 100)),
          variants: (r.hasVariants == true && r.variantType.index == 2)
              ? variantsByItemId[r.id]
              : null,
        )).toList();
    if (loadMore) {
      _posCategoryItems.addAll(items);
    } else {
      _posCategoryItems = items;
    }
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
  }

  /// Search items from local Drift DB (used when API is unreachable)
  Future<void> _loadSearchItemsFromLocal(String query, bool loadMore) async {
    final itemDao = ItemDao(AppDatabase.instance);
    final db = AppDatabase.instance;
    final rows = await itemDao.search(query.trim());
    final allDbVariants = await db.select(db.itemVariants).get();
    final variantsByItemId = <int, List<ItemVariant>>{};
    for (final v in allDbVariants) {
      variantsByItemId.putIfAbsent(v.itemId, () => []).add(ItemVariant(
        id: v.id,
        itemId: v.itemId,
        name: v.name,
        multiplier: v.multiplier,
        price: v.price,
        mrp: v.mrp,
        saleRate: v.saleRate,
        purchaseRate: v.purchaseRate,
        tax: v.tax,
        stock: v.stock,
        barcode: v.barcode,
        gstInSalesRate: v.gstInSalesRate,
        gstInPurchaseRate: v.gstInPurchaseRate,
        sortOrder: v.sortOrder,
        isActive: v.isActive,
        serialNumberAvailable: v.serialNumberAvailable,
      ));
    }
    final items = rows.map((r) => Items(
          id: r.id,
          itemCode: r.itemCode,
          barcode: r.barcode,
          itemName: r.itemName,
          categoryId: r.categoryId,
          salesRate: r.salesRate,
          purchaseRate: r.purchaseRate,
          mrp: r.mrp,
          stock: r.stock,
          tax: r.tax,
          imageUrl: r.imageUrl,
          branchId: r.branchId,
          isActive: r.isActive,
          serialNumberAvailable: r.serialNumberAvailable,
          variantType: r.variantType.index,
          baseUnit: r.baseUnit,
          hasVariants: r.hasVariants,
          salesInclusive: r.salesInclusive,
          purchaseInclusive: r.purchaseInclusive,
          gstType: r.gstType,
          gstInPurchaseRate: r.gstInPurchaseRate ??
              (r.purchaseInclusive
                  ? r.purchaseRate
                  : r.purchaseRate * (1 + r.tax / 100)),
          variants: (r.hasVariants == true && r.variantType.index == 2)
              ? variantsByItemId[r.id]
              : null,
        )).toList();
    if (loadMore) {
      _posCategoryItems.addAll(items);
    } else {
      _posCategoryItems = items;
    }
    _currentPage = 1;
    _totalPages = 1;
    _hasNextPage = false;
  }
}
