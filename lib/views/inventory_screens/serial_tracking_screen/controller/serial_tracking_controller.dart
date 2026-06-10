import 'dart:developer';

import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/inventory_screens/serial_tracking_screen/model/serial_tracking_model.dart';
import 'package:flutter/material.dart';

class SerialTrackingController extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  SerialTrackingResponse? _response;
  SerialTrackingResponse? get response => _response;

  List<SerialTrackingItem> get trackingItems => _response?.data ?? [];

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? id) {
    _selectedBranchId = id;
    notifyListeners();
  }

  void reset() {
    _response = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchSerialTracking({
    required BuildContext context,
    required String serialNumber,
  }) async {
    if (_selectedBranchId == null) {
      _errorMessage = 'Please select a branch';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final result = await apiProvider.get(
        '/api/Pos/serial-tracking/${Uri.encodeComponent(serialNumber)}?branchId=$_selectedBranchId',
        requiresAuth: true,
      );

      if (result != null && result is Map<String, dynamic>) {
        _response = SerialTrackingResponse.fromJson(result);
        if (!_response!.success || _response!.data.isEmpty) {
          _errorMessage = _response!.message ?? 'No records found for this serial number.';
        }
      } else {
        _errorMessage = 'No data found for this serial number';
        _response = null;
      }
    } catch (e) {
      log('Error fetching serial tracking: $e');
      _errorMessage = 'Failed to fetch serial tracking data';
      _response = null;
    }

    _isLoading = false;
    notifyListeners();
  }
}
