import 'dart:developer';

import 'package:accounting_flutter/model/response_model/admin_online_order_detail_model.dart';
import 'package:accounting_flutter/model/response_model/admin_online_order_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class AdminOnlineOrdersController extends ChangeNotifier {
  List<AdminOnlineOrder> _orders = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  String? _selectedStatus;

  int _currentPage = 1;
  int _totalPages = 1;
  static const int _pageSize = 20;

  AdminOnlineOrderDetail? _orderDetail;
  bool _isDetailLoading = false;
  String? _detailErrorMessage;

  List<AdminOnlineOrder> get orders => _orders;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;
  String? get selectedStatus => _selectedStatus;
  bool get hasMorePages => _currentPage < _totalPages;

  AdminOnlineOrderDetail? get orderDetail => _orderDetail;
  bool get isDetailLoading => _isDetailLoading;
  String? get detailErrorMessage => _detailErrorMessage;

  Future<void> fetchOrders({String? status}) async {
    _selectedStatus = status;
    _currentPage = 1;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final queryParams = <String>[];
      if (status != null && status.isNotEmpty) {
        queryParams.add('status=$status');
      }
      queryParams.add('page=1');
      queryParams.add('pageSize=$_pageSize');

      final endpoint =
          '${ApiEndpoint.adminOnlineOrders}?${queryParams.join('&')}';
      final response = await apiProvider.get(
        endpoint,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final items = response['items'] as List? ?? [];
        _orders = items
            .map((e) => AdminOnlineOrder.fromJson(e as Map<String, dynamic>))
            .toList();
        _currentPage = response['page'] as int? ?? 1;
        _totalPages = response['totalPages'] as int? ?? 1;
      } else if (response != null && response is List) {
        _orders = response
            .map((e) => AdminOnlineOrder.fromJson(e as Map<String, dynamic>))
            .toList();
        _totalPages = 1;
      } else {
        _orders = [];
      }
    } catch (e) {
      log('Fetch admin online orders error: $e');
      _errorMessage = 'Failed to load orders';
      _orders = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreOrders() async {
    if (_isLoadingMore || !hasMorePages) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final nextPage = _currentPage + 1;
      final queryParams = <String>[];
      if (_selectedStatus != null && _selectedStatus!.isNotEmpty) {
        queryParams.add('status=$_selectedStatus');
      }
      queryParams.add('page=$nextPage');
      queryParams.add('pageSize=$_pageSize');

      final endpoint =
          '${ApiEndpoint.adminOnlineOrders}?${queryParams.join('&')}';
      final response = await apiProvider.get(
        endpoint,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final items = response['items'] as List? ?? [];
        final newOrders = items
            .map((e) => AdminOnlineOrder.fromJson(e as Map<String, dynamic>))
            .toList();
        _orders.addAll(newOrders);
        _currentPage = response['page'] as int? ?? nextPage;
        _totalPages = response['totalPages'] as int? ?? _totalPages;
      }
    } catch (e) {
      log('Load more orders error: $e');
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> fetchOrderDetail(int id) async {
    _orderDetail = null;
    _isDetailLoading = true;
    _detailErrorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.adminOnlineOrders}/$id',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        _orderDetail = AdminOnlineOrderDetail.fromJson(response);
      }
    } catch (e) {
      log('Fetch admin online order detail error: $e');
      _detailErrorMessage = 'Failed to load order details';
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  bool _isStatusUpdating = false;
  bool get isStatusUpdating => _isStatusUpdating;

  bool _isConverting = false;
  bool get isConverting => _isConverting;

  /// [status] is the integer value: 0=Pending,1=Confirmed,2=Processing,
  /// 3=OutForDelivery,4=Delivered,5=Cancelled
  Future<bool> updateOrderStatus(int orderId, int status) async {
    _isStatusUpdating = true;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.put(
        '${ApiEndpoint.adminOnlineOrders}/$orderId/status',
        body: {'status': status},
        requiresAuth: true,
      );

      if (response != null) {
        final message = response['message'] as String? ?? 'Status updated';
        NotifySnackBar.show(message, SnackBarType.Success);
        // Refresh the detail so the card reflects the new status
        await fetchOrderDetail(orderId);
        return true;
      }
      return false;
    } catch (e) {
      log('Update order status error: $e');
      NotifySnackBar.show('Failed to update order status', SnackBarType.Fail);
      return false;
    } finally {
      _isStatusUpdating = false;
      notifyListeners();
    }
  }

  Future<String?> convertToPos(int orderId) async {
    _isConverting = true;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.post(
        '${ApiEndpoint.adminOnlineOrders}/$orderId/convert-to-pos',
        body: {},
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        final billNo = response['billNo'] as String?;
        final message = response['message'] as String? ?? 'Converted to POS sale';
        NotifySnackBar.show(message, SnackBarType.Success);
        await fetchOrderDetail(orderId);
        return billNo;
      }
      return null;
    } catch (e) {
      log('Convert to POS error: $e');
      NotifySnackBar.show('Failed to convert order to POS sale', SnackBarType.Fail);
      return null;
    } finally {
      _isConverting = false;
      notifyListeners();
    }
  }
}
