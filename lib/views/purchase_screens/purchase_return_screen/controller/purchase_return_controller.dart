import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart' hide PurchaseItem, PurchaseReturnItem;
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/request_model/purchase_return_request_model.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/model/GetAllPurchaseReturn_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_return_screen/model/GetPurchaseInfoByInvoiceNo_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

class PurchaseReturnController extends ChangeNotifier{


  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;


   // ---------------- API GET ALL PURCHASE RETURN ----------------
  List<GetAllPurchaseReturn> _getAllPurchaseReturn = [];
  List<GetAllPurchaseReturn> get getAllPurchaseReturn => _getAllPurchaseReturn;

  // ---------------- PURCHASE RETURN LIST PAGINATION ----------------
  int _returnListPage = 1;
  int _returnListTotalPages = 1;
  int _returnListTotalCount = 0;
  bool _returnListHasNextPage = false;
  bool _isLoadingReturnList = false;
  bool _isSearchingReturnList = false;
  String _returnSearchQuery = '';

  int get returnListPage => _returnListPage;
  int get returnListTotalPages => _returnListTotalPages;
  int get returnListTotalCount => _returnListTotalCount;
  bool get returnListHasNextPage => _returnListHasNextPage;
  bool get isLoadingReturnList => _isLoadingReturnList;
  bool get isSearchingReturnList => _isSearchingReturnList;
  String get returnSearchQuery => _returnSearchQuery;

  // ---------------- FILTER STATE ----------------
  int? _filterVendorId;
  int? _filterBranchId;
  String? _filterReturnNumber;
  DateTime? _filterReturnDate;
  bool _isFilterActive = false;

  int? get filterVendorId => _filterVendorId;
  int? get filterBranchId => _filterBranchId;
  String? get filterReturnNumber => _filterReturnNumber;
  DateTime? get filterReturnDate => _filterReturnDate;
  bool get hasActiveFilters => _isFilterActive;

