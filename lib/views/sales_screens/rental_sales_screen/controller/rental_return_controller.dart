import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/sales_screens/rental_sales_screen/model/rental_return_model.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RentalReturnController extends ChangeNotifier {
  bool _isLoading = false;
  RentalReturnDetail? _rentalDetail;
  int? _selectedBranchId;

  bool get isLoading => _isLoading;
  RentalReturnDetail? get rentalDetail => _rentalDetail;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  void resetData() {
    _isLoading = false;
    _rentalDetail = null;
    notifyListeners();
  }

  Future<void> fetchRentalByReference({
    required BuildContext context,
    required String referenceNo,
  }) async {
    if (_selectedBranchId == null) {
      NotifySnackBar.show('Please select a branch', SnackBarType.Fail);
      return;
    }

    if (referenceNo.trim().isEmpty) {
      NotifySnackBar.show('Please enter a reference number', SnackBarType.Fail);
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final endpoint =
          '${ApiEndpoint.createRentalSale}/${referenceNo.trim()}?branchId=$_selectedBranchId';

      final response = await ApiProvider().get(endpoint, requiresAuth: true);

      if (response != null && response is Map<String, dynamic>) {
        _rentalDetail = RentalReturnDetail.fromJson(response);
      } else {
        _rentalDetail = null;
        NotifySnackBar.show('No rental found for this reference', SnackBarType.Fail);
      }
    } catch (_) {
      _rentalDetail = null;
      NotifySnackBar.show('Failed to fetch rental details', SnackBarType.Fail);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> submitReturn({
    required BuildContext context,
    required DateTime returnDate,
    required String returnTime,
    required double discountAmount,
    required double balanceDue,
    required double excessAmount,
    required String status,
    String? paymentMethod,
    List<Map<String, dynamic>> paymentDetails = const [],
    String? excessAmountVoucher,
    double voucherAmount = 0,
  }) async {
    if (_rentalDetail == null) {
      NotifySnackBar.show('No rental data to return', SnackBarType.Fail);
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final detail = _rentalDetail!;
      final endpoint = '${ApiEndpoint.createRentalSale}/${detail.id}';

      final body = {
        'customerId': detail.customerId,
        'branchId': detail.branchId,
        'items': detail.items?.map((item) => {
          'itemId': item.itemId,
          'quantity': item.quantity,
          'rate': item.rate,
          'discountPercent': item.discountPercent,
          'tax': item.tax,
          'amount': item.amount,
          'gstType': item.gstType,
          'variantId': item.variantId,
          'multiplier': item.multiplier,
          'serialNumbers': item.serialNumbers,
        }).toList() ?? [],
        'billDate': detail.billDate,
        'advancepaymentAmount': detail.advancePaymentAmount,
        'advancepaymentMethod': detail.advancePaymentMethod,
        'advancepaymentDetails': detail.advancePaymentDetails?.map((p) => {
          'paymentMethod': p.paymentMethod,
          'amount': p.amount,
        }).toList() ?? [],
        'returnDate': returnDate.toIso8601String(),
        'returnTime': returnTime,
        'discountAmount': discountAmount,
        'balanceDue': balanceDue,
        'excessAmount': excessAmount,
        'excessAmountVoucher': excessAmountVoucher,
        'voucherAmount': voucherAmount,
        'paymentMethod': paymentMethod,
        'paymentDetails': paymentDetails,
        'subtotal': detail.subtotal,
        'tax': detail.tax,
        'total': detail.total,
        'taxType': detail.taxType,
        'saleType': detail.saleType,
        'status': status,
      };

      final response = await ApiProvider().put(endpoint, body: body, requiresAuth: true);

      if (response != null) {
        NotifySnackBar.show('Rental return submitted successfully', SnackBarType.Success);
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        NotifySnackBar.show('Failed to submit rental return', SnackBarType.Fail);
      }
    } catch (_) {
      NotifySnackBar.show('Failed to submit rental return', SnackBarType.Fail);
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
