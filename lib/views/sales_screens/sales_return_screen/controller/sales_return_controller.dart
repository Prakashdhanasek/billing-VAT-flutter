import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/sales_return_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/model/request_model/sales_request_model/sales_return_request_model.dart'
    hide Items;
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllCustomer_model.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/GetAllProduct_model.dart';
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/get_all_pos_sales_return_model.dart'
    hide SalesReturnItem;
import 'package:accounting_flutter/views/sales_screens/sales_return_screen/model/get_all_pos_sales_return_model.dart'
    as sr_model;
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';

class SalesReturnController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isDetailLoading = false;
  bool get isDetailLoading => _isDetailLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  //---------api get-----------

  List<GetAllPosSalesReturn> _getAllPosSalesReturn = [];
  List<GetAllPosSalesReturn> get getAllPosSalesReturn => _getAllPosSalesReturn;

  // Search functionality
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<GetAllPosSalesReturn> _filteredPosSalesReturn = [];
  List<GetAllPosSalesReturn> get filteredPosSalesReturn {
    // If filters are active, use filtered results (even if empty)
    // If no filters are active, use all results
    var results = hasActiveFilters ? _filteredPosSalesReturn : _getAllPosSalesReturn;
    
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final lowerQuery = _searchQuery.toLowerCase();
      results = results.where((salesReturn) {
        final returnNumber = salesReturn.returnNumber?.toLowerCase() ?? '';
        final customerName = salesReturn.customerName?.toLowerCase() ?? '';
        final billNo = salesReturn.billNo?.toLowerCase() ?? '';
        return returnNumber.contains(lowerQuery) ||
               customerName.contains(lowerQuery) ||
               billNo.contains(lowerQuery);
      }).toList();
    }
    
    return results;
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Track current filters
  String? _currentCustomerName;
  String? _currentReturnNumber;
  String? _currentFromDate;
  String? _currentToDate;
  String? _currentRefundMethod;
  int? _currentBranchId;

  bool get hasActiveFilters => 
      (_currentCustomerName != null && _currentCustomerName!.isNotEmpty) ||
      (_currentReturnNumber != null && _currentReturnNumber!.isNotEmpty) ||
      (_currentFromDate != null && _currentFromDate!.isNotEmpty) ||
      (_currentToDate != null && _currentToDate!.isNotEmpty) ||
      (_currentRefundMethod != null && _currentRefundMethod != 'All Methods') ||
      _currentBranchId != null;

  GetAllPosSalesReturn? _salesReturnDetail;
  GetAllPosSalesReturn? get salesReturnDetail => _salesReturnDetail;

  void resetData() {
    _isLoading = false;
    _isDetailLoading = false;
    _errorMessage = null;
    _getAllPosSalesReturn = [];
    _searchQuery = '';
    _filteredPosSalesReturn = [];
    _currentCustomerName = null;
    _currentReturnNumber = null;
    _currentFromDate = null;
    _currentToDate = null;
    _currentRefundMethod = null;
    _currentBranchId = null;
    _salesReturnDetail = null;
    notifyListeners();
  }

  Future<void> fetchAllPosSalesReturn({
    required BuildContext context,
    String? customerName,
    String? returnNumber,
    String? fromDate,
    String? toDate,
    String? refundMethod,
    int? branchId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllPosSalesReturn = [];
    _filteredPosSalesReturn = [];
    
    // Store current filters
    _currentCustomerName = customerName;
    _currentReturnNumber = returnNumber;
    _currentFromDate = fromDate;
    _currentToDate = toDate;
    _currentRefundMethod = refundMethod;
    _currentBranchId = branchId;
    
    if (!OfflineManager.isOffline) {
      LoaderOverlay.show(context);
    }
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        await _fetchSalesReturnsOffline();
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/SalesReturn",
          requiresAuth: true,
        );

        final jsonString = jsonEncode(response);
        _getAllPosSalesReturn = getAllPosSalesReturnFromJson(jsonString);
      }

      // Apply filters if any are provided
      _applyFilters(
        customerName: customerName,
        returnNumber: returnNumber,
        fromDate: fromDate,
        toDate: toDate,
        refundMethod: refundMethod,
        branchId: branchId,
      );

      log("fetchAllPosSalesReturn count ---> ${_getAllPosSalesReturn.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchAllPosSalesReturn error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      if (!OfflineManager.isOffline) {
        LoaderOverlay.hide();
      }
      notifyListeners();
    }
  }

  Future<void> _fetchSalesReturnsOffline() async {
    final db = AppDatabase.instance;
    final headerDao = SalesReturnHeaderDao(db);
    final itemDao = SalesReturnItemDao(db);
    final driftItemDao = ItemDao(db);

    final headers = await headerDao.getAll();
    final List<GetAllPosSalesReturn> results = [];

    for (final h in headers) {
      final items = await itemDao.getByHeader(h.id);
      // Resolve item names from local Items table
      final returnItems = <sr_model.SalesReturnItem>[];
      for (final ri in items) {
        String? itemName;
        try {
          final item = await driftItemDao.getById(ri.itemId);
          itemName = item.itemName;
        } catch (_) {}

        String? variantName;
        if (ri.variantId != null) {
          try {
            final variantDao = ItemVariantDao(db);
            final variants = await variantDao.getByItem(ri.itemId);
            final match = variants.where((v) => v.id == ri.variantId);
            if (match.isNotEmpty) variantName = match.first.name;
          } catch (_) {}
        }

        returnItems.add(sr_model.SalesReturnItem(
          id: ri.id,
          itemId: ri.itemId,
          itemName: itemName,
          variantId: ri.variantId,
          variantName: variantName,
          multiplier: ri.multiplier,
          quantity: ri.quantity,
          rate: ri.rate,
          tax: ri.tax,
          amount: ri.amount,
          reason: ri.reason,
          remarks: ri.remarks,
        ));
      }

      // Map refundMethod enum index to API int value (1=CashRefund, 2=BankTransfer, 3=CreditNote, 4=UpiRefund)
      final refundMethodValue = h.refundMethod.index;

      results.add(GetAllPosSalesReturn(
        id: h.id,
        returnNumber: h.returnNumber,
        returnDate: h.returnDate,
        customerId: h.customerId,
        customerName: h.customerName,
        billNo: h.billNo,
        branchId: h.branchId,
        refundMethod: refundMethodValue,
        totalAmount: h.totalAmount,
        tax: h.cgstAmount + h.sgstAmount,
        subtotal: h.taxableAmount,
        discount: h.discount,
        taxType: h.taxType,
        cgstAmount: h.cgstAmount,
        sgstAmount: h.sgstAmount,
        igstAmount: h.igstAmount,
        items: returnItems,
        createdAt: h.createdAt,
        updatedAt: h.updatedAt,
      ));
    }

    _getAllPosSalesReturn = results;
  }

  void _applyFilters({
    String? customerName,
    String? returnNumber,
    String? fromDate,
    String? toDate,
    String? refundMethod,
    int? branchId,
  }) {
    // If no filters are applied, clear filtered list
    if ((customerName == null || customerName.isEmpty) &&
        (returnNumber == null || returnNumber.isEmpty) &&
        (fromDate == null || fromDate.isEmpty) &&
        (toDate == null || toDate.isEmpty) &&
        (refundMethod == null || refundMethod == 'All Methods') &&
        branchId == null) {
      _filteredPosSalesReturn = [];
      return;
    }

    _filteredPosSalesReturn = _getAllPosSalesReturn.where((salesReturn) {
      // Customer name filter
      if (customerName != null && customerName.isNotEmpty) {
        final customer = salesReturn.customerName ?? 'Walk In Customer';
        if (!customer.toLowerCase().contains(customerName.toLowerCase())) {
          return false;
        }
      }

      // Return number filter
      if (returnNumber != null && returnNumber.isNotEmpty) {
        final returnNum = salesReturn.returnNumber ?? '';
        if (!returnNum.toLowerCase().contains(returnNumber.toLowerCase())) {
          return false;
        }
      }

      // Date range filter
      if ((fromDate != null && fromDate.isNotEmpty) || 
          (toDate != null && toDate.isNotEmpty)) {
        final returnDate = salesReturn.returnDate;
        if (returnDate != null) {
          if (fromDate != null && fromDate.isNotEmpty) {
            final from = _parseDate(fromDate);
            if (from != null && returnDate.isBefore(from)) {
              return false;
            }
          }
          if (toDate != null && toDate.isNotEmpty) {
            final to = _parseDate(toDate);
            if (to != null && returnDate.isAfter(to.add(Duration(days: 1)))) {
              return false;
            }
          }
        }
      }

      // Refund method filter
      if (refundMethod != null && refundMethod != 'All Methods') {
        final methodMap = {
          'CashRefund': 1,
          'BankTransfer': 2,
          'CreditNote': 3,
        };
        final methodValue = methodMap[refundMethod];
        if (methodValue != null && salesReturn.refundMethod != methodValue) {
          return false;
        }
      }

      // Branch filter
      if (branchId != null) {
        if (salesReturn.branchId != branchId) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  DateTime? _parseDate(String dateStr) {
    try {
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // year
          int.parse(parts[1]), // month
          int.parse(parts[0]), // day
        );
      }
    } catch (e) {
      log("Error parsing date: $dateStr - $e");
    }
    return null;
  }

  void clearFilters(BuildContext context) {
    _currentCustomerName = null;
    _currentReturnNumber = null;
    _currentFromDate = null;
    _currentToDate = null;
    _currentBranchId = null;
    _currentRefundMethod = null;
    _filteredPosSalesReturn = [];
    fetchAllPosSalesReturn(context: context);
  }

  Future<void> fetchSalesReturnDetail({
    required BuildContext context,
    required int id,
  }) async {
    _isDetailLoading = true;
    _errorMessage = null;
    _salesReturnDetail = null;
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        // Find from already-loaded list first
        _salesReturnDetail = _getAllPosSalesReturn.where((r) => r.id == id).firstOrNull;
        if (_salesReturnDetail == null) {
          // Fall back to DB query
          final db = AppDatabase.instance;
          final headerDao = SalesReturnHeaderDao(db);
          final itemDaoReturn = SalesReturnItemDao(db);
          final driftItemDao = ItemDao(db);

          final h = await headerDao.getById(id);
          final items = await itemDaoReturn.getByHeader(h.id);
          final returnItems = <sr_model.SalesReturnItem>[];
          for (final ri in items) {
            String? itemName;
            try {
              final item = await driftItemDao.getById(ri.itemId);
              itemName = item.itemName;
            } catch (_) {}

            returnItems.add(sr_model.SalesReturnItem(
              id: ri.id,
              itemId: ri.itemId,
              itemName: itemName,
              variantId: ri.variantId,
              quantity: ri.quantity,
              rate: ri.rate,
              tax: ri.tax,
              amount: ri.amount,
              reason: ri.reason,
              remarks: ri.remarks,
            ));
          }

          _salesReturnDetail = GetAllPosSalesReturn(
            id: h.id,
            returnNumber: h.returnNumber,
            returnDate: h.returnDate,
            customerId: h.customerId,
            customerName: h.customerName,
            billNo: h.billNo,
            branchId: h.branchId,
            refundMethod: h.refundMethod.index,
            totalAmount: h.totalAmount,
            tax: h.cgstAmount + h.sgstAmount,
            subtotal: h.taxableAmount,
            discount: h.discount,
            taxType: h.taxType,
            cgstAmount: h.cgstAmount,
            sgstAmount: h.sgstAmount,
            igstAmount: h.igstAmount,
            items: returnItems,
            createdAt: h.createdAt,
            updatedAt: h.updatedAt,
          );
        }
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/SalesReturn/$id",
          requiresAuth: true,
        );

        _salesReturnDetail = GetAllPosSalesReturn.fromJson(response);
      }

      log("fetchSalesReturnDetail success ---> ${_salesReturnDetail?.returnNumber}");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchSalesReturnDetail error ---> $_errorMessage");
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  //-------create sales return ------

  Future<bool> createSalesReturn({
    required BuildContext context,
    required SalesReturnRequestModel salesReturnData,
  }) async {
    if (OfflineManager.isOffline) {
      return _createSalesReturnOffline(context: context, salesReturnData: salesReturnData);
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        ApiEndpoint.createSalesReturn,
        body: salesReturnData.toJson(),
        requiresAuth: true,
      );

      log("Sales return created response ---> ${jsonEncode(response)}");

      // Check for error response (API returns {message: "..."} on 400 errors)
      if (response == null) {
        NotifySnackBar.show(
          "Failed to create sales return: No response from server",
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
        "Sales return created successfully",
        SnackBarType.Success,
      );

      // Refresh the list
      // ignore: use_build_context_synchronously
      await fetchAllPosSalesReturn(context: context);
      
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Sales return creation error ---> $_errorMessage");
      
      NotifySnackBar.show(
        "Failed to create sales return: $_errorMessage",
        SnackBarType.Fail,
      );
      
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<bool> _createSalesReturnOffline({
    required BuildContext context,
    required SalesReturnRequestModel salesReturnData,
  }) async {
    try {
      LoaderOverlay.show(context);
      final db = AppDatabase.instance;
      final headerDao = SalesReturnHeaderDao(db);
      final itemDaoReturn = SalesReturnItemDao(db);

      final branchIdStr = await SecureStorage.getBranchId();
      final branchId = int.tryParse(branchIdStr ?? '');

      // Generate a local return number (RET001, RET002, ...)
      final now = DateTime.now();
      final existing = await headerDao.getAll();
      int maxSeq = 0;
      for (final h in existing) {
        final rn = h.returnNumber;
        if (rn.startsWith('RET')) {
          final num = int.tryParse(rn.substring(3));
          if (num != null && num > maxSeq) maxSeq = num;
        }
      }
      final returnNumber = 'RET${(maxSeq + 1).toString().padLeft(3, '0')}';

      // Resolve customer from the invoice's billNo
      int? customerId;
      String? customerName;
      if (salesReturnData.billNo != null) {
        try {
          final salesHeaders = await (db.select(db.salesHeaders)
                ..where((t) => t.billNo.equals(salesReturnData.billNo!)))
              .get();
          if (salesHeaders.isNotEmpty) {
            customerId = salesHeaders.first.customerId;
            // Resolve customer name
            if (customerId != null) {
              try {
                final customers = await (db.select(db.customers)
                      ..where((t) => t.id.equals(customerId!)))
                    .get();
                if (customers.isNotEmpty) customerName = customers.first.name;
              } catch (_) {}
            }
          }
        } catch (_) {}
      }

      // Calculate totals
      double totalAmount = 0;
      double totalTax = 0;
      for (final item in salesReturnData.items ?? []) {
        final qty = item.quantity ?? 0;
        final rate = item.rate ?? 0;
        final tax = item.tax ?? 0;
        totalAmount += (rate * qty) + (tax * qty);
        totalTax += tax * qty;
      }

      // Map refund method int to enum
      final refundMethodEnum = RefundMethod.values.elementAtOrNull(
        salesReturnData.refundMethod ?? 0,
      ) ?? RefundMethod.cashRefund;

      // Insert header
      final headerId = await headerDao.insertHeader(SalesReturnHeadersCompanion(
        returnNumber: Value(returnNumber),
        returnDate: Value(now),
        customerId: Value(customerId),
        customerName: Value(customerName),
        billNo: Value(salesReturnData.billNo),
        branchId: Value(branchId),
        refundMethod: Value(refundMethodEnum),
        totalAmount: Value(totalAmount),
        taxableAmount: Value(totalAmount - totalTax),
        cgstAmount: Value(totalTax / 2),
        sgstAmount: Value(totalTax / 2),
        igstAmount: const Value(0),
        discount: const Value(0),
        roundOff: const Value(0),
        createdAt: Value(now),
        updatedAt: Value(now),
      ));

      // Insert items
      for (final item in salesReturnData.items ?? []) {
        final qty = (item.quantity ?? 0).toDouble();
        final rate = (item.rate ?? 0).toDouble();
        final tax = (item.tax ?? 0).toDouble();
        await itemDaoReturn.insertItem(SalesReturnItemsCompanion(
          salesReturnHeaderId: Value(headerId),
          itemId: Value(item.itemId ?? 0),
          quantity: Value(qty),
          rate: Value(rate),
          tax: Value(tax * qty),
          amount: Value((rate + tax) * qty),
          reason: Value(item.reason),
          remarks: Value(item.remarks),
          variantId: Value(item.variantId),
        ));
      }

      // Restore stock for returned items
      final itemDao = ItemDao(db);
      for (final item in salesReturnData.items ?? []) {
        if (item.itemId != null) {
          try {
            final existing = await itemDao.getById(item.itemId!);
            final returnedQty = (item.quantity ?? 0).toDouble();
            await (db.update(db.items)..where((t) => t.id.equals(item.itemId!)))
                .write(ItemsCompanion(stock: Value(existing.stock + returnedQty)));
          } catch (_) {}
        }
      }

      // Create journal entries for the sales return ledger
      final storeIdStr = await SecureStorage.getStoreId();
      final storeId = int.tryParse(storeIdStr ?? '');

      final salesReturnLedger = await (db.select(db.ledgers)
        ..where((l) => l.title.equals('Sales Return'))
        ..where((l) => l.branchId.equals(branchId ?? 0))
        ..limit(1))
        .getSingleOrNull();

      if (salesReturnLedger != null) {
        final journalId = await db.into(db.journalEntries).insert(
          JournalEntriesCompanion(
            storeId: Value(storeId),
            branchId: Value(branchId),
            voucherNo: Value(returnNumber),
            voucherDate: Value(now),
            description: Value('Sales Return - $returnNumber'),
            referenceType: const Value('SalesReturn'),
            referenceId: Value(headerId),
            createdDate: Value(now),
          ),
        );

        // Debit: Sales Return ledger (contra-revenue)
        await db.into(db.journalEntryDetails).insert(
          JournalEntryDetailsCompanion(
            journalEntryId: Value(journalId),
            ledgerId: Value(salesReturnLedger.id),
            debitAmount: Value(totalAmount),
            creditAmount: const Value(0),
            narration: Value('Sales Return $returnNumber'),
          ),
        );

        // Credit: Cash or Customer ledger (refund)
        if (refundMethodEnum == RefundMethod.creditNote &&
            customerId != null &&
            customerId > 0) {
          final customerRow = await (db.select(db.customers)
            ..where((c) => c.id.equals(customerId!)))
            .getSingleOrNull();
          final customerLedgerId = customerRow?.ledgerId;
          if (customerLedgerId != null) {
            await db.into(db.journalEntryDetails).insert(
              JournalEntryDetailsCompanion(
                journalEntryId: Value(journalId),
                ledgerId: Value(customerLedgerId),
                debitAmount: const Value(0),
                creditAmount: Value(totalAmount),
                narration: Value('Sales Return $returnNumber'),
              ),
            );
          }
        } else {
          final cashLedger = await (db.select(db.ledgers)
            ..where((l) => l.title.equals('Cash'))
            ..where((l) => l.branchId.equals(branchId ?? 0))
            ..limit(1))
            .getSingleOrNull();
          if (cashLedger != null) {
            await db.into(db.journalEntryDetails).insert(
              JournalEntryDetailsCompanion(
                journalEntryId: Value(journalId),
                ledgerId: Value(cashLedger.id),
                debitAmount: const Value(0),
                creditAmount: Value(totalAmount),
                narration: Value('Sales Return $returnNumber'),
              ),
            );
          }
        }
      }

      // Update invoice status (partiallyReturned / fullyReturned)
      if (salesReturnData.billNo != null) {
        try {
          final invoiceRow = await (db.select(db.salesHeaders)
            ..where((s) => s.billNo.equals(salesReturnData.billNo!)))
            .getSingleOrNull()
            ?? await (db.select(db.salesHeaders)
              ..where((s) => s.invoiceNumber.equals(salesReturnData.billNo!)))
            .getSingleOrNull();

          if (invoiceRow != null) {
            final invoiceItems = await (db.select(db.salesItems)
              ..where((si) => si.salesHeaderId.equals(invoiceRow.id)))
              .get();

            // Aggregate all returned quantities for this bill
            final billNo = invoiceRow.billNo ?? invoiceRow.invoiceNumber;
            final allReturnHeaders = await (db.select(db.salesReturnHeaders)
              ..where((h) => h.billNo.equals(billNo!)))
              .get();
            final returnedQtyMap = <String, double>{};
            for (final rh in allReturnHeaders) {
              final ris = await (db.select(db.salesReturnItems)
                ..where((ri) => ri.salesReturnHeaderId.equals(rh.id)))
                .get();
              for (final ri in ris) {
                final key = '${ri.itemId}_${ri.variantId ?? 0}';
                returnedQtyMap[key] = (returnedQtyMap[key] ?? 0) + ri.quantity;
              }
            }

            bool allFullyReturned = true;
            bool anyReturned = false;
            for (final si in invoiceItems) {
              final key = '${si.itemId}_${si.variantId ?? 0}';
              final returned = returnedQtyMap[key] ?? 0;
              if (returned > 0) anyReturned = true;
              if (returned < si.quantity) allFullyReturned = false;
            }

            final newStatus = allFullyReturned
                ? InvoiceStatus.fullyReturned
                : anyReturned
                    ? InvoiceStatus.partiallyReturned
                    : InvoiceStatus.active;

            await (db.update(db.salesHeaders)
              ..where((s) => s.id.equals(invoiceRow.id)))
              .write(SalesHeadersCompanion(status: Value(newStatus)));
          }
        } catch (_) {}
      }

      // Queue in PendingSalesReturns for sync
      final jsonPayload = jsonEncode(salesReturnData.toJson());
      await db.into(db.pendingSalesReturns).insert(PendingSalesReturnsCompanion(
        localHeaderId: Value(headerId),
        jsonPayload: Value(jsonPayload),
        createdAt: Value(now),
      ));

      NotifySnackBar.show('Sales return saved locally', SnackBarType.Success);
      // ignore: use_build_context_synchronously
      await fetchAllPosSalesReturn(context: context);
      return true;
    } catch (e) {
      log('Offline createSalesReturn error: $e');
      NotifySnackBar.show('Error saving sales return: $e', SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  //-------add salereturn (deprecated) ------

  Future<void> addSalereturn({
    required BuildContext context,
    required String returnNumber,
    required String returnDate,
    required int customerId,
    required int itemId,
    required int quantity,
    required String reason,
    required String remarks,
  }) async {
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        "/api/SalesReturn",
        body: {
          "returnNumber": returnNumber,
          "returnDate": returnDate,
          "customerId": customerId,
          "itemId": itemId,
          "quantity": quantity,
          "reason": reason,
          "remarks": remarks,
        },
        requiresAuth: true,
      );

      log("salereturn created response ---> ${jsonEncode(response)}");

      // ignore: use_build_context_synchronously
      await fetchAllPosSalesReturn(context: context);
    } catch (e) {
      _errorMessage = e.toString();
      log("salereturn add error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ------------------- DELETE -------------------
  Future<bool> deleteSalesReturn({
    required BuildContext context,
    required int id,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final headerDao = SalesReturnHeaderDao(db);
        final itemDaoReturn = SalesReturnItemDao(db);
        await itemDaoReturn.deleteByHeader(id);
        await headerDao.deleteHeader(id);
      } else {
        final apiProvider = ApiProvider();
        await apiProvider.delete("/api/SalesReturn/$id", requiresAuth: true);
      }

      // ignore: use_build_context_synchronously
      await fetchAllPosSalesReturn(context: context);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("SalesReturn delete error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //---------api get  allCustomer-----------

  List<GetAllCustomer> _getAllCustomer = [];
  List<GetAllCustomer> get getAllCustomer => _getAllCustomer;

  Future<void> fetchAllCustomer({required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      // Load from local DB
      try {
        final db = AppDatabase.instance;
        final rows = await db.select(db.customers).get();
        _getAllCustomer = rows.map((r) => GetAllCustomer(
          id: r.id,
          name: r.name,
          mobileNumber: r.mobileNumber,
          email: r.email,
        )).toList();
      } catch (e) {
        log('Offline fetchAllCustomer error: $e');
      }
      notifyListeners();
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getAllCustomer = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        "/api/Customer",
        requiresAuth: true,
      );

      final jsonString = jsonEncode(response);
      _getAllCustomer = getAllCustomerFromJson(jsonString);

      log("fetchAllCustomer count ---> ${_getAllCustomer.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("fetchAllCustomer error ---> $_errorMessage");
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
    if (OfflineManager.isOffline) {
      // Load from local DB
      try {
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final rows = await itemDao.getAll();
        _getAllProduct = rows.map((r) => GetAllProduct(
          id: r.id,
          itemName: r.itemName,
          itemCode: r.itemCode,
        )).toList();
      } catch (e) {
        log('Offline fetchAllProduct error: $e');
      }
      notifyListeners();
      return;
    }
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
}