  /// Apply filters using server-side /api/PurchaseReturn/filter API
  Future<void> applyFilters({
    required BuildContext context,
    int? vendorId,
    int? branchId,
    String? returnNumber,
    DateTime? returnDate,
  }) async {
    if (OfflineManager.isOffline) return;
    _filterVendorId = vendorId;
    _filterBranchId = branchId;
    _filterReturnNumber = (returnNumber == null || returnNumber.trim().isEmpty)
        ? null
        : returnNumber.trim();
    _filterReturnDate = returnDate;
    _isFilterActive = true;

    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseReturn = [];
    _returnListPage = 1;
    _returnListHasNextPage = false;
    notifyListeners();

    try {
      final queryParams = <String, String>{};
      if (vendorId != null) queryParams['vendorId'] = vendorId.toString();
      if (branchId != null) queryParams['branchId'] = branchId.toString();
      if (_filterReturnNumber != null) queryParams['returnNumber'] = _filterReturnNumber!;
      if (returnDate != null) {
        queryParams['returnDate'] =
            '${returnDate.year}-${returnDate.month.toString().padLeft(2, '0')}-${returnDate.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = '1';
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/PurchaseReturn/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseReturnListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseReturn = paginatedResponse.data;
      _returnListPage = paginatedResponse.page;
      _returnListTotalPages = paginatedResponse.totalPages;
      _returnListTotalCount = paginatedResponse.totalCount;
      _returnListHasNextPage = paginatedResponse.hasNextPage;

      log('FilterPurchaseReturn count=${_getAllPurchaseReturn.length} / $_returnListTotalCount');
    } catch (e) {
      _errorMessage = e.toString();
      log('FilterPurchaseReturn error ---> $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more filtered purchase returns (next page)
  Future<void> loadMoreFilteredReturns({required BuildContext context}) async {
    if (OfflineManager.isOffline) return;
    if (_isLoadingReturnList || !_returnListHasNextPage) return;

    _isLoadingReturnList = true;
    notifyListeners();

    try {
      final nextPage = _returnListPage + 1;
      final queryParams = <String, String>{};
      if (_filterVendorId != null) queryParams['vendorId'] = _filterVendorId.toString();
      if (_filterBranchId != null) queryParams['branchId'] = _filterBranchId.toString();
      if (_filterReturnNumber != null) queryParams['returnNumber'] = _filterReturnNumber!;
      if (_filterReturnDate != null) {
        queryParams['returnDate'] =
            '${_filterReturnDate!.year}-${_filterReturnDate!.month.toString().padLeft(2, '0')}-${_filterReturnDate!.day.toString().padLeft(2, '0')}';
      }
      queryParams['page'] = nextPage.toString();
      queryParams['pageSize'] = '20';

      final queryString = queryParams.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '/api/PurchaseReturn/filter?$queryString',
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseReturnListResponse.fromJson(
        response is Map<String, dynamic>
            ? response
            : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseReturn.addAll(paginatedResponse.data);
      _returnListPage = paginatedResponse.page;
      _returnListTotalPages = paginatedResponse.totalPages;
      _returnListTotalCount = paginatedResponse.totalCount;
      _returnListHasNextPage = paginatedResponse.hasNextPage;

      log('LoadMoreFilterReturn page=$nextPage, total=${_getAllPurchaseReturn.length}');
    } catch (e) {
      log('LoadMoreFilterReturn error ---> $e');
    } finally {
      _isLoadingReturnList = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _filterVendorId = null;
    _filterBranchId = null;
    _filterReturnNumber = null;
    _filterReturnDate = null;
    _isFilterActive = false;
    notifyListeners();
  }

  void resetData() {
    _isLoading = false;
    _errorMessage = null;
    _getAllPurchaseReturn = [];
    _returnListPage = 1;
    _returnListTotalPages = 1;
    _returnListTotalCount = 0;
    _returnListHasNextPage = false;
    _isLoadingReturnList = false;
    _isSearchingReturnList = false;
    _returnSearchQuery = '';
    _filterVendorId = null;
    _filterBranchId = null;
    _filterReturnNumber = null;
    _filterReturnDate = null;
    _isFilterActive = false;
    _getPurchaseInfoByInvoiceNo = [];
    notifyListeners();
  }

  Future<void> fetchAllPurchaseReturn({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseReturn = [];
    _returnListPage = 1;
    _returnListHasNextPage = false;
    _isSearchingReturnList = false;
    _returnSearchQuery = '';
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.purchaseReturns).get();

        // Build lookup maps for vendors and branches
        final vendorDao = VendorDao(db);
        final storeDao = StoreDataDao(db);
        final itemDao = ItemDao(db);

        final allVendors = await vendorDao.getAll();
        final vendorMap = {for (final v in allVendors) v.id: v};

        final allBranches = await storeDao.getAllBranches();
        final branchMap = {for (final b in allBranches) b.id: b};

        final allItems = await itemDao.getAll();
        final itemMap = {for (final i in allItems) i.id: i};

        // Load purchase headers to get invoice number & date
        final allPurchaseHeaders = await db.select(db.purchaseHeaders).get();
        final purchaseHeaderMap = {for (final h in allPurchaseHeaders) h.purchaseId: h};

        // Load all purchase items to look up rate/tax per purchaseItemId
        final allPurchaseItems = await db.select(db.purchaseItems).get();
        final purchaseItemMap = {for (final pi in allPurchaseItems) pi.purchaseItemId: pi};

        // Load all return items grouped by purchaseReturnId
        final allReturnItems = await db.select(db.purchaseReturnItems).get();
        final itemsByReturnId = <int, List<PurchaseReturnItem>>{};
        for (final ri in allReturnItems) {
          final item = itemMap[ri.itemId];
          final purchaseItem = purchaseItemMap[ri.purchaseItemId];
          final rate = ri.rate != 0.0 ? ri.rate : (purchaseItem?.rate ?? 0.0);
          final taxPct = ri.taxPercent != 0.0 ? ri.taxPercent : (item?.tax ?? 0.0);
          final qty = ri.quantity;
          final discPct = ri.discountPercent;
          final taxInclusive = item?.purchaseInclusive ?? false;
          final double lineSubTotalVal, txAmtVal, lineTotalVal;
          if (taxInclusive) {
            // Rate includes tax: total = rate * qty - discount
            final grossInc = rate * qty;
            final discAmtInc = grossInc * (discPct / 100);
            lineTotalVal = grossInc - discAmtInc;
            lineSubTotalVal = taxPct > 0 ? lineTotalVal / (1 + taxPct / 100) : lineTotalVal;
            txAmtVal = lineTotalVal - lineSubTotalVal;
          } else {
            final grossExc = rate * qty;
            final discAmtExc = grossExc * (discPct / 100);
            lineSubTotalVal = grossExc - discAmtExc;
            txAmtVal = lineSubTotalVal * (taxPct / 100);
            lineTotalVal = lineSubTotalVal + txAmtVal;
          }
          final returnItem = PurchaseReturnItem(
            purchaseReturnItemId: ri.purchaseReturnItemId,
            purchaseItemId: ri.purchaseItemId,
            itemId: ri.itemId,
            itemName: item?.itemName,
            itemImageUrl: item?.imageUrl,
            itemCode: item?.itemCode,
            unit: item?.unit,
            purchasedQuantity: purchaseItem?.quantity,
            returnedQuantity: qty,
            rate: rate,
            taxPercent: taxPct,
            taxAmount: txAmtVal,
            purchaseTaxInclusive: taxInclusive,
            lineSubTotal: lineSubTotalVal,
            lineTotal: lineTotalVal,
            reason: ri.reason,
            variantId: ri.variantId,
            multiplier: ri.multiplier,
          );
          itemsByReturnId.putIfAbsent(ri.purchaseReturnId, () => []).add(returnItem);
        }

        _getAllPurchaseReturn = rows.map((r) {
          final vendor = vendorMap[r.vendorId];
          final branch = r.branchId != null ? branchMap[r.branchId] : null;
          final purchaseHeader = purchaseHeaderMap[r.purchaseId];
          final returnItems = itemsByReturnId[r.purchaseReturnId] ?? [];
          final totalItemsReturned = returnItems.length;
          final totalQuantityReturned = returnItems.fold<num>(0, (sum, i) => sum + (i.returnedQuantity ?? 0));
          return GetAllPurchaseReturn(
            purchaseReturnId: r.purchaseReturnId,
            branchId: r.branchId,
            branchName: branch?.branchName,
            purchaseId: r.purchaseId,
            purchaseInvoiceNumber: purchaseHeader?.invoiceNumber,
            purchaseInvoiceDate: purchaseHeader?.invoiceDate,
            returnNumber: r.returnNumber,
            returnDate: r.returnDate,
            vendorId: r.vendorId,
            vendorName: vendor?.vendorName,
            vendorCode: vendor?.vendorCode,
            vendorPhone: vendor?.mobileNumber,
            subTotal: r.subTotal,
            taxAmount: r.taxAmount,
            grandTotal: r.grandTotal,
            reason: r.reason,
            remarks: r.remarks,
            paymentType: r.paymentType,
            taxType: r.taxType,
            createdDate: r.createdDate,
            returnStatus: 'Completed',
            totalItemsReturned: totalItemsReturned,
            totalQuantityReturned: totalQuantityReturned,
            purchaseReturnItems: returnItems,
          );
        }).toList();
        _returnListTotalCount = _getAllPurchaseReturn.length;
        _returnListPage = 1;
        _returnListTotalPages = 1;
        _returnListHasNextPage = false;
        log("Offline fetchAllPurchaseReturn count ---> ${_getAllPurchaseReturn.length}");
        return;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/PurchaseReturn?page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseReturnListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseReturn = paginatedResponse.data;
      _returnListPage = paginatedResponse.page;
      _returnListTotalPages = paginatedResponse.totalPages;
      _returnListTotalCount = paginatedResponse.totalCount;
      _returnListHasNextPage = paginatedResponse.hasNextPage;

      log("PurchaseReturn count ---> ${_getAllPurchaseReturn.length} / $_returnListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("PurchaseReturn error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load more purchase returns (next page)
  Future<void> loadMorePurchaseReturns({required BuildContext context}) async {
    if (_isLoadingReturnList || !_returnListHasNextPage) return;

    // Delegate to filter-specific loader when filters are active
    if (_isFilterActive) {
      return loadMoreFilteredReturns(context: context);
    }

    _isLoadingReturnList = true;
    notifyListeners();

    try {
      final nextPage = _returnListPage + 1;
      final apiProvider = ApiProvider();

      final String url;
      if (_isSearchingReturnList && _returnSearchQuery.isNotEmpty) {
        url = "/api/PurchaseReturn/search?search=${Uri.encodeComponent(_returnSearchQuery)}&page=$nextPage&pageSize=20";
      } else {
        url = "/api/PurchaseReturn?page=$nextPage&pageSize=20";
      }

      final response = await apiProvider.get(url, requiresAuth: true);

      final paginatedResponse = PurchaseReturnListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseReturn.addAll(paginatedResponse.data);
      _returnListPage = paginatedResponse.page;
      _returnListTotalPages = paginatedResponse.totalPages;
      _returnListTotalCount = paginatedResponse.totalCount;
      _returnListHasNextPage = paginatedResponse.hasNextPage;

      log("LoadMore PurchaseReturn page=$nextPage, total=${_getAllPurchaseReturn.length}");
    } catch (e) {
      log("LoadMore PurchaseReturn error ---> $e");
    } finally {
      _isLoadingReturnList = false;
      notifyListeners();
    }
  }

  /// Search purchase returns using server-side search API
  Future<void> searchPurchaseReturns({
    required BuildContext context,
    required String query,
  }) async {
    if (OfflineManager.isOffline) return;
    _isSearchingReturnList = true;
    _returnSearchQuery = query;
    _isLoading = true;
    _errorMessage = null;
    _getAllPurchaseReturn = [];
    _returnListPage = 1;
    _returnListHasNextPage = false;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/PurchaseReturn/search?search=${Uri.encodeComponent(query)}&page=1&pageSize=20",
        requiresAuth: true,
      );

      final paginatedResponse = PurchaseReturnListResponse.fromJson(
        response is Map<String, dynamic> ? response : jsonDecode(jsonEncode(response)),
      );

      _getAllPurchaseReturn = paginatedResponse.data;
      _returnListPage = paginatedResponse.page;
      _returnListTotalPages = paginatedResponse.totalPages;
      _returnListTotalCount = paginatedResponse.totalCount;
      _returnListHasNextPage = paginatedResponse.hasNextPage;

      log("SearchPurchaseReturn query='$query' count=${_getAllPurchaseReturn.length} / $_returnListTotalCount");
    } catch (e) {
      _errorMessage = e.toString();
      log("SearchPurchaseReturn error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear purchase return search and reload all entries
  Future<void> clearPurchaseReturnSearch({required BuildContext context}) async {
    _isSearchingReturnList = false;
    _returnSearchQuery = '';
    await fetchAllPurchaseReturn(context: context);
  }


  // ---------------- API PURCHASE GET BY INVOICE NUMBER ----------------


  List<GetPurchaseInfoByInvoiceNo> _getPurchaseInfoByInvoiceNo = [];
  List<GetPurchaseInfoByInvoiceNo> get getPurchaseInfoByInvoiceNo => _getPurchaseInfoByInvoiceNo;

  Future<GetPurchaseInfoByInvoiceNo?> fetchPurchaseInfoByInvoiceNo({
    required BuildContext context,
    required String invoiceNo,
    bool showLoader = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getPurchaseInfoByInvoiceNo = [];
    if (showLoader) LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final headers = await (db.select(db.purchaseHeaders)
              ..where((t) => t.invoiceNumber.equals(invoiceNo)))
            .get();
        if (headers.isEmpty) {
          _errorMessage = 'Invoice not found';
          return null;
        }
        final h = headers.first;
        final items = await (db.select(db.purchaseItems)
              ..where((t) => t.purchaseId.equals(h.purchaseId)))
            .get();

        // Build item & variant lookup maps
        final allDbItems = await ItemDao(db).getAll();
        final allVariants = await db.select(db.itemVariants).get();
        final itemMap = {for (final i in allDbItems) i.id: i};
        final variantMap = {for (final v in allVariants) v.id: v.name};

        // Vendor & branch name lookups
        final vendors = await VendorDao(db).getAll();
        final branches = await StoreDataDao(db).getAllBranches();
        final vendorMap = {for (final v in vendors) v.id: v.vendorName};
        final branchMap = {for (final b in branches) b.id: b.branchName ?? ''};

        // Build returned qty per purchaseItemId from all existing purchase returns
        final allReturns = await db.select(db.purchaseReturns).get();
        final allReturnItems = await db.select(db.purchaseReturnItems).get();
        final returnHeaderIds = {for (final r in allReturns) r.purchaseReturnId: r.purchaseId};
        final Map<int, double> returnedQtyByPurchaseItem = {};
        for (final ri in allReturnItems) {
          final pid = returnHeaderIds[ri.purchaseReturnId];
          if (pid == h.purchaseId) {
            returnedQtyByPurchaseItem[ri.purchaseItemId] =
                (returnedQtyByPurchaseItem[ri.purchaseItemId] ?? 0) + ri.quantity;
          }
        }
        final totalReturnedQty = returnedQtyByPurchaseItem.values.fold<double>(0, (a, b) => a + b);

        final result = GetPurchaseInfoByInvoiceNo(
          purchaseId: h.purchaseId,
          branchId: h.branchId,
          branchName: h.branchId != null ? branchMap[h.branchId!] : null,
          vendorId: h.vendorId,
          vendorName: vendorMap[h.vendorId],
          invoiceNumber: h.invoiceNumber,
          invoiceDate: h.invoiceDate,
          subTotal: h.subTotal,
          taxAmount: h.taxAmount,
          discountAmount: h.discountAmount,
          grandTotal: h.grandTotal,
          paymentType: h.paymentType,
          taxType: h.taxType,
          remarks: h.remarks,
          createdDate: h.createdDate,
          returnedQuantityTotal: totalReturnedQty,
          purchaseItems: items.map((i) {
            final dbItem = itemMap[i.itemId];
            final returnedQty = returnedQtyByPurchaseItem[i.purchaseItemId] ?? 0.0;
            final availableQty = (i.quantity - returnedQty).clamp(0, i.quantity);
            return PurchaseItem(
              purchaseItemId: i.purchaseItemId,
              itemId: i.itemId,
              itemName: dbItem?.itemName,
              itemCode: dbItem?.itemCode,
              imageUrl: dbItem?.imageUrl,
              quantity: i.quantity,
              returnedQuantity: returnedQty,
              availableQuantity: availableQty,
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
              saleTaxInclusive: dbItem?.salesInclusive ?? i.saleTaxInclusive,
              purchaseTaxInclusive: dbItem?.purchaseInclusive ?? i.purchaseTaxInclusive,
              variantId: i.variantId,
              variantName: i.variantId != null ? variantMap[i.variantId] : null,
              multiplier: i.multiplier,
            );
          }).toList(),
        );
        _getPurchaseInfoByInvoiceNo = [result];
        log("Offline fetchPurchaseInfoByInvoiceNo invoice=$invoiceNo items=${items.length}");
        return result;
      }

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/Purchase/invoice/$invoiceNo",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      final result = getPurchaseInfoByInvoiceNoFromJson(jsonString);
      _getPurchaseInfoByInvoiceNo = [result];

      log("_getPurchaseInfoByInvoiceNo count ---> ${_getPurchaseInfoByInvoiceNo.length}");
      return result;
    } catch (e) {
      _errorMessage = e.toString();
      log("_getPurchaseInfoByInvoiceNo error ---> $_errorMessage");
      return null;
    } finally {
      _isLoading = false;
      if (showLoader) LoaderOverlay.hide();
      notifyListeners();
    }
  }


  // ---------------- API CREATE PURCHASE RETURN ----------------

  Future<bool> createPurchaseReturn({
    required BuildContext context,
    required PurchaseReturnRequestModel purchaseReturnData,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final existing = await db.select(db.purchaseReturns).get();
        final seq = (existing.length + 1).toString().padLeft(3, '0');
        final returnNumber = 'RET$seq';
        final now = DateTime.now();
        final returnDate = purchaseReturnData.returnDate != null
            ? DateTime.tryParse(purchaseReturnData.returnDate!) ?? now
            : now;
        final items = purchaseReturnData.purchaseReturnItems ?? [];

        // Look up original purchase items to get rate/tax data
        final allPurchaseItems = await db.select(db.purchaseItems).get();
        final purchaseItemById = {for (final pi in allPurchaseItems) pi.purchaseItemId: pi};
        final allDbItems = await db.select(db.items).get();
        final dbItemById = {for (final i in allDbItems) i.id: i};

        final returnId = await db.into(db.purchaseReturns).insert(
              PurchaseReturnsCompanion(
                purchaseId: Value(purchaseReturnData.purchaseId ?? 0),
                branchId: Value(purchaseReturnData.branchId ?? 0),
                returnNumber: Value(returnNumber),
                returnDate: Value(returnDate),
                vendorId: Value(purchaseReturnData.vendorId ?? 0),
                subTotal: Value((purchaseReturnData.subTotal ?? 0).toDouble()),
                taxAmount: Value((purchaseReturnData.taxAmount ?? 0).toDouble()),
                grandTotal: Value((purchaseReturnData.grandTotal ?? 0).toDouble()),
                reason: Value(purchaseReturnData.reason),
                remarks: Value(purchaseReturnData.remarks),
                paymentType: Value(purchaseReturnData.paymentType ?? 'Cash'),
                taxType: Value(purchaseReturnData.taxType ?? 'GST'),
                createdDate: Value(now),
              ),
            );
        // Insert return items with rate/tax looked up from original purchase items
        final returnItemCompanions = items.map((item) {
          final qty = (item.quantity ?? 0).toDouble();
          final purchaseItem = purchaseItemById[item.purchaseItemId ?? 0];
          final dbItem = dbItemById[item.itemId ?? 0];
          final rate = purchaseItem?.rate ?? 0.0;
          final taxPct = dbItem?.tax ?? purchaseItem?.taxPercent ?? 0.0;
          final discPct = purchaseItem?.discountPercent ?? 0.0;
          final taxInclusive = dbItem?.purchaseInclusive ?? false;
          final double lineSubTotal, txAmt, lineTotal;
          if (taxInclusive) {
            // Rate already includes tax
            final grossInc = rate * qty;
            final discAmtInc = grossInc * (discPct / 100);
            lineTotal = grossInc - discAmtInc;
            lineSubTotal = taxPct > 0 ? lineTotal / (1 + taxPct / 100) : lineTotal;
            txAmt = lineTotal - lineSubTotal;
          } else {
            final grossExc = rate * qty;
            final discAmtExc = grossExc * (discPct / 100);
            lineSubTotal = grossExc - discAmtExc;
            txAmt = lineSubTotal * (taxPct / 100);
            lineTotal = lineSubTotal + txAmt;
          }
          return PurchaseReturnItemsCompanion(
            purchaseReturnId: Value(returnId),
            purchaseItemId: Value(item.purchaseItemId ?? 0),
            itemId: Value(item.itemId ?? 0),
            quantity: Value(qty),
            rate: Value(rate),
            taxPercent: Value(taxPct),
            taxAmount: Value(txAmt),
            discountPercent: Value(discPct),
            discountAmount: Value((rate * qty) * (discPct / 100)),
            lineTotal: Value(lineTotal),
            reason: Value(item.reason),
          );
        }).toList();
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.purchaseReturnItems, returnItemCompanions);
        });
        // Update item stock: deduct returned quantities from Items table
        for (final item in items) {
          final itemId = item.itemId ?? 0;
          final qty = (item.quantity ?? 0).toDouble();
          final itemRow = await (db.select(db.items)
                ..where((t) => t.id.equals(itemId)))
              .getSingleOrNull();
          if (itemRow != null) {
            await (db.update(db.items)..where((t) => t.id.equals(itemId)))
                .write(ItemsCompanion(stock: Value(itemRow.stock - qty)));
          }
        }
        // Create journal entries for the purchase return
        // Debit: Cash/Vendor ledger (money/credit coming back), Credit: Purchase Return ledger
        final branchId = purchaseReturnData.branchId ?? 0;
        final grandTotal = (purchaseReturnData.grandTotal ?? 0).toDouble();
        final paymentType = purchaseReturnData.paymentType ?? 'Cash';

        final purchaseReturnLedger = await (db.select(db.ledgers)
          ..where((l) => l.title.equals('Purchase Return'))
          ..where((l) => l.branchId.equals(branchId))
          ..limit(1))
          .getSingleOrNull();

        if (purchaseReturnLedger != null) {
          final journalId = await db.into(db.journalEntries).insert(
            JournalEntriesCompanion(
              storeId: Value(purchaseReturnData.branchId != null
                  ? (await StoreDataDao(db).getAllBranches())
                      .where((b) => b.id == branchId)
                      .map((b) => b.storeId)
                      .firstOrNull
                  : null),
              branchId: Value(branchId),
              voucherNo: Value(returnNumber),
              voucherDate: Value(returnDate),
              description: Value('Purchase Return - $returnNumber'),
              referenceType: Value('PurchaseReturn'),
              referenceId: Value(returnId),
              createdDate: Value(now),
            ),
          );

          // Credit: Purchase Return ledger
          await db.into(db.journalEntryDetails).insert(
            JournalEntryDetailsCompanion(
              journalEntryId: Value(journalId),
              ledgerId: Value(purchaseReturnLedger.id),
              debitAmount: const Value(0),
              creditAmount: Value(grandTotal),
              narration: Value('Purchase Return $returnNumber'),
            ),
          );

          // Debit: Vendor ledger (for credit refund) or Cash ledger (for cash refund)
          if (paymentType == 'Credit') {
            final vendorId = purchaseReturnData.vendorId ?? 0;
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
                  debitAmount: Value(grandTotal),
                  creditAmount: const Value(0),
                  narration: Value('Purchase Return $returnNumber'),
                ),
              );
            } else {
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
                    debitAmount: Value(grandTotal),
                    creditAmount: const Value(0),
                    narration: Value('Purchase Return $returnNumber'),
                  ),
                );
              }
            }
          } else {
            // Cash refund → debit Cash ledger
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
                  debitAmount: Value(grandTotal),
                  creditAmount: const Value(0),
                  narration: Value('Purchase Return $returnNumber'),
                ),
              );
            }
          }
        }

        NotifySnackBar.show(
          "Purchase return created successfully",
          SnackBarType.Success,
        );
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseReturn(context: context);
        log("Offline purchase return created id=$returnId returnNumber=$returnNumber");
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline purchase return creation error ---> $_errorMessage");
        NotifySnackBar.show(
          "Failed to create purchase return: $_errorMessage",
          SnackBarType.Fail,
        );
        return false;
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
      final response = await apiProvider.post(
        "/api/PurchaseReturn",
        body: purchaseReturnData.toJson(),
        requiresAuth: true,
      );

      log("Purchase return created response ---> ${jsonEncode(response)}");

      // Check for error response (API returns {message: "..."} on 400 errors)
      if (response == null) {
        NotifySnackBar.show(
          "Failed to create purchase return: No response from server",
          SnackBarType.Fail,
        );
        return false;
      }

      if (response is Map && response.containsKey('message') && !response.containsKey('id')) {
        final errorMsg = response['message'] ?? 'Unknown error';
        NotifySnackBar.show(
          "$errorMsg",
          SnackBarType.Fail,
        );
        return false;
      }

      NotifySnackBar.show(
        "Purchase return created successfully",
        SnackBarType.Success,
      );

      // Refresh the list
      // ignore: use_build_context_synchronously
      await fetchAllPurchaseReturn(context: context);
      
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Purchase return creation error ---> $_errorMessage");
      
      NotifySnackBar.show(
        "Failed to create purchase return: $_errorMessage",
        SnackBarType.Fail,
      );
      
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }


