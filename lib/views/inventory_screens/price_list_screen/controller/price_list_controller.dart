import 'dart:developer';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/views/inventory_screens/price_list_screen/model/price_list_model.dart';
import 'package:flutter/material.dart';

class PriceListController extends ChangeNotifier {
  // ==================== BRANCH STATE ====================
  int? _selectedBranchId;
  int? get selectedBranchId => _selectedBranchId;

  void setSelectedBranchId(int? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  // ==================== PRICE LIST STATE ====================
  List<PriceListItem> _priceLists = [];
  List<PriceListItem> get priceLists => _priceLists;

  bool _isPriceListLoading = false;
  bool get isPriceListLoading => _isPriceListLoading;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  // ==================== FETCH PRICE LISTS ====================
  Future<void> fetchPriceLists({required BuildContext context}) async {
    _isPriceListLoading = true;
    _priceLists = [];
    notifyListeners();
    try {
      String url = ApiEndpoint.priceList;
      if (_selectedBranchId != null) {
        url += '?branchId=$_selectedBranchId';
      }
      final response = await ApiProvider().get(url, requiresAuth: true);
      if (response != null && response is List) {
        _priceLists = PriceListItem.fromJsonList(response);
        log('PriceList: fetched ${_priceLists.length} price lists');
      }
    } catch (e) {
      log('PriceList fetchPriceLists error: $e');
    } finally {
      _isPriceListLoading = false;
      notifyListeners();
    }
  }

  // ==================== CREATE PRICE LIST ====================
  Future<bool> createPriceList({
    required BuildContext context,
    required String priceListName,
    required String adjustmentType,
    required double adjustmentValue,
    required String priceListType,
    required String baseValue,
    required String baseValueType,
  }) async {
    if (_selectedBranchId == null) return false;
    _isSubmitting = true;
    notifyListeners();
    try {
      final body = {
        'branchId': _selectedBranchId,
        'priceListName': priceListName,
        'baseValue': baseValue,
        'baseValueType': baseValueType,
        'adjustmentType': adjustmentType,
        'adjustmentValue': adjustmentValue,
        'priceListType': priceListType,
      };
      final response = await ApiProvider().post(
        ApiEndpoint.priceList,
        body: body,
        requiresAuth: true,
      );
      if (response != null) {
        log('PriceList: created successfully');
        await fetchPriceLists(context: context);
        return true;
      }
      return false;
    } catch (e) {
      log('PriceList createPriceList error: $e');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  // ==================== DELETE PRICE LIST ====================
  Future<bool> deletePriceList({
    required BuildContext context,
    required int id,
  }) async {
    try {
      final url = '${ApiEndpoint.deletePriceList}$id';
      final response = await ApiProvider().delete(url, requiresAuth: true);
      if (response != null) {
        _priceLists.removeWhere((p) => p.id == id);
        log('PriceList: deleted id=$id');
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      log('PriceList deletePriceList error: $e');
      return false;
    }
  }

  void reset() {
    _priceLists = [];
    _selectedBranchId = null;
    _isPriceListLoading = false;
    _isSubmitting = false;
  }
}
