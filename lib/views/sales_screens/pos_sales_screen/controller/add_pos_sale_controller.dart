import 'dart:convert';
import 'dart:developer';

import 'package:drift/drift.dart';
import 'package:accounting_flutter/database/app_database.dart'
    hide PaymentDetail;
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_pos_sales_request_model.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/hold_sale_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class AddPosSaleController extends ChangeNotifier {
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Returns the response data on success, null on failure
  Future<Map<String, dynamic>?> addPosSale({
    required BuildContext context,
    required int? customerId,
    required int? branchId,
    required String taxType,
    required Map<int, CartItem> cartItems,
    required String paymentMethod,
    required List<Map<String, dynamic>> splitPayments,
    required double subtotal,
    required double tax,
    required double total,
    double? cashGiven,
    double invoiceDiscountPercent = 0.0,
    int? quotationId,
  }) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);

      // Prepare items list
      List<ItemDetail> items = cartItems.values.map((cartItem) {
        // Use unitPrice which respects customPrice if set
        final rate = cartItem.unitPrice;
        final quantity = cartItem.quantity;

        return ItemDetail(
          itemId: cartItem.item.id,
          variantId: cartItem
              .variantId, // Include variant ID if this is a variant item
          quantity: quantity,
          rate: rate,
          discountPercent: cartItem.discount,
          // API expects tax rate (%) per item
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          // Always 'Inclusive' since we use gstInSalesRate which already includes tax
          gstType: 'Inclusive',
          multiplier: cartItem
              .multiplier, // Include multiplier for Qty variants (stock deduction)
          serialNumbers:
              cartItem.item.serialNumberAvailable == true &&
                  cartItem.selectedSerialNumbers.isNotEmpty
              ? List<String>.from(cartItem.selectedSerialNumbers)
              : null,
        );
      }).toList();

      // Prepare payment details (for split payment)
      List<PaymentDetail>? paymentDetails;
      if (paymentMethod == "Split Payment" && splitPayments.isNotEmpty) {
        paymentDetails = splitPayments.map((payment) {
          return PaymentDetail(
            paymentMethod: payment['paymentMethod'] as String,
            amount: (payment['amount'] as num).toDouble(),
          );
        }).toList();
      }

      // Create request model
      // Fall back to SecureStorage branchId so offline sales use the real server ID
      int effectiveBranchId = branchId ?? 0;
      if (effectiveBranchId == 0) {
        final storedId = await SecureStorage.getBranchId();
        effectiveBranchId = int.tryParse(storedId ?? '') ?? 0;
      }

      AddPosSalesRequestModel requestModel = AddPosSalesRequestModel(
        customerId: customerId ?? 0, // Use 0 for Walk In customers
        branchId: effectiveBranchId,
        taxType: taxType,
        items: items,
        paymentMethod: paymentMethod,
        paymentDetails: paymentDetails,
        subtotal: subtotal,
        tax: tax,
        total: total,
        cashGiven: cashGiven,
        billDate: DateTime.now().toIso8601String(),
        invoiceDiscountPercent: invoiceDiscountPercent,
        quotationId: quotationId,
      );

      // ── OFFLINE: Save to local outbox, structured tables, and deduct stock ──
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);
        final now = DateTime.now();
        final payload = jsonEncode(requestModel.toJson());

        // Save to PendingSales outbox for later sync
        await db
            .into(db.pendingSales)
            .insert(
              PendingSalesCompanion(
                jsonPayload: Value(payload),
                createdAt: Value(now),
              ),
            );

        // Generate offline invoice number from branch prefix
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '') ?? 0;
        String invoiceNumber = 'OFF-${now.millisecondsSinceEpoch}';
        if (branchId != null) {
          final branch = await dao.getBranch(branchId);
          if (branch != null) {
            final prefix =
                (branch.invoicePrefix != null &&
                    branch.invoicePrefix!.isNotEmpty)
                ? branch.invoicePrefix!
                : 'INV';
            final nextNum = branch.invoiceLastNumber + 1;
            invoiceNumber = '$prefix$nextNum';
            // Update branch invoice counter
            await (db.update(db.branches)..where((t) => t.id.equals(branchId)))
                .write(BranchesCompanion(invoiceLastNumber: Value(nextNum)));
          }
        }

        // Save to SalesHeaders for local display
        // Compute CGST/SGST split (intra-state: 50/50 of total tax)
        final halfTax = double.parse((tax / 2).toStringAsFixed(2));
        final salesHeaderId = await db
            .into(db.salesHeaders)
            .insert(
              SalesHeadersCompanion(
                storeId: Value(storeId),
                branchId: Value(branchId ?? 0),
                customerId: Value(customerId ?? 0),
                paymentMethod: Value(paymentMethod),
                subtotal: Value(subtotal),
                tax: Value(tax),
                cgstAmount: Value(halfTax),
                sgstAmount: Value(halfTax),
                total: Value(total),
                taxType: Value(taxType),
                invoiceDiscountPercent: Value(invoiceDiscountPercent),
                cashGiven: Value(cashGiven ?? 0),
                invoiceNumber: Value(invoiceNumber),
                invoiceDate: Value(now),
                billNo: Value(invoiceNumber),
                billDates: Value(now),
                status: Value(InvoiceStatus.active),
                paymentStatus: Value(
                  paymentMethod == 'Credit'
                      ? PaymentStatus.unpaid
                      : PaymentStatus.paid,
                ),
                paidAmount: Value(paymentMethod == 'Credit' ? 0.0 : total),
                balanceAmount: Value(paymentMethod == 'Credit' ? total : 0.0),
                createdAt: Value(now),
                updatedAt: Value(now),
                saleType: const Value('sale'),
              ),
            );

        // Save SalesItems
        for (final cartItem in cartItems.values) {
          await db
              .into(db.salesItems)
              .insert(
                SalesItemsCompanion(
                  salesHeaderId: Value(salesHeaderId),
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
                ),
              );
        }

        // Save PaymentDetails for split payments
        if (paymentMethod == 'Split Payment' && splitPayments.isNotEmpty) {
          for (final sp in splitPayments) {
            await db
                .into(db.paymentDetails)
                .insert(
                  PaymentDetailsCompanion(
                    salesHeaderId: Value(salesHeaderId),
                    paymentMethod: Value(sp['paymentMethod'] as String),
                    amount: Value((sp['amount'] as num).toDouble()),
                  ),
                );
          }
        }

        // Create journal entries for the sale
        // Sales ledger (credit) and Cash/Customer ledger (debit)
        final salesLedger =
            await (db.select(db.ledgers)
                  ..where((l) => l.title.equals('Sales'))
                  ..where((l) => l.branchId.equals(branchId ?? 0))
                  ..limit(1))
                .getSingleOrNull();

        if (salesLedger != null) {
          final journalId = await db
              .into(db.journalEntries)
              .insert(
                JournalEntriesCompanion(
                  storeId: Value(storeId),
                  branchId: Value(branchId),
                  voucherNo: Value(invoiceNumber),
                  voucherDate: Value(now),
                  description: Value('POS Sale - $invoiceNumber'),
                  referenceType: Value('Sale'),
                  referenceId: Value(salesHeaderId),
                  createdDate: Value(now),
                ),
              );

          // Credit: Sales ledger
          await db
              .into(db.journalEntryDetails)
              .insert(
                JournalEntryDetailsCompanion(
                  journalEntryId: Value(journalId),
                  ledgerId: Value(salesLedger.id),
                  debitAmount: Value(0),
                  creditAmount: Value(total),
                  narration: Value('Sale $invoiceNumber'),
                ),
              );

          // Debit: Cash or Customer ledger
          if (paymentMethod == 'Credit' &&
              customerId != null &&
              customerId > 0) {
            // Find customer's ledger
            final customerRow = await (db.select(
              db.customers,
            )..where((c) => c.id.equals(customerId))).getSingleOrNull();
            final customerLedgerId = customerRow?.ledgerId;
            if (customerLedgerId != null) {
              await db
                  .into(db.journalEntryDetails)
                  .insert(
                    JournalEntryDetailsCompanion(
                      journalEntryId: Value(journalId),
                      ledgerId: Value(customerLedgerId),
                      debitAmount: Value(total),
                      creditAmount: Value(0),
                      narration: Value('Sale $invoiceNumber'),
                    ),
                  );
            }
          } else {
            // Cash/Card/UPI — find Cash ledger
            final cashLedger =
                await (db.select(db.ledgers)
                      ..where((l) => l.title.equals('Cash'))
                      ..where((l) => l.branchId.equals(branchId ?? 0))
                      ..limit(1))
                    .getSingleOrNull();
            if (cashLedger != null) {
              await db
                  .into(db.journalEntryDetails)
                  .insert(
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

        // Deduct stock locally
        for (final cartItem in cartItems.values) {
          final itemId = cartItem.item.id;
          if (itemId == null) continue;
          final row = await (db.select(
            db.items,
          )..where((t) => t.id.equals(itemId))).getSingleOrNull();
          if (row != null) {
            final newStock = row.stock - cartItem.quantity;
            await (db.update(db.items)..where((t) => t.id.equals(itemId)))
                .write(ItemsCompanion(stock: Value(newStock)));
          }
        }

        // Update customer's totalPurchases and balance locally
        if (customerId != null && customerId > 0) {
          final customerRow = await (db.select(
            db.customers,
          )..where((c) => c.id.equals(customerId))).getSingleOrNull();
          if (customerRow != null) {
            final updatedFields = CustomersCompanion(
              totalPurchases: Value(customerRow.totalPurchases + total),
            );
            // For credit sales, also update the outstanding balance
            final creditFields = paymentMethod == 'Credit'
                ? CustomersCompanion(
                    totalPurchases: Value(customerRow.totalPurchases + total),
                    balance: Value(customerRow.balance + total),
                  )
                : updatedFields;
            await (db.update(
              db.customers,
            )..where((c) => c.id.equals(customerId))).write(creditFields);
          }
        }

        _setLoading(false);
        LoaderOverlay.hide();
        NotifySnackBar.show('Sale saved offline', SnackBarType.Success);

        final pending = await (db.select(
          db.pendingSales,
        )..where((t) => t.isSynced.equals(false))).get();
        return {
          'success': true,
          'message': 'Saved offline',
          'offlinePendingCount': pending.length,
          'billNo': invoiceNumber,
        };
      }

      // ── ONLINE: Send to API, queue locally if network fails ──
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.createPosSale,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _setLoading(false);
      LoaderOverlay.hide();

      if (response != null) {
        // Check if response is a Map
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show("Invalid response format", SnackBarType.Fail);
          return null;
        }

        // Check for success field in response
        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          // Show error message from API
          NotifySnackBar.show(
            message ?? "Failed to create POS sale",
            SnackBarType.Fail,
          );
          return null;
        } else {
          // Success
          NotifySnackBar.show(
            message ?? "POS sale created successfully",
            SnackBarType.Success,
          );

          log('POS Sale Response: $responseMap');
          return responseMap;
        }
      } else {
        // API returned null — network is down. Queue sale locally.
        log('addPosSale: Network unavailable, queuing sale locally');
        return await _queueSaleForSync(requestModel);
      }
    } catch (e) {
      // Network error — queue sale locally instead of failing
      log('addPosSale: Error ($e), queuing sale locally');
      _setLoading(false);
      LoaderOverlay.hide();

      // Rebuild request model for queuing
      List<ItemDetail> retryItems = cartItems.values.map((cartItem) {
        return ItemDetail(
          itemId: cartItem.item.id,
          variantId: cartItem.variantId,
          quantity: cartItem.quantity,
          rate: cartItem.unitPrice,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: 'Inclusive',
          multiplier: cartItem.multiplier,
          serialNumbers:
              cartItem.item.serialNumberAvailable == true &&
                  cartItem.selectedSerialNumbers.isNotEmpty
              ? List<String>.from(cartItem.selectedSerialNumbers)
              : null,
        );
      }).toList();

      List<PaymentDetail>? retryPaymentDetails;
      if (paymentMethod == "Split Payment" && splitPayments.isNotEmpty) {
        retryPaymentDetails = splitPayments.map((p) {
          return PaymentDetail(
            paymentMethod: p['paymentMethod'] as String,
            amount: (p['amount'] as num).toDouble(),
          );
        }).toList();
      }

      final retryModel = AddPosSalesRequestModel(
        customerId: customerId ?? 0,
        branchId: branchId ?? 0,
        taxType: taxType,
        items: retryItems,
        paymentMethod: paymentMethod,
        paymentDetails: retryPaymentDetails,
        subtotal: subtotal,
        tax: tax,
        total: total,
        cashGiven: cashGiven,
        billDate: DateTime.now().toIso8601String(),
        invoiceDiscountPercent: invoiceDiscountPercent,
        quotationId: quotationId,
      );

      return await _queueSaleForSync(retryModel);
    }
  }

  /// Queue a sale in PendingSales for sync when network returns.
  /// Used by online module when network is temporarily unavailable.
  Future<Map<String, dynamic>?> _queueSaleForSync(
    AddPosSalesRequestModel requestModel,
  ) async {
    try {
      final db = AppDatabase.instance;
      final payload = jsonEncode(requestModel.toJson());

      await db
          .into(db.pendingSales)
          .insert(
            PendingSalesCompanion(
              jsonPayload: Value(payload),
              createdAt: Value(DateTime.now()),
            ),
          );

      // Update pending count in ConnectivityService
      ConnectivityService().refreshPendingCount();

      NotifySnackBar.show(
        'Sale saved locally. Will sync when online.',
        SnackBarType.Success,
      );

      final pending = await (db.select(
        db.pendingSales,
      )..where((t) => t.isSynced.equals(false))).get();
      return {
        'success': true,
        'queued': true,
        'message': 'Sale queued for sync',
        'offlinePendingCount': pending.length,
      };
    } catch (e) {
      log('_queueSaleForSync error: $e');
      NotifySnackBar.show(
        'Failed to save sale locally: ${e.toString()}',
        SnackBarType.Fail,
      );
      return null;
    }
  }

  /// Hold a POS sale for later
  /// Returns true on success, false on failure
  Future<bool> holdSale({
    required BuildContext context,
    required int? customerId,
    required int? branchId,
    required Map<int, CartItem> cartItems,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);

      // ── OFFLINE: Save to local HeldCarts table ──
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final storeIdStr = await SecureStorage.getStoreId();
        final storeId = int.tryParse(storeIdStr ?? '') ?? 0;
        final now = DateTime.now();

        final heldCartId = await db
            .into(db.heldCarts)
            .insert(
              HeldCartsCompanion(
                storeId: Value(storeId),
                branchId: Value(branchId),
                customerId: Value(customerId),
                reference: Value(reference),
                notes: Value(notes),
                paymentMethod: Value(paymentMethod),
                createdAt: Value(now),
              ),
            );

        for (final cartItem in cartItems.values) {
          await db
              .into(db.heldCartItems)
              .insert(
                HeldCartItemsCompanion(
                  heldCartId: Value(heldCartId),
                  itemId: Value(cartItem.item.id ?? 0),
                  variantId: Value(cartItem.variantId),
                  quantity: Value(cartItem.quantity.toDouble()),
                  rate: Value(cartItem.unitPrice),
                  discountPercent: Value(cartItem.discount),
                  tax: Value((cartItem.item.tax ?? 0).toDouble()),
                  amount: Value(cartItem.totalPrice),
                  gstType: Value(cartItem.isInclusive ? 'Inclusive' : 'Exclusive'),
                  multiplier: Value(cartItem.multiplier ?? 1.0),
                ),
              );
        }

        _setLoading(false);
        LoaderOverlay.hide();
        NotifySnackBar.show('Sale held offline', SnackBarType.Success);
        return true;
      }

      // ── ONLINE: Send to API ──
      ApiProvider apiProvider = ApiProvider();

      // Prepare items list
      List<HoldSaleItem> items = cartItems.values.map((cartItem) {
        final rate = cartItem.unitPrice;
        final quantity = cartItem.quantity;

        return HoldSaleItem(
          itemId: cartItem.item.id,
          variantId: cartItem.variantId,
          quantity: quantity.toDouble(),
          rate: rate,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: cartItem.isInclusive ? 'Inclusive' : 'Exclusive',
          multiplier: cartItem.multiplier,
        );
      }).toList();

      // Create request model
      HoldSaleRequestModel requestModel = HoldSaleRequestModel(
        customerId: customerId ?? 0,
        branchId: branchId ?? 0,
        reference: reference,
        notes: notes,
        paymentMethod: paymentMethod,
        items: items,
      );

      final response = await apiProvider.post(
        ApiEndpoint.holdPosSale,
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _setLoading(false);
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show("Invalid response format", SnackBarType.Fail);
          return false;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? "Failed to hold sale",
            SnackBarType.Fail,
          );
          return false;
        } else {
          NotifySnackBar.show(
            message ?? "Sale held successfully",
            SnackBarType.Success,
          );
          log('Hold Sale Response: $responseMap');
          return true;
        }
      } else {
        NotifySnackBar.show("Failed to hold sale", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error holding sale: ${e.toString()}",
        SnackBarType.Fail,
      );
      _setLoading(false);
      LoaderOverlay.hide();
      return false;
    }
  }

  /// Update an existing held sale via PUT /api/Pos/held/{id}
  /// Returns true on success, false on failure
  Future<bool> updateHeldSale({
    required BuildContext context,
    required int heldCartId,
    required int? customerId,
    required int? branchId,
    required Map<int, CartItem> cartItems,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);

      // ── OFFLINE: Update local HeldCarts table ──
      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;

        // Update the held cart header
        await (db.update(
          db.heldCarts,
        )..where((t) => t.id.equals(heldCartId))).write(
          HeldCartsCompanion(
            customerId: Value(customerId),
            branchId: Value(branchId),
            reference: Value(reference),
            notes: Value(notes),
            paymentMethod: Value(paymentMethod),
          ),
        );

        // Delete old items and re-insert
        await (db.delete(
          db.heldCartItems,
        )..where((t) => t.heldCartId.equals(heldCartId))).go();

        for (final cartItem in cartItems.values) {
          await db
              .into(db.heldCartItems)
              .insert(
                HeldCartItemsCompanion(
                  heldCartId: Value(heldCartId),
                  itemId: Value(cartItem.item.id ?? 0),
                  variantId: Value(cartItem.variantId),
                  quantity: Value(cartItem.quantity.toDouble()),
                  rate: Value(cartItem.unitPrice),
                  discountPercent: Value(cartItem.discount),
                  tax: Value((cartItem.item.tax ?? 0).toDouble()),
                  amount: Value(cartItem.totalPrice),
                  gstType: Value(cartItem.isInclusive ? 'Inclusive' : 'Exclusive'),
                  multiplier: Value(cartItem.multiplier ?? 1.0),
                ),
              );
        }

        _setLoading(false);
        LoaderOverlay.hide();
        NotifySnackBar.show('Held sale updated offline', SnackBarType.Success);
        return true;
      }

      // ── ONLINE: Send to API ──
      ApiProvider apiProvider = ApiProvider();

      // Prepare items list
      List<HoldSaleItem> items = cartItems.values.map((cartItem) {
        final rate = cartItem.unitPrice;
        final quantity = cartItem.quantity;

        return HoldSaleItem(
          itemId: cartItem.item.id,
          variantId: cartItem.variantId,
          quantity: quantity.toDouble(),
          rate: rate,
          discountPercent: cartItem.discount,
          tax: (cartItem.item.tax ?? 0).toDouble(),
          amount: cartItem.totalPrice,
          gstType: cartItem.isInclusive ? 'Inclusive' : 'Exclusive',
          multiplier: cartItem.multiplier,
        );
      }).toList();

      // Create request model (same body as hold)
      HoldSaleRequestModel requestModel = HoldSaleRequestModel(
        customerId: customerId ?? 0,
        branchId: branchId ?? 0,
        reference: reference,
        notes: notes,
        paymentMethod: paymentMethod,
        items: items,
      );

      final response = await apiProvider.put(
        '${ApiEndpoint.updateHeldCart}$heldCartId',
        body: requestModel.toJson(),
        requiresAuth: true,
      );

      _setLoading(false);
      LoaderOverlay.hide();

      if (response != null) {
        Map<String, dynamic> responseMap;
        if (response is Map<String, dynamic>) {
          responseMap = response;
        } else if (response is Map) {
          responseMap = Map<String, dynamic>.from(response);
        } else {
          NotifySnackBar.show("Invalid response format", SnackBarType.Fail);
          return false;
        }

        final success = responseMap['success'] as bool?;
        final message = responseMap['message'] as String?;

        if (success == false) {
          NotifySnackBar.show(
            message ?? "Failed to update held sale",
            SnackBarType.Fail,
          );
          return false;
        } else {
          NotifySnackBar.show(
            message ?? "Held sale updated successfully",
            SnackBarType.Success,
          );
          log('Update Held Sale Response: $responseMap');
          return true;
        }
      } else {
        NotifySnackBar.show("Failed to update held sale", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error updating held sale: ${e.toString()}",
        SnackBarType.Fail,
      );
      _setLoading(false);
      LoaderOverlay.hide();
      return false;
    }
  }
}
