import 'dart:developer';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class ClearInvoiceController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<bool> bulkDeleteInvoices({
    required BuildContext context,
    required int branchId,
    required DateTime fromDate,
    required DateTime toDate,
    required int deleteInvoiceType,
  }) async {
    _isLoading = true;
    LoaderOverlay.show(context);
    notifyListeners();
    try {
      final body = {
        "branchId": branchId,
        "fromDate": fromDate.toIso8601String(),
        "toDate": toDate.toIso8601String(),
        "deleteInvoiceType": deleteInvoiceType,
      };

      log("Clear Invoice Request: $body");

      final response = await ApiProvider().post(
        "/api/Invoice/bulk-delete",
        body: body,
        requiresAuth: true,
      );

      if (response != null) {
        NotifySnackBar.show("Invoices cleared successfully", SnackBarType.Success);
        return true;
      } else {
        NotifySnackBar.show("Failed to clear invoices", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Clear Invoice Error: $e");
      NotifySnackBar.show(e.toString(), SnackBarType.Fail);
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }
}
