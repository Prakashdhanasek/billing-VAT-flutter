import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:accounting_flutter/model/request_model/master_request_model/add_vender_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_vender_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class VenderController extends ChangeNotifier {
  bool _isLoading = true;
  List<GetVenderResponseModel> _allVendors = [];
  List<GetVenderResponseModel> _filteredVendors = [];
  String _searchQuery = '';

  // Getters
  bool get isLoading => _isLoading;
  List<GetVenderResponseModel> get filteredVendors => _filteredVendors;
  List<GetVenderResponseModel> get allVendors => _allVendors;
  String get searchQuery => _searchQuery;

  void resetData() {
    _isLoading = false;
    _allVendors = [];
    _filteredVendors = [];
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> getVendors({required BuildContext context}) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);

      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.vendors).get();
        _allVendors = rows.map((r) => GetVenderResponseModel(
          id: r.id,
          vendorCode: r.vendorCode,
          vendorName: r.vendorName,
          contactPerson: r.contactPerson,
          mobileNumber: r.mobileNumber,
          email: r.email,
          gstNumber: r.gstNumber,
          address: r.address,
          openingBalance: r.openingBalance.toInt(),
          currentBalance: r.currentBalance.toInt(),
          creditLimit: r.creditLimit.toInt(),
          bankName: r.bankName,
          accountNumber: r.accountNumber,
          ifscCode: r.ifscCode,
          vendorType: r.vendorType,
        )).toList();
        _filteredVendors = List.from(_allVendors);
        _setLoading(false);
        return;
      }

      ApiProvider apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getVendors,
        requiresAuth: true,
      );
      if (response != null && response is List) {
        _allVendors = response
            .map((item) => GetVenderResponseModel.fromJson(item))
            .toList();
        _filteredVendors = List.from(_allVendors);
        _setLoading(false);
        LoaderOverlay.hide();
      } else {
        _allVendors = [];
        _filteredVendors = [];
        _setLoading(false);
        NotifySnackBar.show("No vendors found", SnackBarType.Fail);
      }
    } catch (e) {
      _allVendors = [];
      _filteredVendors = [];
      _setLoading(false);
      NotifySnackBar.show(
        "Failed to fetch vendors: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Refresh vendors
  Future<void> refreshVendors({required BuildContext context}) async {
    await getVendors(context: context);
  }

  // Search vendors
  void searchVendors(String query) {
    _searchQuery = query.toLowerCase();
    if (_searchQuery.isEmpty) {
      _filteredVendors = List.from(_allVendors);
    } else {
      _filteredVendors = _allVendors
          .where(
            (vendor) =>
                (vendor.vendorName?.toLowerCase().contains(_searchQuery) ??
                    false) ||
                (vendor.vendorCode?.toLowerCase().contains(_searchQuery) ??
                    false) ||
                (vendor.contactPerson?.toLowerCase().contains(_searchQuery) ??
                    false) ||
                (vendor.email?.toLowerCase().contains(_searchQuery) ?? false),
          )
          .toList();
    }
    notifyListeners();
  }

  // Clear search
  void clearSearch() {
    _searchQuery = '';
    _filteredVendors = List.from(_allVendors);
    notifyListeners();
  }

  // Delete vendor
  Future<void> deleteVendor({
    required String vendorId,
    required BuildContext context,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        final id = int.tryParse(vendorId);
        if (id == null) return;
        final vendorDao = VendorDao(AppDatabase.instance);
        await vendorDao.deleteVendor(id);
        NotifySnackBar.show('Vendor deleted locally', SnackBarType.Success);
        await getVendors(context: context);
      } catch (e) {
        NotifySnackBar.show('Error deleting vendor: $e', SnackBarType.Fail);
      }
      return;
    }
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        '${ApiEndpoint.getVendors}/$vendorId',
        requiresAuth: true,
      );

      if (response != null) {
        NotifySnackBar.show(
          "Vendor deleted successfully",
          SnackBarType.Success,
        );
        _setLoading(false);
        await getVendors(context: context);
      } else {
        NotifySnackBar.show("Failed to delete vendor", SnackBarType.Fail);
        _setLoading(false);
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error deleting vendor: ${e.toString()}",
        SnackBarType.Fail,
      );
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  //Add vender
  Future<void> addVendor({
    required BuildContext context,
    required AddVenderRequestModel vendorData,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        LoaderOverlay.show(context);
        final vendorDao = VendorDao(AppDatabase.instance);

        // Generate VND001, VND002, ... series
        String code;
        final allVendors = await vendorDao.getAll();
        int maxNum = 0;
        for (final v in allVendors) {
          final vc = v.vendorCode;
          if (vc.startsWith('VND')) {
            final num = int.tryParse(vc.substring(3));
            if (num != null && num > maxNum) maxNum = num;
          }
        }
        code = 'VND${(maxNum + 1).toString().padLeft(3, '0')}';

        await vendorDao.insertVendor(VendorsCompanion(
          vendorCode: Value(code),
          vendorName: Value(vendorData.vendorName),
          contactPerson: Value(vendorData.contactPerson),
          mobileNumber: Value(vendorData.mobileNumber),
          email: Value(vendorData.email),
          gstNumber: Value(vendorData.gstNumber),
        ));
        NotifySnackBar.show('Vendor saved locally', SnackBarType.Success);
        await getVendors(context: context);
      } catch (e) {
        NotifySnackBar.show('Error saving vendor: $e', SnackBarType.Fail);
      } finally {
        LoaderOverlay.hide();
      }
      return;
    }
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.post(
        ApiEndpoint.addVendor,
        body: vendorData,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic> && (response.containsKey('error') || response.containsKey('message'))) {
        NotifySnackBar.show(response['error'] ?? response['message'], SnackBarType.Fail);
      } else if (response != null) {
        NotifySnackBar.show("Vendor added successfully", SnackBarType.Success);
        // Refresh vendors after adding a new one
        await getVendors(context: context);
      } else {
        NotifySnackBar.show("Failed to add vendor", SnackBarType.Fail);
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error adding vendor: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Update vendor
  Future<void> updateVendor({
    required BuildContext context,
    required String vendorId,
    required AddVenderRequestModel vendorData,
  }) async {
    if (OfflineManager.isOffline) {
      try {
        LoaderOverlay.show(context);
        final id = int.tryParse(vendorId);
        if (id == null) return;
        final vendorDao = VendorDao(AppDatabase.instance);
        await vendorDao.updateVendor(VendorsCompanion(
          id: Value(id),
          vendorName: Value(vendorData.vendorName),
          contactPerson: Value(vendorData.contactPerson),
          mobileNumber: Value(vendorData.mobileNumber),
          email: Value(vendorData.email),
          gstNumber: Value(vendorData.gstNumber),
        ));
        NotifySnackBar.show('Vendor updated locally', SnackBarType.Success);
        await getVendors(context: context);
      } catch (e) {
        NotifySnackBar.show('Error updating vendor: $e', SnackBarType.Fail);
      } finally {
        LoaderOverlay.hide();
      }
      return;
    }
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.getVendors}/$vendorId',
        body: vendorData,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic> && (response.containsKey('error') || response.containsKey('message'))) {
        NotifySnackBar.show(response['error'] ?? response['message'], SnackBarType.Fail);
      } else if (response != null) {
        NotifySnackBar.show(
          "Vendor updated successfully",
          SnackBarType.Success,
        );
        // Refresh vendors after updating
        await getVendors(context: context);
      } else {
        NotifySnackBar.show("Failed to update vendor", SnackBarType.Fail);
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error updating vendor: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }
}
