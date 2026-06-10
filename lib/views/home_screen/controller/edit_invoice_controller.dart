import 'dart:convert';
import 'dart:developer';

import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart' hide PaymentDetail;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_pos_sales_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_invoice_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class EditInvoiceController extends ChangeNotifier {
  final ApiProvider _apiProvider = ApiProvider();

  // State
  bool _isLoading = false;
  bool _isUpdating = false;
  GetInvoiceResponseModel? _invoice;

  // Editable fields
  String _taxType = 'GST';
  String _selectedPaymentMethod = 'Cash';
  List<Map<String, dynamic>> _splitPayments = [];
  double _cashReceived = 0.0;
  double _invoiceDiscountPercent = 0.0;

  // Getters
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  GetInvoiceResponseModel? get invoice => _invoice;
  String get taxType => _taxType;
  String get selectedPaymentMethod => _selectedPaymentMethod;
  List<Map<String, dynamic>> get splitPayments => _splitPayments;
  double get cashReceived => _cashReceived;
  double get invoiceDiscountPercent => _invoiceDiscountPercent;

  // Computed values from invoice
  double get subtotal => _invoice?.subtotal ?? 0.0;
  double get tax => _invoice?.tax ?? 0.0;
  double get total => _invoice?.total ?? 0.0;
  double get discount => _invoice?.discount ?? 0.0;

  // Cash balance
  double get cashBalance => _cashReceived - total;
  bool get hasCashInput => _cashReceived > 0;
  bool get isCashSufficient => _cashReceived >= total;

  void resetData() {
    _isLoading = false;
    _isUpdating = false;
    _invoice = null;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }

  // Quick amount suggestions
  List<Map<String, dynamic>> getQuickAmountSuggestions() {
    final roundedTotal = (total / 10).ceil() * 10.0;
    return [
      {'amount': total, 'label': '₹${total.toStringAsFixed(0)}'},
      if (roundedTotal != total)
        {'amount': roundedTotal, 'label': '₹${roundedTotal.toStringAsFixed(0)}'},
      {'amount': (total / 100).ceil() * 100.0, 'label': '₹${((total / 100).ceil() * 100).toStringAsFixed(0)}'},
      {'amount': (total / 500).ceil() * 500.0, 'label': '₹${((total / 500).ceil() * 500).toStringAsFixed(0)}'},
    ];
  }

  /// Fetch invoice details by invoice ID
  Future<GetInvoiceResponseModel?> fetchInvoiceDetails({
    required BuildContext context,
    required String invoiceId,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        _isLoading = true;
        LoaderOverlay.show(context);
        notifyListeners();

        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);

        // Try to find the sale by invoiceNumber or billNo
        final saleRow = await (db.select(db.salesHeaders)
              ..where((s) => s.invoiceNumber.equals(invoiceId)))
            .getSingleOrNull() ??
            await (db.select(db.salesHeaders)
              ..where((s) => s.billNo.equals(invoiceId)))
            .getSingleOrNull();

        if (saleRow == null) {
          _isLoading = false;
          LoaderOverlay.hide();
          notifyListeners();
          NotifySnackBar.show('Invoice not found', SnackBarType.Fail);
          return null;
        }

        // Get customer info
        String? customerName = 'Walk-In';
        String? customerPhone;
        if (saleRow.customerId != null && saleRow.customerId != 0) {
          final customer = await (db.select(db.customers)
                ..where((c) => c.id.equals(saleRow.customerId!)))
              .getSingleOrNull();
          if (customer != null) {
            customerName = customer.name;
            customerPhone = customer.mobileNumber;
          }
        }

        // Get branch info
        String? branchName;
        if (saleRow.branchId != null) {
          final branch = await dao.getBranch(saleRow.branchId!);
          branchName = branch?.branchName;
        }

        // Get store info
        final store = await dao.getFirstStore();

        // Get sale items
        final saleItems = await (db.select(db.salesItems)
              ..where((si) => si.salesHeaderId.equals(saleRow.id)))
            .get();

        // Build item name lookup
        final itemIds = saleItems.map((si) => si.itemId).toSet();
        final itemMap = <int, Item>{};
        if (itemIds.isNotEmpty) {
          final items = await (db.select(db.items)
                ..where((i) => i.id.isIn(itemIds)))
              .get();
          for (final item in items) {
            itemMap[item.id] = item;
          }
        }

        final invoiceItems = saleItems.map((si) {
          final item = itemMap[si.itemId];
          return InvoiceItem(
            itemId: si.itemId,
            itemName: item?.itemName ?? 'Item #${si.itemId}',
            regionalName: item?.regionalName,
            hsnCode: item?.hsnCode,
            quantity: si.quantity,
            rate: si.rate,
            discountPercent: si.discountPercent,
            taxPercent: si.taxPercent,
            tax: si.tax,
            amount: si.amount,
            variantId: si.variantId,
            multiplier: si.multiplier,
            variantName: si.variantName,
          );
        }).toList();

        // Get payment details
        final paymentDetailRows = await (db.select(db.paymentDetails)
              ..where((pd) => pd.salesHeaderId.equals(saleRow.id)))
            .get();

        final invoicePaymentDetails = paymentDetailRows
            .map((pd) => InvoicePaymentDetail(
                  paymentMethod: pd.paymentMethod,
                  amount: pd.amount,
                ))
            .toList();

        _invoice = GetInvoiceResponseModel(
          id: saleRow.id,
          customerId: saleRow.customerId,
          customerName: customerName,
          customerPhone: customerPhone,
          billNo: saleRow.billNo,
          billDates: saleRow.billDates?.toIso8601String(),
          branchId: saleRow.branchId,
          branchName: branchName,
          paymentMethod: saleRow.paymentMethod,
          paymentDetails: invoicePaymentDetails.isNotEmpty ? invoicePaymentDetails : null,
          subtotal: saleRow.subtotal,
          tax: saleRow.tax,
          total: saleRow.total,
          discount: saleRow.discount,
          invoiceDiscountPercent: saleRow.invoiceDiscountPercent,
          taxType: saleRow.taxType,
          cgstAmount: saleRow.cgstAmount,
          sgstAmount: saleRow.sgstAmount,
          igstAmount: saleRow.igstAmount,
          cashGiven: saleRow.cashGiven,
          balanceGiven: saleRow.balanceGiven,
          status: saleRow.status.index,
          items: invoiceItems,
          storeDetails: store != null
              ? StoreDetails(
                  storeName: store.storeName,
                  logo: store.logo,
                  address: store.address,
                  city: store.city,
                  phone: store.phone,
                  email: store.email,
                  gstin: store.gstin,
                )
              : null,
        );

        // Pre-fill editable fields from invoice
        _taxType = _invoice?.taxType ?? 'GST';
        _selectedPaymentMethod = (_invoice?.paymentMethod ?? 'Cash').trim();
        _invoiceDiscountPercent = _invoice?.invoiceDiscountPercent ?? 0.0;
        _cashReceived = _invoice?.cashGiven ?? 0.0;

        if (_selectedPaymentMethod == 'Split Payment' &&
            _invoice?.paymentDetails != null) {
          _splitPayments = _invoice!.paymentDetails!
              .map((pd) => {
                    'paymentMethod': pd.paymentMethod ?? 'Cash',
                    'amount': pd.amount ?? 0.0,
                  })
              .toList();
        } else {
          _splitPayments = [];
        }

        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        return _invoice;
      } catch (e) {
        log('Error fetching offline invoice for edit: $e');
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        NotifySnackBar.show('Error loading invoice', SnackBarType.Fail);
        return null;
      }
    }
    try {
      _isLoading = true;
      LoaderOverlay.show(context);
      notifyListeners();

      final response = await _apiProvider.get(
        "${ApiEndpoint.getPosSalesByInvoice}$invoiceId",
        requiresAuth: true,
      );

      if (response != null) {
        _invoice = GetInvoiceResponseModel.fromJson(response);
        log('Edit Invoice - Fetched: ${_invoice?.billNo}');

        // Pre-fill editable fields from invoice
        _taxType = _invoice?.taxType ?? 'GST';
        _selectedPaymentMethod = (_invoice?.paymentMethod ?? 'Cash').trim();
        _invoiceDiscountPercent = _invoice?.invoiceDiscountPercent ?? 0.0;
        _cashReceived = _invoice?.cashGiven ?? 0.0;

        // Pre-fill split payments if applicable
        if (_selectedPaymentMethod == 'Split Payment' &&
            _invoice?.paymentDetails != null) {
          _splitPayments = _invoice!.paymentDetails!
              .map((pd) => {
                    'paymentMethod': pd.paymentMethod ?? 'Cash',
                    'amount': pd.amount ?? 0.0,
                  })
              .toList();
        } else {
          _splitPayments = [];
        }

        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        return _invoice;
      } else {
        NotifySnackBar.show(
          "Failed to fetch invoice details",
          SnackBarType.Fail,
        );
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        return null;
      }
    } catch (e) {
      log('Error fetching invoice for edit: $e');
      NotifySnackBar.show(
        "Error fetching invoice: ${e.toString()}",
        SnackBarType.Fail,
      );
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  // Setters
  void setTaxType(String type) {
    _taxType = type;
    notifyListeners();
  }

  void setSelectedPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    if (method != 'Split Payment') {
      _splitPayments = [];
    }
    notifyListeners();
  }

  void setCashReceived(double amount) {
    _cashReceived = amount;
    notifyListeners();
  }

  void setInvoiceDiscountPercent(double percent) {
    _invoiceDiscountPercent = percent;
    notifyListeners();
  }

  void clearInvoiceDiscount() {
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }

  void setSplitPayments(List<Map<String, dynamic>> payments) {
    _splitPayments = payments;
    notifyListeners();
  }

  void removeSplitPayment(int index) {
    if (index >= 0 && index < _splitPayments.length) {
      _splitPayments.removeAt(index);
      notifyListeners();
    }
  }

  /// Update the invoice via PUT API using PosSaleController cart
  Future<Map<String, dynamic>?> updateInvoice({
    required BuildContext context,
    required Map<int, CartItem> cartItems,
    required String taxType,
    required String paymentMethod,
    required List<Map<String, dynamic>> splitPayments,
    required double subtotal,
    required double tax,
    required double total,
    int? customerId,
    double? cashGiven,
    double invoiceDiscountPercent = 0.0,
  }) async {
    if (_invoice == null) return null;

    // Build items from PosSaleController cart
    List<ItemDetail> items = cartItems.values.map((cartItem) {
      return ItemDetail(
        itemId: cartItem.item.id,
        variantId: cartItem.variantId,
        quantity: cartItem.quantity,
        rate: cartItem.unitPrice,
        discountPercent: cartItem.discount,
        tax: cartItem.item.tax ?? 0.0,
        amount: cartItem.totalPrice,
        gstType: 'Inclusive',
        multiplier: cartItem.multiplier,
        serialNumbers:
            cartItem.selectedSerialNumbers.isNotEmpty
                ? List<String>.from(cartItem.selectedSerialNumbers)
                : null,
      );
    }).toList();

    // Build payment details for split payment
    List<PaymentDetail>? paymentDetails;
    if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
      paymentDetails = splitPayments.map((payment) {
        return PaymentDetail(
          paymentMethod: payment['paymentMethod'] as String,
          amount: (payment['amount'] as num).toDouble(),
        );
      }).toList();
    }

    // Create request model
    AddPosSalesRequestModel requestModel = AddPosSalesRequestModel(
      customerId: customerId ?? _invoice!.customerId ?? 0,
      branchId: _invoice!.branchId ?? 0,
      taxType: taxType,
      items: items,
      paymentMethod: paymentMethod,
      paymentDetails: paymentDetails,
      subtotal: subtotal,
      tax: tax,
      total: total,
      cashGiven: paymentMethod == 'Cash' && cashGiven != null && cashGiven > 0
          ? cashGiven
          : null,
      billDate: _invoice!.billDates ?? DateTime.now().toIso8601String(),
      invoiceDiscountPercent: invoiceDiscountPercent,
    );

    // ── OFFLINE: Update local DB and queue for sync ──
    if (OfflineManager.isOffline) {
      try {
        _isUpdating = true;
        LoaderOverlay.show(context);
        notifyListeners();

        final db = AppDatabase.instance;
        final now = DateTime.now();
        final headerId = _invoice!.id!;
        final branchId = _invoice!.branchId ?? 0;
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '') ?? 0;

        // Restore stock for old items before replacing
        final oldItems = await (db.select(db.salesItems)
              ..where((si) => si.salesHeaderId.equals(headerId)))
            .get();
        for (final oldItem in oldItems) {
          final row = await (db.select(db.items)
                ..where((t) => t.id.equals(oldItem.itemId)))
              .getSingleOrNull();
          if (row != null) {
            final restoredStock = row.stock + oldItem.quantity;
            await (db.update(db.items)..where((t) => t.id.equals(oldItem.itemId)))
                .write(ItemsCompanion(stock: Value(restoredStock)));
          }
        }

        // Update SalesHeaders
        // Compute CGST/SGST split (intra-state: 50/50 of total tax)
        final halfTax = double.parse((tax / 2).toStringAsFixed(2));
        await (db.update(db.salesHeaders)..where((s) => s.id.equals(headerId)))
            .write(SalesHeadersCompanion(
          customerId: Value(customerId ?? _invoice!.customerId ?? 0),
          paymentMethod: Value(paymentMethod),
          subtotal: Value(subtotal),
          tax: Value(tax),
          cgstAmount: Value(halfTax),
          sgstAmount: Value(halfTax),
          total: Value(total),
          taxType: Value(taxType),
          invoiceDiscountPercent: Value(invoiceDiscountPercent),
          cashGiven: Value(cashGiven ?? 0),
          balanceGiven: Value(
            paymentMethod == 'Cash' && cashGiven != null && cashGiven > total
                ? cashGiven - total
                : 0,
          ),
          paymentStatus: Value(
            paymentMethod == 'Credit'
                ? PaymentStatus.unpaid
                : PaymentStatus.paid,
          ),
          paidAmount: Value(paymentMethod == 'Credit' ? 0.0 : total),
          balanceAmount: Value(paymentMethod == 'Credit' ? total : 0.0),
          updatedAt: Value(now),
        ));

        // Delete old SalesItems and PaymentDetails
        await (db.delete(db.salesItems)
              ..where((si) => si.salesHeaderId.equals(headerId)))
            .go();
        await (db.delete(db.paymentDetails)
              ..where((pd) => pd.salesHeaderId.equals(headerId)))
            .go();

        // Insert new SalesItems
        for (final cartItem in cartItems.values) {
          await db.into(db.salesItems).insert(SalesItemsCompanion(
            salesHeaderId: Value(headerId),
            itemId: Value(cartItem.item.id ?? 0),
            quantity: Value(cartItem.quantity.toDouble()),
            rate: Value(cartItem.unitPrice),
            discountPercent: Value(cartItem.discount),
            taxPercent: Value((cartItem.item.tax ?? 0).toDouble()),
            tax: Value(cartItem.taxAmount),
            amount: Value(cartItem.totalPrice),
            gstType: Value('Inclusive'),
            variantId: Value(cartItem.variantId),
            multiplier: Value(cartItem.multiplier ?? 1.0),
          ));
        }

        // Insert new PaymentDetails for split payments
        if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
          for (final sp in splitPayments) {
            await db.into(db.paymentDetails).insert(PaymentDetailsCompanion(
              salesHeaderId: Value(headerId),
              paymentMethod: Value(sp['paymentMethod'] as String),
              amount: Value((sp['amount'] as num).toDouble()),
            ));
          }
        }

        // Update journal entries
        final oldJournals = await (db.select(db.journalEntries)
              ..where((j) => j.referenceId.equals(headerId))
              ..where((j) => j.referenceType.equals('Sale')))
            .get();
        for (final journal in oldJournals) {
          await (db.delete(db.journalEntryDetails)
                ..where((jd) => jd.journalEntryId.equals(journal.id)))
              .go();
        }
        await (db.delete(db.journalEntries)
              ..where((j) => j.referenceId.equals(headerId))
              ..where((j) => j.referenceType.equals('Sale')))
            .go();

        // Create new journal entries
        final salesLedger = await (db.select(db.ledgers)
              ..where((l) => l.title.equals('Sales'))
              ..where((l) => l.branchId.equals(branchId))
              ..limit(1))
            .getSingleOrNull();

        if (salesLedger != null) {
          final invoiceNumber = _invoice!.billNo ?? '';
          final journalId = await db.into(db.journalEntries).insert(
            JournalEntriesCompanion(
              storeId: Value(storeId),
              branchId: Value(branchId),
              voucherNo: Value(invoiceNumber),
              voucherDate: Value(now),
              description: Value('POS Sale Edit - $invoiceNumber'),
              referenceType: Value('Sale'),
              referenceId: Value(headerId),
              createdDate: Value(now),
            ),
          );

          // Credit: Sales ledger
          await db.into(db.journalEntryDetails).insert(
            JournalEntryDetailsCompanion(
              journalEntryId: Value(journalId),
              ledgerId: Value(salesLedger.id),
              debitAmount: Value(0),
              creditAmount: Value(total),
              narration: Value('Sale $invoiceNumber'),
            ),
          );

          // Debit: Cash or Customer ledger
          final effCustomerId = customerId ?? _invoice!.customerId;
          if (paymentMethod == 'Credit' &&
              effCustomerId != null &&
              effCustomerId > 0) {
            final customerRow = await (db.select(db.customers)
                  ..where((c) => c.id.equals(effCustomerId)))
                .getSingleOrNull();
            if (customerRow?.ledgerId != null) {
              await db.into(db.journalEntryDetails).insert(
                JournalEntryDetailsCompanion(
                  journalEntryId: Value(journalId),
                  ledgerId: Value(customerRow!.ledgerId!),
                  debitAmount: Value(total),
                  creditAmount: Value(0),
                  narration: Value('Sale $invoiceNumber'),
                ),
              );
            }
          } else {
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
                  debitAmount: Value(total),
                  creditAmount: Value(0),
                  narration: Value('Sale $invoiceNumber'),
                ),
              );
            }
          }
        }

        // Deduct stock for new items
        for (final cartItem in cartItems.values) {
          final itemId = cartItem.item.id;
          if (itemId == null) continue;
          final row = await (db.select(db.items)
                ..where((t) => t.id.equals(itemId)))
              .getSingleOrNull();
          if (row != null) {
            final newStock = row.stock - cartItem.quantity;
            await (db.update(db.items)..where((t) => t.id.equals(itemId)))
                .write(ItemsCompanion(stock: Value(newStock)));
          }
        }

        // Queue for sync: add update payload to PendingSales
        final payload = requestModel.toJson();
        payload['_pendingAction'] = 'update';
        payload['_invoiceId'] = headerId;
        await db.into(db.pendingSales).insert(PendingSalesCompanion(
          jsonPayload: Value(jsonEncode(payload)),
          createdAt: Value(now),
        ));

        _isUpdating = false;
        LoaderOverlay.hide();
        notifyListeners();

        NotifySnackBar.show('Invoice updated offline', SnackBarType.Success);
        return {
          'success': true,
          'billNo': _invoice!.billNo,
          'message': 'Updated offline',
        };
      } catch (e) {
        log('Error updating invoice offline: $e');
        _isUpdating = false;
        LoaderOverlay.hide();
        notifyListeners();
        NotifySnackBar.show('Error updating invoice', SnackBarType.Fail);
        return null;
      }
    }

    // ── ONLINE: Send to API ──
    try {
      _isUpdating = true;
      LoaderOverlay.show(context);
      notifyListeners();

      final response = await _apiProvider.put(
        "${ApiEndpoint.getPosSaleById}${_invoice!.id}",
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _isUpdating = false;
      LoaderOverlay.hide();
      notifyListeners();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show("Invalid response format", SnackBarType.Fail);
          return null;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? "Failed to update invoice",
            SnackBarType.Fail,
          );
          return null;
        } else {
          NotifySnackBar.show(
            message ?? "Invoice updated successfully",
            SnackBarType.Success,
          );
          log('Invoice Updated: $responseMap');
          return responseMap;
        }
      } else {
        NotifySnackBar.show("Failed to update invoice", SnackBarType.Fail);
        return null;
      }
    } catch (e) {
      log('Error updating invoice: $e');
      NotifySnackBar.show(
        "Error updating invoice: ${e.toString()}",
        SnackBarType.Fail,
      );
      _isUpdating = false;
      LoaderOverlay.hide();
      notifyListeners();
      return null;
    }
  }

  /// Delete the invoice via DELETE API
  Future<bool> deleteInvoice({
    required BuildContext context,
  }) async {
    if (_invoice == null) return false;
    if (OfflineManager.isOffline) {
      NotifySnackBar.show('Not available in offline mode', SnackBarType.Fail);
      return false;
    }

    try {
      LoaderOverlay.show(context);

      final response = await _apiProvider.delete(
        "${ApiEndpoint.deletePosSale}${_invoice!.id}",
        requiresAuth: true,
      );

      LoaderOverlay.hide();

      if (response != null) {
        NotifySnackBar.show(
          "Invoice deleted successfully",
          SnackBarType.Success,
        );
        return true;
      } else {
        NotifySnackBar.show(
          "Failed to delete invoice",
          SnackBarType.Fail,
        );
        return false;
      }
    } catch (e) {
      log('Error deleting invoice: $e');
      LoaderOverlay.hide();
      NotifySnackBar.show(
        "Error deleting invoice: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    }
  }

  /// Reset all state
  void resetAll() {
    _isLoading = false;
    _isUpdating = false;
    _invoice = null;
    _taxType = 'GST';
    _selectedPaymentMethod = 'Cash';
    _splitPayments = [];
    _cashReceived = 0.0;
    _invoiceDiscountPercent = 0.0;
    notifyListeners();
  }
}