// POST ADD RETURN PURCHASE ORDER
  Future<void> addReturnPurchaseOrder({
    required BuildContext context,
    required int branchId,
    required int vendorId,
    required DateTime returnDate,
    required String remarks,
    required List<Map<String, dynamic>> purchaseReturnItems,
  }) async {
    if (OfflineManager.isOffline) {
      _isLoading = true;
      _errorMessage = null;
      LoaderOverlay.show(context);
      notifyListeners();
      try {
        final db = AppDatabase.instance;
        final existing = await db.select(db.purchaseReturns).get();
        final seq = (existing.length + 1).toString().padLeft(3, '0');
        final returnNumber = 'RET$seq';
        final now = DateTime.now();
        double subTotal = 0, taxAmount = 0, grandTotal = 0;
        for (final item in purchaseReturnItems) {
          final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
          final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
          final discPct = (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
          final taxPct = (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
          final gross = rate * qty;
          final discAmt = gross * (discPct / 100);
          final taxable = gross - discAmt;
          final txAmt = taxable * (taxPct / 100);
          subTotal += taxable;
          taxAmount += txAmt;
          grandTotal += taxable + txAmt;
        }
        final returnId = await db.into(db.purchaseReturns).insert(
              PurchaseReturnsCompanion(
                purchaseId: const Value(0),
                branchId: Value(branchId),
                returnNumber: Value(returnNumber),
                returnDate: Value(returnDate),
                vendorId: Value(vendorId),
                subTotal: Value(subTotal),
                taxAmount: Value(taxAmount),
                grandTotal: Value(grandTotal),
                remarks: Value(remarks.isEmpty ? null : remarks),
                createdDate: Value(now),
              ),
            );
        final returnItemCompanions = purchaseReturnItems.map((item) {
          final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
          final rate = (item['rate'] as num?)?.toDouble() ?? 0.0;
          final discPct = (item['discountPercent'] as num?)?.toDouble() ?? 0.0;
          final taxPct = (item['taxPercent'] as num?)?.toDouble() ?? 0.0;
          final gross = rate * qty;
          final discAmt = gross * (discPct / 100);
          final taxable = gross - discAmt;
          final txAmt = taxable * (taxPct / 100);
          return PurchaseReturnItemsCompanion(
            purchaseReturnId: Value(returnId),
            purchaseItemId: Value((item['purchaseItemId'] as num?)?.toInt() ?? 0),
            itemId: Value((item['itemId'] as num).toInt()),
            quantity: Value(qty),
            rate: Value(rate),
            taxPercent: Value(taxPct),
            taxAmount: Value(txAmt),
            discountPercent: Value(discPct),
            discountAmount: Value(discAmt),
            lineTotal: Value(taxable + txAmt),
            reason: Value(item['reason'] as String?),
            variantId: Value(item['variantId'] as int?),
            multiplier: Value((item['multiplier'] as num?)?.toDouble() ?? 1.0),
          );
        }).toList();
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.purchaseReturnItems, returnItemCompanions);
        });
        // Update item stock: deduct returned quantities from Items table
        for (final item in purchaseReturnItems) {
          final itemId = (item['itemId'] as num).toInt();
          final qty = (item['quantity'] as num?)?.toDouble() ?? 0.0;
          final itemRow = await (db.select(db.items)
                ..where((t) => t.id.equals(itemId)))
              .getSingleOrNull();
          if (itemRow != null) {
            await (db.update(db.items)..where((t) => t.id.equals(itemId)))
                .write(ItemsCompanion(stock: Value(itemRow.stock - qty)));
          }
        }
        // ignore: use_build_context_synchronously
        await fetchAllPurchaseReturn(context: context);
        log("Offline addReturnPurchaseOrder created id=$returnId returnNumber=$returnNumber");
      } catch (e) {
        _errorMessage = e.toString();
        log("Offline addReturnPurchaseOrder error ---> $_errorMessage");
      } finally {
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
      }
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/PurchaseReturn",
        body: {
          "branchId": branchId,
          "vendorId": vendorId,
          "returnDate": returnDate.toIso8601String(),
          "remarks": remarks,
          "purchaseReturnItems": purchaseReturnItems,
        },
        requiresAuth: true,
      );

      log("Purchase Return entry created response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllPurchaseReturn(context: context);
    } catch (e) {
      _errorMessage = e.toString();
      log("Purchase Return entry error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  
}