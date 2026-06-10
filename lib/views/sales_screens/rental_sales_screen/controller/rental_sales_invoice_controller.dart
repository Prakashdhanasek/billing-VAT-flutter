import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_invoice_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class RentalSalesInvoiceController extends ChangeNotifier {
  GetInvoiceResponseModel? _invoice;
  GetInvoiceResponseModel? get invoice => _invoice;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Get invoice details by invoice number/ID
  Future<GetInvoiceResponseModel?> getInvoiceDetails({
    required BuildContext context,
    required String invoiceId,
    bool showLoader = true,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        if (showLoader) {
          _setLoading(true);
          LoaderOverlay.show(context);
        }

        final db = AppDatabase.instance;
        final dao = StoreDataDao(db);

        // Try to find the sale by invoiceNumber or billNo
        final saleRow = await (db.select(db.salesHeaders)
          ..where((s) => s.invoiceNumber.equals(invoiceId)))
          .getSingleOrNull()
          ?? await (db.select(db.salesHeaders)
          ..where((s) => s.billNo.equals(invoiceId)))
          .getSingleOrNull();

        if (saleRow == null) {
          if (showLoader) {
            _setLoading(false);
            LoaderOverlay.hide();
          }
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

        // Compute returned quantities from SalesReturnItems for this invoice
        final returnedQtyMap = <String, double>{}; // key: "itemId_variantId"
        final billNo = saleRow.billNo ?? saleRow.invoiceNumber;
        if (billNo != null) {
          final returnHeaders = await (db.select(db.salesReturnHeaders)
            ..where((h) => h.billNo.equals(billNo)))
            .get();
          for (final rh in returnHeaders) {
            final returnItems = await (db.select(db.salesReturnItems)
              ..where((ri) => ri.salesReturnHeaderId.equals(rh.id)))
              .get();
            for (final ri in returnItems) {
              final key = '${ri.itemId}_${ri.variantId ?? 0}';
              returnedQtyMap[key] = (returnedQtyMap[key] ?? 0) + ri.quantity;
            }
          }
        }

        final invoiceItems = saleItems.map((si) {
          final item = itemMap[si.itemId];
          final key = '${si.itemId}_${si.variantId ?? 0}';
          return InvoiceItem(
            itemId: si.itemId,
            itemName: item?.itemName ?? 'Item #${si.itemId}',
            regionalName: item?.regionalName,
            hsnCode: item?.hsnCode,
            quantity: si.quantity,
            returnedQuantity: returnedQtyMap[key],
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

        final invoicePaymentDetails = paymentDetailRows.map((pd) =>
          InvoicePaymentDetail(
            paymentMethod: pd.paymentMethod,
            amount: pd.amount,
          ),
        ).toList();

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
          storeDetails: store != null ? StoreDetails(
            storeName: store.storeName,
            address: store.address,
            city: store.city,
            phone: store.phone,
            email: store.email,
            gstin: store.gstin,
          ) : null,
        );

        if (showLoader) {
          _setLoading(false);
          LoaderOverlay.hide();
        }
        notifyListeners();
        return _invoice;
      } catch (e) {
        log('Error fetching offline invoice: $e');
        if (showLoader) {
          _setLoading(false);
          LoaderOverlay.hide();
        }
        return null;
      }
    }
    try {
      if (showLoader) {
        _setLoading(true);
        LoaderOverlay.show(context);
      }

      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.get(
        "${ApiEndpoint.getPosSalesByInvoice}$invoiceId",
        requiresAuth: true,
      );

      if (response != null) {
        _invoice = GetInvoiceResponseModel.fromJson(response);
        log('Invoice fetched successfully: ${_invoice?.billNo}');

        if (showLoader) {
          _setLoading(false);
          LoaderOverlay.hide();
        }
        notifyListeners();
        return _invoice;
      } else {
        NotifySnackBar.show(
          "Failed to fetch invoice details",
          SnackBarType.Fail,
        );
        if (showLoader) {
          _setLoading(false);
          LoaderOverlay.hide();
        }
        return null;
      }
    } catch (e) {
      log('Error fetching invoice: $e');
      NotifySnackBar.show(
        "Error fetching invoice: ${e.toString()}",
        SnackBarType.Fail,
      );
      if (showLoader) {
        _setLoading(false);
        LoaderOverlay.hide();
      }
      return null;
    }
  }

  /// Clear invoice data
  void clearInvoice() {
    _invoice = null;
    notifyListeners();
  }
}
