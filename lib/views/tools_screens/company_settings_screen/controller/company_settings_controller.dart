import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class CompanySettingsController extends ChangeNotifier {

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Reset all data (call on logout to prevent stale tenant data)
  void resetData() {
    _getStoreDetails = [];
    _getBranchDetails = [];
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  //---------api get GetStoreDetails----------

  List<GetStoreDetails> _getStoreDetails = [];
  List<GetStoreDetails> get getStoreDetails => _getStoreDetails;

  Future<void> fetchStoreDetails({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getStoreDetails = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      // Offline mode: read directly from local DB
      if (OfflineManager.isOffline) {
        final dao = StoreDataDao(AppDatabase.instance);
        var store = await dao.getFirstStore();

        // If store was never synced, seed a minimal record from SecureStorage
        if (store == null) {
          final storedId = await SecureStorage.getStoreId();
          final storedName = await SecureStorage.getStoreName();
          if (storedId != null && storedId.isNotEmpty) {
            final id = int.tryParse(storedId);
            if (id != null) {
              await dao.insertStore(StoresCompanion(
                id: Value(id),
                adminId: const Value(''),
                storeName: Value(storedName ?? ''),
                state: const Value(''),
                createdAt: Value(DateTime.now()),
                updatedAt: Value(DateTime.now()),
              ));
              store = await dao.getFirstStore();
            }
          }
        }

        if (store != null) {
          _getStoreDetails = [GetStoreDetails(
            id: store.id,
            adminId: store.adminId,
            storeName: store.storeName,
            businessType: store.businessType,
            phone: store.phone,
            email: store.email,
            address: store.address,
            city: store.city,
            state: store.state,
            gstin: store.gstin,
            logo: store.logo,
            createdAt: store.createdAt,
            updatedAt: store.updatedAt,
          )];
        }
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        return;
      }

      // Always try API first, fall back to local DB on failure
      bool fetchedFromApi = false;

      // Silent connectivity check — avoids ApiProvider's snackbar
      bool hasInternet = false;
      try {
        final result = await InternetAddress.lookup('www.google.com');
        hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {}

      if (hasInternet) {
        try {
          final apiProvider = ApiProvider();
          final storeId = await SecureStorage.getStoreId();

          if (storeId != null && storeId.isNotEmpty) {
            final response = await apiProvider.get(
              "/api/StoreSetup/$storeId",
              requiresAuth: true,
            );
            if (response != null) {
              _getStoreDetails = [GetStoreDetails.fromJson(
                response is Map<String, dynamic> ? response : Map<String, dynamic>.from(response),
              )];
              fetchedFromApi = true;
            }
          } else {
            final response = await apiProvider.get("/api/StoreSetup", requiresAuth: true);
            if (response != null) {
              final jsonString = jsonEncode(response);
              _getStoreDetails = getStoreDetailsFromJson(jsonString);
              fetchedFromApi = true;
            }
          }
        } catch (e) {
          log('API fetch failed for store details, falling back to local DB: $e');
        }
      }

      // Save to local DB if fetched from API
      if (fetchedFromApi && _getStoreDetails.isNotEmpty) {
        await _saveStoreToLocalDb(_getStoreDetails.first);
      }

      // Fall back to local DB if API failed
      if (!fetchedFromApi) {
        final dao = StoreDataDao(AppDatabase.instance);
        final store = await dao.getFirstStore();
        if (store != null) {
          _getStoreDetails = [GetStoreDetails(
            id: store.id,
            adminId: store.adminId,
            storeName: store.storeName,
            businessType: store.businessType,
            phone: store.phone,
            email: store.email,
            address: store.address,
            city: store.city,
            state: store.state,
            gstin: store.gstin,
            logo: store.logo,
            createdAt: store.createdAt,
            updatedAt: store.updatedAt,
          )];
        }
      }

      log("_getStoreDetails count ---> ${_getStoreDetails.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getStoreDetails error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<void> _saveStoreToLocalDb(GetStoreDetails store) async {
    try {
      if (store.id == null) return;
      final dao = StoreDataDao(AppDatabase.instance);
      await dao.insertStore(StoresCompanion(
        id: Value(store.id!),
        adminId: Value(store.adminId ?? ''),
        storeName: Value(store.storeName ?? ''),
        businessType: Value(store.businessType),
        phone: Value(store.phone),
        email: Value(store.email),
        address: Value(store.address),
        city: Value(store.city),
        state: Value(store.state ?? ''),
        gstin: Value(store.gstin),
        logo: Value(store.logo),
        createdAt: Value(store.createdAt ?? DateTime.now()),
        updatedAt: Value(store.updatedAt ?? DateTime.now()),
      ));
      // Re-cache logo for offline thermal printing
      await _refreshLogoCache(store.logo);
    } catch (e) {
      log('Error saving store to local DB: $e');
    }
  }

  /// Download and cache the store logo so it's available offline for thermal printing.
  Future<void> _refreshLogoCache(String? logoPath) async {
    if (logoPath == null || logoPath.isEmpty) return;
    // Local file paths don't need caching — they're already on disk
    if (logoPath.startsWith('/')) return;
    try {
      final fullUrl = logoPath.startsWith('http')
          ? logoPath
          : '${ApiEndpoint.baseUrl}$logoPath';
      await DefaultCacheManager().downloadFile(fullUrl);
      log('CompanySettingsController: Logo cached for offline use');
    } catch (e) {
      log('CompanySettingsController: Logo cache error — $e');
    }
  }

  //---------api get GetBranchDetails----------

  List<GetBranchDetails> _getBranchDetails = [];
  List<GetBranchDetails> get getBranchDetails => _getBranchDetails;

  Future<void> fetchBranchDetails({required BuildContext context}) async {
    _isLoading = true;
    _errorMessage = null;
    _getBranchDetails = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      // Offline mode: read directly from local DB
      if (OfflineManager.isOffline) {
        final dao = StoreDataDao(AppDatabase.instance);
        final rows = await dao.getAllBranches();
        final branches = rows.map((r) => Branch(
          id: r.id,
          storeId: r.storeId,
          branchName: r.branchName,
          branchType: r.branchType,
          status: r.status,
          address: r.address,
          city: r.city,
          state: r.state,
          pincode: r.pincode,
          regionalLanguage: r.regionalLanguage,
          invoicePrefix: r.invoicePrefix,
          invoiceLastNumber: r.invoiceLastNumber,
          localSalesInvoicePrefix: r.localSalesInvoicePrefix,
          localSalesInvoiceLastNumber: r.localSalesInvoiceLastNumber,
          tableCount: r.tableCount,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        )).toList();
        _getBranchDetails = [GetBranchDetails(branches: branches)];
        _isLoading = false;
        LoaderOverlay.hide();
        notifyListeners();
        return;
      }

      // Always try API first, fall back to local DB on failure
      bool fetchedFromApi = false;

      // Silent connectivity check — avoids ApiProvider's snackbar
      bool hasInternet = false;
      try {
        final result = await InternetAddress.lookup('www.google.com');
        hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      } catch (_) {}

      if (hasInternet) {
        try {
          final apiProvider = ApiProvider();
          final response = await apiProvider.get("/api/Branch", requiresAuth: true);

          if (response != null) {
            final jsonString = jsonEncode(response);
            _getBranchDetails = [getBranchDetailsFromJson(jsonString)];
            fetchedFromApi = true;
          }
        } catch (e) {
          log('API fetch failed for branch details, falling back to local DB: $e');
        }
      }

      // Save to local DB if fetched from API
      if (fetchedFromApi && _getBranchDetails.isNotEmpty && _getBranchDetails.first.branches != null) {
        await _saveBranchesToLocalDb(_getBranchDetails.first.branches!);
      }

      // Fall back to local DB if API failed
      if (!fetchedFromApi) {
        final dao = StoreDataDao(AppDatabase.instance);
        final rows = await dao.getAllBranches();
        final branches = rows.map((r) => Branch(
          id: r.id,
          storeId: r.storeId,
          branchName: r.branchName,
          branchType: r.branchType,
          status: r.status,
          address: r.address,
          city: r.city,
          state: r.state,
          pincode: r.pincode,
          regionalLanguage: r.regionalLanguage,
          invoicePrefix: r.invoicePrefix,
          invoiceLastNumber: r.invoiceLastNumber,
          localSalesInvoicePrefix: r.localSalesInvoicePrefix,
          localSalesInvoiceLastNumber: r.localSalesInvoiceLastNumber,
          tableCount: r.tableCount,
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        )).toList();
        _getBranchDetails = [GetBranchDetails(branches: branches)];
      }

      log("_getBranchDetails count ---> ${_getBranchDetails.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getBranchDetails error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<void> _saveBranchesToLocalDb(List<Branch> branches) async {
    try {
      final dao = StoreDataDao(AppDatabase.instance);
      final companions = branches.where((b) => b.id != null).map((b) => BranchesCompanion(
        id: Value(b.id!),
        storeId: Value(b.storeId),
        branchName: Value(b.branchName),
        branchType: Value(b.branchType),
        status: Value(b.status),
        address: Value(b.address),
        city: Value(b.city),
        state: Value(b.state),
        pincode: Value(b.pincode),
        regionalLanguage: Value(b.regionalLanguage),
        invoicePrefix: Value(b.invoicePrefix),
        invoiceLastNumber: Value(b.invoiceLastNumber ?? 0),
        localSalesInvoicePrefix: Value(b.localSalesInvoicePrefix),
        localSalesInvoiceLastNumber: Value(b.localSalesInvoiceLastNumber ?? 0),
        tableCount: Value(b.tableCount ?? 0),
        createdAt: Value(b.createdAt ?? DateTime.now()),
        updatedAt: Value(b.updatedAt ?? DateTime.now()),
      )).toList();
      await dao.insertAllBranches(companions);
    } catch (e) {
      log('Error saving branches to local DB: $e');
    }
  }

  //-------- Update Store

  Future<void> updateStore({
    required BuildContext context,
    required int id,
    required String storeName,
    required String businessType,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String gstin,
    File? logo,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      // Check connectivity
      bool hasInternet = false;
      if (!OfflineManager.isOffline) {
        try {
          final result = await InternetAddress.lookup('www.google.com');
          hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        } catch (_) {}
      }

      // Save logo locally if provided
      String? localLogoPath;
      if (logo != null) {
        try {
          final appDir = await getApplicationDocumentsDirectory();
          final logoDir = Directory('${appDir.path}/store_logos');
          if (!await logoDir.exists()) {
            await logoDir.create(recursive: true);
          }
          final ext = p.extension(logo.path).isNotEmpty ? p.extension(logo.path) : '.jpg';
          final destPath = '${logoDir.path}/store_${id}_logo$ext';
          await logo.copy(destPath);
          localLogoPath = destPath;
        } catch (e) {
          log("Failed to save logo locally: $e");
        }
      }

      // Save to local DB
      final dao = StoreDataDao(AppDatabase.instance);
      await dao.updateStore(StoresCompanion(
        id: Value(id),
        storeName: Value(storeName),
        businessType: Value(businessType),
        phone: Value(phone),
        email: Value(email),
        address: Value(address),
        city: Value(city),
        state: Value(state),
        gstin: Value(gstin),
        logo: localLogoPath != null ? Value(localLogoPath) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ));

      if (!hasInternet) {
        NotifySnackBar.show('Company info saved locally', SnackBarType.Success);
        return;
      }

      // Push to API
      final apiProvider = ApiProvider();
      final formData = FormData.fromMap({
        "StoreName": storeName,
        "BusinessType": businessType,
        "Phone": phone,
        "Email": email,
        "Address": address,
        "City": city,
        "State": state,
        "GSTIN": gstin,
        if (logo != null)
          "Logo": await MultipartFile.fromFile(
            logo.path,
            filename: logo.path.split('/').last,
          ),
      });

      final response = await apiProvider.putFormData(
        "/api/StoreSetup/$id",
        formData: formData,
        requiresAuth: true,
      );
      log("Update Store response ---> ${jsonEncode(response)}");

      // Cache server logo for offline use, but keep local file path in DB
      // so offline mode can always load it from disk
      if (response is Map<String, dynamic>) {
        final serverLogo = response['logo']?.toString();
        if (serverLogo != null && serverLogo.isNotEmpty) {
          await _refreshLogoCache(serverLogo);
          // Only overwrite DB logo with server URL if we don't have a local copy
          if (localLogoPath == null) {
            await dao.updateStore(StoresCompanion(
              id: Value(id),
              logo: Value(serverLogo),
            ));
          }
        }
      }

      NotifySnackBar.show('Store updated successfully', SnackBarType.Success);
    } catch (e) {
      _errorMessage = e.toString();
      log("Update Store error ---> $_errorMessage");
      NotifySnackBar.show('Error updating store', SnackBarType.Fail);
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //-------- Update Bulk Branch

  Future<void> updateBulkBranch({
    required BuildContext context,
    required List<Map<String, dynamic>> branches,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      // Check connectivity
      bool hasInternet = false;
      if (!OfflineManager.isOffline) {
        try {
          final result = await InternetAddress.lookup('www.google.com');
          hasInternet = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
        } catch (_) {}
      }

      // Save to local DB
      final dao = StoreDataDao(AppDatabase.instance);
      for (final b in branches) {
        final id = b['id'];
        if (id == null) continue;
        await dao.updateBranch(BranchesCompanion(
          id: Value(id is int ? id : int.parse(id.toString())),
          branchName: b['branchName'] != null ? Value(b['branchName'].toString()) : const Value.absent(),
          address: b['address'] != null ? Value(b['address'].toString()) : const Value.absent(),
          state: b['state'] != null ? Value(b['state'].toString()) : const Value.absent(),
          pincode: b['pincode'] != null ? Value(b['pincode'].toString()) : const Value.absent(),
          regionalLanguage: b['regionalLanguage'] != null ? Value(b['regionalLanguage'].toString()) : const Value.absent(),
          invoicePrefix: b['invoicePrefix'] != null ? Value(b['invoicePrefix'].toString()) : const Value.absent(),
          invoiceLastNumber: b['invoiceLastNumber'] != null ? Value(b['invoiceLastNumber'] is int ? b['invoiceLastNumber'] : int.tryParse(b['invoiceLastNumber'].toString()) ?? 0) : const Value.absent(),
          localSalesInvoicePrefix: b['localSalesInvoicePrefix'] != null ? Value(b['localSalesInvoicePrefix'].toString()) : const Value.absent(),
          localSalesInvoiceLastNumber: b['localSalesInvoiceLastNumber'] != null ? Value(b['localSalesInvoiceLastNumber'] is int ? b['localSalesInvoiceLastNumber'] : int.tryParse(b['localSalesInvoiceLastNumber'].toString()) ?? 0) : const Value.absent(),
          tableCount: b['tableCount'] != null ? Value(b['tableCount'] is int ? b['tableCount'] : int.tryParse(b['tableCount'].toString()) ?? 0) : const Value.absent(),
          updatedAt: Value(DateTime.now()),
        ));
      }

      if (!hasInternet) {
        NotifySnackBar.show('Shop info saved locally', SnackBarType.Success);
        return;
      }

      // Push to API
      final apiProvider = ApiProvider();
      final body = {"branches": branches};
      final response = await apiProvider.put(
        "/api/Branch/bulk",
        body: body,
        requiresAuth: true,
      );
      log("Update Bulk Branch response ---> ${jsonEncode(response)}");

      NotifySnackBar.show('Branches updated successfully', SnackBarType.Success);
    } catch (e) {
      _errorMessage = e.toString();
      log("Update Bulk Branch error ---> $_errorMessage");
      NotifySnackBar.show('Error updating branches', SnackBarType.Fail);
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  //-------- Create Branch (Add Shop)

  Future<bool> createBranch({
    required BuildContext context,
    required int storeId,
    required String adminId,
    required String branchName,
    String status = 'Active',
    String address = '',
    String state = '',
    String pincode = '',
    String regionalLanguage = '',
    String invoicePrefix = '',
    int invoiceLastNumber = 0,
    String localSalesInvoicePrefix = '',
    int localSalesInvoiceLastNumber = 0,
    int tableCount = 0,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        // Save locally and seed default ledgers for the new branch
        final db = AppDatabase.instance;
        final newBranchId = await db.into(db.branches).insert(BranchesCompanion(
          storeId: Value(storeId),
          adminId: Value(adminId),
          branchName: Value(branchName),
          status: Value(status),
          address: Value(address),
          state: Value(state),
          pincode: Value(pincode),
          regionalLanguage: Value(regionalLanguage),
          invoicePrefix: Value(invoicePrefix),
          invoiceLastNumber: Value(invoiceLastNumber),
          localSalesInvoicePrefix: Value(localSalesInvoicePrefix),
          localSalesInvoiceLastNumber: Value(localSalesInvoiceLastNumber),
          tableCount: Value(tableCount),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ));

        // Seed default ledgers for the new branch
        // Use large negative IDs offset by branchId to avoid conflicts
        final idOffset = newBranchId * -100;
        final defaultLedgers = <LedgersCompanion>[
          LedgersCompanion(id: Value(idOffset - 1), ledgerCode: const Value('CASH'), title: const Value('Cash'), accountGroupId: const Value(-1), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 2), ledgerCode: const Value('BANK'), title: const Value('Bank'), accountGroupId: const Value(-2), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 3), ledgerCode: const Value('SALES'), title: const Value('Sales'), accountGroupId: const Value(-3), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 4), ledgerCode: const Value('PURCHASE'), title: const Value('Purchase'), accountGroupId: const Value(-4), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 5), ledgerCode: const Value('CUSTOMER'), title: const Value('Customer'), accountGroupId: const Value(-5), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 6), ledgerCode: const Value('VENDOR'), title: const Value('Vendor'), accountGroupId: const Value(-6), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 7), ledgerCode: const Value('GST_COLLECTED'), title: const Value('GST Collected'), accountGroupId: const Value(-7), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 8), ledgerCode: const Value('SGST_COLLECTED'), title: const Value('SGST Collected'), accountGroupId: const Value(-7), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 9), ledgerCode: const Value('PURCHASE_RETURN'), title: const Value('Purchase Return'), accountGroupId: const Value(-4), branchId: Value(newBranchId), storeId: Value(storeId)),
          LedgersCompanion(id: Value(idOffset - 10), ledgerCode: const Value('SALES_RETURN'), title: const Value('Sales Return'), accountGroupId: const Value(-3), branchId: Value(newBranchId), storeId: Value(storeId)),
        ];
        await db.batch((batch) {
          batch.insertAllOnConflictUpdate(db.ledgers, defaultLedgers);
        });
        log('Seeded ${defaultLedgers.length} default ledgers for new branch $newBranchId');

        NotifySnackBar.show('Branch saved locally', SnackBarType.Success);
      } else {
        final apiProvider = ApiProvider();
        final body = {
          "storeId": storeId,
          "adminId": adminId,
          "branchName": branchName,
          "status": status,
          "address": address,
          "state": state,
          "pincode": pincode,
          "regionalLanguage": regionalLanguage,
          "invoicePrefix": invoicePrefix,
          "invoiceLastNumber": invoiceLastNumber,
          "localSalesInvoicePrefix": localSalesInvoicePrefix,
          "localSalesInvoiceLastNumber": localSalesInvoiceLastNumber,
          "tableCount": tableCount,
        };

        final response = await apiProvider.post(
          "/api/Branch",
          body: body,
          requiresAuth: true,
        );
        log("Create Branch response ---> ${jsonEncode(response)}");
      }

      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      log("Create Branch error ---> $_errorMessage");
      return false;
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

}