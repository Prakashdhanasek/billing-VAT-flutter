import 'dart:convert';
import 'dart:developer';

import 'package:drift/drift.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/category_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/customer_vendor_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/dao/quotation_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';

/// Downloads all master data from the API and stores it into the local Drift DB.
/// Called once after an offline-plan user logs in (while internet is available).
class InitialSyncService {
  final AppDatabase _db;
  final ApiProvider _api;

  late final CategoryDao _categoryDao;
  late final ItemDao _itemDao;
  late final ItemVariantDao _itemVariantDao;
  late final CustomerDao _customerDao;
  late final VendorDao _vendorDao;
  late final StoreDataDao _storeDataDao;
  late final AreaDao _areaDao;

  InitialSyncService({AppDatabase? db, ApiProvider? api})
      : _db = db ?? AppDatabase.instance,
        _api = api ?? ApiProvider() {
    _categoryDao = CategoryDao(_db);
    _itemDao = ItemDao(_db);
    _itemVariantDao = ItemVariantDao(_db);
    _customerDao = CustomerDao(_db);
    _vendorDao = VendorDao(_db);
    _storeDataDao = StoreDataDao(_db);
    _areaDao = AreaDao(_db);
  }

  /// Run the full initial sync. Returns true on success.
  Future<bool> syncAll() async {
    try {
      log('InitialSyncService: Starting full sync...');

      await syncUserProfile();
      await syncStoreDetails();
      await preCacheStoreLogo();
      await syncCategories();
      await syncItems();
      await preCacheItemImages();
      await syncCustomers();
      await syncAreas();
      await syncVendors();
      await syncSalesmen();
      await syncManufacturers();
      await syncBranches();
      await syncLedgers();
      await syncAccountGroups();
      await seedDefaultLedgers();
      await syncOrderTypes();
      await syncQuotations();
      await syncUserModules();
      await syncPermissions();
      await syncReceiptSettings();

      log('InitialSyncService: Full sync completed successfully.');
      return true;
    } catch (e) {
      log('InitialSyncService: Sync failed — $e');
      return false;
    }
  }

  Future<void> syncUserProfile() async {
    try {
      final response = await _api.get('/api/Account/me', requiresAuth: true);
      if (response != null && response is Map<String, dynamic>) {
        final email = response['email']?.toString() ?? '';
        final phone = response['phone']?.toString() ?? '';
        final fullName = response['fullName']?.toString() ?? '';
        if (email.isNotEmpty) await SecureStorage.storeUserEmail(email);
        if (phone.isNotEmpty) await SecureStorage.storeUserPhone(phone);
        if (fullName.isNotEmpty) await SecureStorage.storeUserName(fullName);
        final storeName = response['storeName']?.toString() ?? '';
        if (storeName.isNotEmpty) await SecureStorage.storeStoreName(storeName);
        final modulesList = response['modules'];
        if (modulesList is List && modulesList.isNotEmpty) {
          await SecureStorage.storeUserModules(modulesList.map((m) => m.toString()).toList());
        }
        log('syncUserProfile: email=$email, phone=$phone');
      }
    } catch (e) {
      log('syncUserProfile error: $e');
    }
  }

  // ── Store Details ──
  Future<void> syncStoreDetails() async {
    try {
      final storeId = await SecureStorage.getStoreId();
      dynamic response;

      if (storeId != null && storeId.isNotEmpty) {
        response = await _api.get('/api/StoreSetup/$storeId', requiresAuth: true);
      } else {
        response = await _api.get('/api/StoreSetup', requiresAuth: true);
      }

      if (response == null) return;

      // API may return a single object or a list
      final Map<String, dynamic> json;
      if (response is List && response.isNotEmpty) {
        json = response.first is Map<String, dynamic>
            ? response.first
            : Map<String, dynamic>.from(response.first);
      } else if (response is Map<String, dynamic>) {
        json = response;
      } else {
        return;
      }

      final id = json['id'];
      if (id == null) return;

      await _storeDataDao.insertStore(StoresCompanion(
        id: Value(id is int ? id : int.parse(id.toString())),
        adminId: Value(json['adminId']?.toString() ?? ''),
        storeName: Value(json['storeName']?.toString() ?? ''),
        businessType: Value(json['businessType']?.toString()),
        phone: Value(json['phone']?.toString()),
        email: Value(json['email']?.toString()),
        address: Value(json['address']?.toString()),
        city: Value(json['city']?.toString()),
        state: Value(json['state']?.toString() ?? ''),
        gstin: Value(json['gstin']?.toString()),
        logo: Value(json['logo']?.toString()),
        createdAt: Value(DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now()),
        updatedAt: Value(DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now()),
      ));

      // Also persist storeId in SecureStorage if not already set
      if (storeId == null || storeId.isEmpty) {
        await SecureStorage.storeStoreId(id.toString());
      }

      log('InitialSyncService: Synced store details (id=$id)');
    } catch (e) {
      log('InitialSyncService: Store details sync error — $e');
    }
  }

  /// Pre-cache the store logo so it's available for offline thermal printing.
  Future<void> preCacheStoreLogo() async {
    try {
      final store = await _storeDataDao.getFirstStore();
      final logo = store?.logo;
      if (logo == null || logo.isEmpty) return;

      final String fullUrl;
      if (logo.startsWith('http')) {
        fullUrl = logo;
      } else if (logo.startsWith('/')) {
        // Server-relative path like /uploads/storeLogo/logo.png
        fullUrl = '${ApiEndpoint.baseUrl}$logo';
      } else {
        fullUrl = '${ApiEndpoint.baseUrl}/$logo';
      }

      await DefaultCacheManager().downloadFile(fullUrl);
      log('InitialSyncService: Pre-cached store logo');
    } catch (e) {
      log('InitialSyncService: Store logo pre-cache error — $e');
    }
  }

  // ── Categories ──
  Future<void> syncCategories() async {
    try {
      final response = await _api.get(ApiEndpoint.posCategories);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <CategoriesCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(CategoriesCompanion(
          id: Value(id is int ? id : int.parse(id.toString())),
          categoryCode: Value(json['categoryCode']?.toString() ?? ''),
          categoryName: Value(json['categoryName']?.toString() ?? ''),
          storeId: Value(json['storeId'] is int ? json['storeId'] : null),
        ));
      }

      await _categoryDao.insertAll(companions);
      log('InitialSyncService: Synced ${companions.length} categories');
    } catch (e) {
      log('InitialSyncService: Category sync error — $e');
    }
  }

  // ── Items (paginated) ──
  Future<void> syncItems() async {
    try {
      int page = 1;
      const pageSize = 100;
      int totalSynced = 0;

      while (true) {
        final response = await _api.get(
          '${ApiEndpoint.getItems}?page=$page&pageSize=$pageSize',
        );
        if (response == null) break;

        final dataList = response['data'] as List? ?? [];
        if (dataList.isEmpty) break;

        final itemCompanions = <ItemsCompanion>[];
        final variantCompanions = <ItemVariantsCompanion>[];

        for (final json in dataList) {
          if (json is! Map<String, dynamic>) continue;
          final id = json['id'];
          if (id == null) continue;

          itemCompanions.add(_mapItem(json));

          // Variants
          final variants = json['variants'] as List?;
          if (variants != null) {
            for (final v in variants) {
              if (v is! Map<String, dynamic>) continue;
              variantCompanions.add(_mapItemVariant(v, id));
            }
          }
        }

        await _itemDao.insertAll(itemCompanions);
        if (variantCompanions.isNotEmpty) {
          await _itemVariantDao.insertAll(variantCompanions);
        }

        totalSynced += dataList.length;

        final hasNext = response['hasNextPage'] ?? false;
        if (!hasNext) break;
        page++;
      }

      log('InitialSyncService: Synced $totalSynced items');
    } catch (e) {
      log('InitialSyncService: Items sync error — $e');
    }
  }

  // ── Customers ──
  Future<void> syncCustomers() async {
    try {
      final response = await _api.get(ApiEndpoint.getCustomers);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <CustomersCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(CustomersCompanion(
          id: Value(_toInt(id)),
          name: Value(json['name']?.toString() ?? ''),
          customersId: Value(json['customersId']?.toString()),
          mobileNumber: Value(json['mobileNumber']?.toString()),
          email: Value(json['email']?.toString()),
          location: Value(json['location']?.toString()),
          balance: Value(_toDouble(json['outstandingBalance'])),
          totalPurchases: Value(_toDouble(json['totalPurchases'])),
          creditLimit: Value(_toDouble(json['creditLimit'])),
          openingBalance: Value(_toDouble(json['openingBalance'])),
          gstin: Value(json['gstin']?.toString()),
          branchId: Value(json['branchId'] is int ? json['branchId'] : null),
          areaId: Value(json['areaId'] is num ? (json['areaId'] as num).toInt() : null),
        ));
      }

      await _customerDao.insertAll(companions);
      log('InitialSyncService: Synced ${companions.length} customers');
    } catch (e) {
      log('InitialSyncService: Customer sync error — $e');
    }
  }

  // ── Areas ──
  Future<void> syncAreas() async {
    try {
      final response = await _api.get(ApiEndpoint.getCustomerArea, requiresAuth: true);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <AreasCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(AreasCompanion(
          id: Value((id as num).toInt()),
          areaName: Value(json['areaName']?.toString() ?? ''),
        ));
      }

      await _areaDao.insertAll(companions);
      log('InitialSyncService: Synced ${companions.length} areas');
    } catch (e) {
      log('InitialSyncService: Area sync error — $e');
    }
  }

  // ── Vendors ──
  Future<void> syncVendors() async {
    try {
      final response = await _api.get(ApiEndpoint.getVendors);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <VendorsCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(VendorsCompanion(
          id: Value(_toInt(id)),
          vendorCode: Value(json['vendorCode']?.toString() ?? ''),
          vendorName: Value(json['vendorName']?.toString() ?? ''),
          contactPerson: Value(json['contactPerson']?.toString()),
          mobileNumber: Value(json['mobileNumber']?.toString()),
          email: Value(json['email']?.toString()),
          gstNumber: Value(json['gstNumber']?.toString()),
          address: Value(json['address']?.toString()),
          openingBalance: Value(_toDouble(json['openingBalance'])),
          currentBalance: Value(_toDouble(json['currentBalance'])),
          creditLimit: Value(_toDouble(json['creditLimit'])),
          bankName: Value(json['bankName']?.toString()),
          accountNumber: Value(json['accountNumber']?.toString()),
          ifscCode: Value(json['ifscCode']?.toString()),
          vendorType: Value(json['vendorType']?.toString()),
        ));
      }

      await _vendorDao.insertAll(companions);
      log('InitialSyncService: Synced ${companions.length} vendors');
    } catch (e) {
      log('InitialSyncService: Vendor sync error — $e');
    }
  }

  // ── Salesmen ──
  Future<void> syncSalesmen() async {
    try {
      final response = await _api.get(ApiEndpoint.getSalesmen);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <SalesmenCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(SalesmenCompanion(
          id: Value(_toInt(id)),
          name: Value(json['name']?.toString() ?? ''),
          salesmanId: Value(json['salesmanId']?.toString() ?? ''),
          mobileNumber: Value(json['mobileNumber']?.toString()),
          email: Value(json['email']?.toString()),
          totalSales: Value(_toDouble(json['totalSales'])),
          commission: Value(_toDouble(json['commission'])),
        ));
      }

      await _storeDataDao.insertAllSalesmen(companions);
      log('InitialSyncService: Synced ${companions.length} salesmen');
    } catch (e) {
      log('InitialSyncService: Salesman sync error — $e');
    }
  }

  // ── Branches ──
  Future<void> syncBranches() async {
    try {
      final response = await _api.get(ApiEndpoint.getBranch);
      if (response == null) return;

      // API returns either { "branches": [...] } or a direct list
      List branchList;
      if (response is List) {
        branchList = response;
      } else if (response is Map) {
        branchList =
            response['branches'] ?? response['branch'] ?? [];
      } else {
        return;
      }

      final now = DateTime.now();
      final companions = <BranchesCompanion>[];

      for (final json in branchList) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(BranchesCompanion(
          id: Value(_toInt(id)),
          storeId: Value(json['storeId'] is int ? json['storeId'] : null),
          adminId: Value(json['adminId']?.toString()),
          branchName: Value(json['branchName']?.toString()),
          branchCode: Value(json['branchCode']?.toString()),
          branchType: Value(json['branchType']?.toString()),
          status: Value(json['status']?.toString()),
          address: Value(json['address']?.toString()),
          city: Value(json['city']?.toString()),
          state: Value(json['state']?.toString()),
          pincode: Value(json['pincode']?.toString()),
          regionalLanguage: Value(json['regionalLanguage']?.toString()),
          tableCount: Value(json['tableCount'] is int ? json['tableCount'] : 0),
          createdAt: Value(DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? now),
          updatedAt: Value(DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? now),
        ));
      }

      await _storeDataDao.insertAllBranches(companions);
      log('InitialSyncService: Synced ${companions.length} branches');
    } catch (e) {
      log('InitialSyncService: Branch sync error — $e');
    }
  }

  // ── Ledgers ──
  Future<void> syncLedgers() async {
    try {
      final response = await _api.get(ApiEndpoint.getLedger);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <LedgersCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(LedgersCompanion(
          id: Value(_toInt(id)),
          ledgerCode: Value(json['ledgerCode']?.toString()),
          title: Value(json['title']?.toString() ?? ''),
          accountGroupId: Value(_toInt(json['accountGroupId'] ?? 0)),
          storeId: Value(json['storeId'] is int ? json['storeId'] : null),
          branchId: Value(json['branchId'] is int ? json['branchId'] : null),
        ));
      }

      await _storeDataDao.insertAllLedgers(companions);
      log('InitialSyncService: Synced ${companions.length} ledgers');
    } catch (e) {
      log('InitialSyncService: Ledger sync error — $e');
    }
  }

  // ── Manufacturers ──
  Future<void> syncManufacturers() async {
    try {
      final response = await _api.get('/api/Manufacturer');
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <ManufacturersCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(ManufacturersCompanion(
          id: Value(_toInt(id)),
          code: Value(json['code']?.toString() ?? ''),
          name: Value(json['name']?.toString() ?? ''),
          email: Value(json['email']?.toString()),
          phone: Value(json['phone']?.toString()),
          storeId: Value(json['storeId'] is int ? json['storeId'] : null),
        ));
      }

      await _storeDataDao.insertAllManufacturers(companions);
      log('InitialSyncService: Synced ${companions.length} manufacturers');
    } catch (e) {
      log('InitialSyncService: Manufacturer sync error — $e');
    }
  }

  // ── Account Groups ──
  Future<void> syncAccountGroups() async {
    try {
      final response = await _api.get('/api/AccountGroup');
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <AccountGroupsCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(AccountGroupsCompanion(
          id: Value(_toInt(id)),
          groupCode: Value(json['groupCode']?.toString() ?? ''),
          groupName: Value(json['groupName']?.toString() ?? ''),
          baseGroupId: Value(_toInt(json['baseGroupId'] ?? 0)),
          category: Value(AccountGroupCategory.values.elementAtOrNull(_toInt(json['category'] ?? 0)) ?? AccountGroupCategory.asset),
          createdDate: Value(DateTime.tryParse(json['createdDate']?.toString() ?? '') ?? DateTime.now()),
          modifiedDate: Value(DateTime.tryParse(json['modifiedDate']?.toString() ?? '')),
          storeId: Value(json['storeId'] is int ? json['storeId'] : null),
        ));
      }

      await _storeDataDao.insertAllAccountGroups(companions);
      log('InitialSyncService: Synced ${companions.length} account groups');
    } catch (e) {
      log('InitialSyncService: AccountGroup sync error — $e');
    }
  }

  // ── Seed Default Ledgers ──
  /// Ensures essential default ledgers exist in the local DB for offline-plan users.
  /// Only inserts ledgers that don't already exist (matched by title).
  Future<void> seedDefaultLedgers() async {
    try {
      final existingLedgers = await _storeDataDao.getLedgers();
      final existingTitles = existingLedgers.map((l) => l.title.toLowerCase()).toSet();

      // Get current store/branch for the ledgers
      final storeIdStr = await SecureStorage.getStoreId();
      final branchIdStr = await SecureStorage.getBranchId();
      final storeId = storeIdStr != null ? int.tryParse(storeIdStr) : null;
      final branchId = branchIdStr != null ? int.tryParse(branchIdStr) : null;

      // Also seed the account groups these ledgers belong to
      final existingGroups = await _db.select(_db.accountGroups).get();
      final existingGroupIds = existingGroups.map((g) => g.id).toSet();

      // Default account groups needed for the ledgers
      // Using negative IDs to avoid conflicts with server-assigned IDs
      final defaultGroups = <AccountGroupsCompanion>[
        AccountGroupsCompanion(
          id: const Value(-1), groupCode: const Value('CASH'), groupName: const Value('Cash-in-Hand'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.asset), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-2), groupCode: const Value('BANK'), groupName: const Value('Bank Accounts'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.asset), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-3), groupCode: const Value('SALES'), groupName: const Value('Sales Accounts'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.income), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-4), groupCode: const Value('PURCHASE'), groupName: const Value('Purchase Accounts'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.expense), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-5), groupCode: const Value('SUNDRY_DR'), groupName: const Value('Sundry Debtors'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.asset), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-6), groupCode: const Value('SUNDRY_CR'), groupName: const Value('Sundry Creditors'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.liability), createdDate: Value(DateTime.now()),
        ),
        AccountGroupsCompanion(
          id: const Value(-7), groupCode: const Value('DUTIES'), groupName: const Value('Duties & Taxes'),
          baseGroupId: const Value(0), category: const Value(AccountGroupCategory.liability), createdDate: Value(DateTime.now()),
        ),
      ];

      for (final group in defaultGroups) {
        if (!existingGroupIds.contains(group.id.value)) {
          await _db.into(_db.accountGroups).insertOnConflictUpdate(group);
        }
      }

      // Default ledgers: title → accountGroupId
      final defaultLedgers = <LedgersCompanion>[
        LedgersCompanion(id: const Value(-1), ledgerCode: const Value('CASH'), title: const Value('Cash'), accountGroupId: const Value(-1), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-2), ledgerCode: const Value('BANK'), title: const Value('Bank'), accountGroupId: const Value(-2), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-3), ledgerCode: const Value('SALES'), title: const Value('Sales'), accountGroupId: const Value(-3), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-4), ledgerCode: const Value('PURCHASE'), title: const Value('Purchase'), accountGroupId: const Value(-4), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-5), ledgerCode: const Value('CUSTOMER'), title: const Value('Customer'), accountGroupId: const Value(-5), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-6), ledgerCode: const Value('VENDOR'), title: const Value('Vendor'), accountGroupId: const Value(-6), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-7), ledgerCode: const Value('GST_COLLECTED'), title: const Value('GST Collected'), accountGroupId: const Value(-7), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-8), ledgerCode: const Value('SGST_COLLECTED'), title: const Value('SGST Collected'), accountGroupId: const Value(-7), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-9), ledgerCode: const Value('PURCHASE_RETURN'), title: const Value('Purchase Return'), accountGroupId: const Value(-4), branchId: Value(branchId), storeId: Value(storeId)),
        LedgersCompanion(id: const Value(-10), ledgerCode: const Value('SALES_RETURN'), title: const Value('Sales Return'), accountGroupId: const Value(-3), branchId: Value(branchId), storeId: Value(storeId)),
      ];

      int seeded = 0;
      for (final ledger in defaultLedgers) {
        if (!existingTitles.contains(ledger.title.value.toLowerCase())) {
          await _db.into(_db.ledgers).insertOnConflictUpdate(ledger);
          seeded++;
        }
      }

      log('InitialSyncService: Seeded $seeded default ledgers (${defaultLedgers.length - seeded} already existed)');
    } catch (e) {
      log('InitialSyncService: Default ledger seeding error — $e');
    }
  }

  // ── Order Types ──
  Future<void> syncOrderTypes() async {
    try {
      final response = await _api.get(ApiEndpoint.getOrderTypes);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <OrderTypesCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(OrderTypesCompanion(
          id: Value(_toInt(id)),
          name: Value(json['name']?.toString() ?? ''),
          isActive: Value(json['isActive'] ?? true),
          sortOrder: Value(json['sortOrder'] is int ? json['sortOrder'] : 0),
        ));
      }

      await _storeDataDao.insertAllOrderTypes(companions);
      log('InitialSyncService: Synced ${companions.length} order types');
    } catch (e) {
      log('InitialSyncService: OrderType sync error — $e');
    }
  }

  // ── User Modules ──
  Future<void> syncUserModules() async {
    try {
      final response = await _api.get(ApiEndpoint.getUserModules);
      if (response == null) return;

      final list = response is List ? response : [];
      final companions = <UserModulesCompanion>[];

      for (final json in list) {
        if (json is! Map<String, dynamic>) continue;
        final id = json['id'];
        if (id == null) continue;

        companions.add(UserModulesCompanion(
          id: Value(_toInt(id)),
          userId: Value(json['userId']?.toString() ?? ''),
          storeId: Value(_toInt(json['storeId'] ?? 0)),
          moduleId: Value(_toInt(json['moduleId'] ?? 0)),
          moduleName: Value(json['moduleName']?.toString() ?? ''),
          isActive: Value(json['isActive'] ?? true),
          assignedDate: Value(
            DateTime.tryParse(json['assignedDate']?.toString() ?? '') ??
                DateTime.now(),
          ),
        ));
      }

      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(_db.userModules, companions);
      });
      log('InitialSyncService: Synced ${companions.length} user modules');
    } catch (e) {
      log('InitialSyncService: UserModule sync error — $e');
    }
  }

  // ── Permissions ──
  Future<void> syncPermissions() async {
    try {
      final response = await _api.get('/api/Permission/my', requiresAuth: true);
      if (response == null) return;

      final jsonString = jsonEncode(response);
      await SecureStorage.storePermissionsJson(jsonString);
      log('InitialSyncService: Synced permissions');
    } catch (e) {
      log('InitialSyncService: Permissions sync error — $e');
    }
  }

  // ── Quotations ──
  Future<void> syncQuotations() async {
    try {
      final response = await _api.get(ApiEndpoint.getQuatation, requiresAuth: true);
      if (response == null || response is! List) return;

      final itemDao = QuotationItemDao(_db);
      int synced = 0;

      for (final json in response) {
        if (json is! Map<String, dynamic>) continue;
        final qId = json['quotationId'] as int?;
        if (qId == null) continue;

        DateTime? parsedDate;
        if (json['quotationDate'] != null) {
          try { parsedDate = DateTime.parse(json['quotationDate'].toString()); } catch (_) {}
        }

        DateTime? createdDate;
        if (json['createdDate'] != null) {
          try { createdDate = DateTime.parse(json['createdDate'].toString()); } catch (_) {}
        }

        DateTime? updatedAt;
        if (json['updatedAt'] != null) {
          try { updatedAt = DateTime.parse(json['updatedAt'].toString()); } catch (_) {}
        }

        await _db.into(_db.quotationHeaders).insertOnConflictUpdate(
          QuotationHeadersCompanion(
            quotationId: Value(qId),
            storeId: Value(json['storeId'] as int?),
            branchId: Value(json['branchId'] as int?),
            customerId: Value(json['customerId'] as int?),
            quotationNo: Value(json['quotationNo']?.toString() ?? 'Q-$qId'),
            quotationDate: Value(parsedDate ?? DateTime.now()),
            subTotal: Value((json['subTotal'] as num?)?.toDouble() ?? 0),
            taxAmount: Value((json['taxAmount'] as num?)?.toDouble() ?? 0),
            grandTotal: Value((json['grandTotal'] as num?)?.toDouble() ?? 0),
            remarks: Value(json['remarks']?.toString()),
            createdDate: Value(createdDate ?? DateTime.now()),
            updatedAt: Value(updatedAt ?? DateTime.now()),
            createdByUserId: Value(json['createdByUserId']?.toString()),
            updatedByUserId: Value(json['updatedByUserId']?.toString()),
            isConvertedToSale: Value(json['isConvertedToSale'] == true),
            convertedSaleId: Value(json['convertedSaleId'] as int?),
          ),
        );

        // Sync items
        final items = json['items'] as List? ?? [];
        // Delete old items to avoid duplicates on re-sync
        await itemDao.deleteByHeader(qId);
        for (final itemJson in items) {
          if (itemJson is! Map<String, dynamic>) continue;
          await itemDao.insertItem(QuotationItemsCompanion(
            quotationItemId: Value(itemJson['id'] as int? ?? 0),
            quotationId: Value(qId),
            itemId: Value(itemJson['itemId'] as int? ?? 0),
            variantId: Value(itemJson['variantId'] as int?),
            multiplier: Value((itemJson['multiplier'] as num?)?.toDouble() ?? 1.0),
            quantity: Value((itemJson['quantity'] as num?)?.toDouble() ?? 0),
            rate: Value((itemJson['rate'] as num?)?.toDouble() ?? 0),
            tax: Value((itemJson['tax'] as num?)?.toDouble() ?? 0),
            amount: Value((itemJson['amount'] as num?)?.toDouble() ?? 0),
          ));
        }
        synced++;
      }

      log('InitialSyncService: Synced $synced quotations');
    } catch (e) {
      log('InitialSyncService: Quotation sync error — $e');
    }
  }

  // ── Helpers ──

  /// Pre-download all item images into the CachedNetworkImage disk cache
  /// so they are available when the device goes offline.
  Future<void> preCacheItemImages() async {
    try {
      final items = await _itemDao.getAll();
      final cacheManager = DefaultCacheManager();
      int cached = 0;

      for (final item in items) {
        final imageUrl = item.imageUrl;
        if (imageUrl == null || imageUrl.isEmpty) continue;

        final fullUrl = imageUrl.startsWith('http')
            ? imageUrl
            : imageUrl.startsWith('/')
                ? '${ApiEndpoint.baseUrl}$imageUrl'
                : '${ApiEndpoint.baseUrl}/$imageUrl';

        try {
          await cacheManager.downloadFile(fullUrl);
          cached++;
        } catch (_) {
          // Skip individual image failures
        }
      }

      log('InitialSyncService: Pre-cached $cached item images');
    } catch (e) {
      log('InitialSyncService: Image pre-cache error — $e');
    }
  }

  ItemsCompanion _mapItem(Map<String, dynamic> json) {
    return ItemsCompanion(
      id: Value(_toInt(json['id'])),
      itemCode: Value(json['itemCode']?.toString() ?? ''),
      barcode: Value(json['barcode']?.toString()),
      itemName: Value(json['itemName']?.toString() ?? ''),
      categoryId: Value(_toInt(json['categoryId'] ?? 0)),
      itemClass: Value(ItemClass.values.elementAtOrNull(_toInt(json['itemClass'] ?? 0)) ?? ItemClass.general),
      variantType: Value(VariantType.values.elementAtOrNull(_toInt(json['variantType'] ?? 0)) ?? VariantType.none),
      baseUnit: Value(json['baseUnit']?.toString()),
      hasVariants: Value(json['hasVariants'] ?? false),
      purchaseRate: Value(_toDouble(json['purchaseRate'])),
      salesRate: Value(_toDouble(json['salesRate'])),
      mrp: Value(_toDouble(json['mrp'])),
      stock: Value(_toDouble(json['stock'])),
      tax: Value(_toDouble(json['tax'])),
      gstType: Value(json['saleGstType']?.toString() ?? json['gstType']?.toString() ?? ''),
      hsnCode: Value(json['hsnCode']?.toString()),
      regionalName: Value(json['regionalName']?.toString()),
      manufacturerId: Value(json['manufacturerId'] is int ? json['manufacturerId'] : null),
      salesInclusive: Value(json['salesInclusive'] ?? false),
      purchaseInclusive: Value(json['purchaseInclusive'] ?? false),
      unit: Value(json['unit']?.toString()),
      netWeight: Value(json['netWeight'] is num ? (json['netWeight'] as num).toDouble() : null),
      rack: Value(json['rack']?.toString()),
      imageUrl: Value(json['imageUrl']?.toString()),
      isActive: Value(json['isActive'] ?? true),
      serialNumberAvailable: Value(json['serialNumberAvailable'] ?? false),
      gstInSalesRate: Value(json['gstInSalesRate'] is num ? (json['gstInSalesRate'] as num).toDouble() : null),
      gstInPurchaseRate: Value(json['gstInPurchaseRate'] is num ? (json['gstInPurchaseRate'] as num).toDouble() : null),
      branchId: Value(json['branchId'] is int ? json['branchId'] : null),
    );
  }

  ItemVariantsCompanion _mapItemVariant(Map<String, dynamic> v, dynamic itemId) {
    return ItemVariantsCompanion(
      id: Value(_toInt(v['id'])),
      itemId: Value(_toInt(itemId)),
      name: Value(v['name']?.toString() ?? ''),
      multiplier: Value(_toDouble(v['multiplier'], fallback: 1.0)),
      price: Value(v['price'] is num ? (v['price'] as num).toDouble() : null),
      mrp: Value(v['mrp'] is num ? (v['mrp'] as num).toDouble() : null),
      saleRate: Value(v['saleRate'] is num ? (v['saleRate'] as num).toDouble() : null),
      purchaseRate: Value(v['purchaseRate'] is num ? (v['purchaseRate'] as num).toDouble() : null),
      tax: Value(v['tax'] is num ? (v['tax'] as num).toDouble() : null),
      stock: Value(_toDouble(v['stock'])),
      barcode: Value(v['barcode']?.toString()),
      gstInSalesRate: Value(v['gstInSalesRate'] is num ? (v['gstInSalesRate'] as num).toDouble() : null),
      gstInPurchaseRate: Value(v['gstInPurchaseRate'] is num ? (v['gstInPurchaseRate'] as num).toDouble() : null),
      sortOrder: Value(v['sortOrder'] is int ? v['sortOrder'] : 0),
      isActive: Value(v['isActive'] ?? true),
      serialNumberAvailable: Value(v['serialNumberAvailable'] ?? false),
    );
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value, {double fallback = 0.0}) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  // ── Receipt Settings ──
  Future<void> syncReceiptSettings() async {
    try {
      final response = await _api.get(
        ApiEndpoint.receiptSettings,
        requiresAuth: true,
      );
      if (response == null || response is! Map<String, dynamic>) return;

      final success = response['success'] as bool? ?? false;
      final data = response['data'] as Map<String, dynamic>?;
      if (!success || data == null) return;

      final settings = data['defaultSettings'] as Map<String, dynamic>?;
      final header = settings?['header'] as Map<String, dynamic>?;
      final footer = settings?['footer'] as Map<String, dynamic>?;
      final itemCols = (settings?['itemColumns'] ??
              settings?['itemcolumns'] ??
              settings?['item_columns'])
          as Map<String, dynamic>?;

      final storeDao = StoreDataDao(_db);
      await storeDao.upsertReceiptSettings(
        ReceiptSettingsTableCompanion(
          templateId: Value(data['templateId']?.toString() ?? 'standard_80mm'),
          paperSize: Value(data['paperSize']?.toString() ?? '80mm'),
          showLogo: Value(settings?['showLogo'] as bool? ?? true),
          showQrCode: Value(settings?['showQrCode'] as bool? ?? false),
          showBarcode: Value(settings?['showBarcode'] as bool? ?? true),
          showMrp: Value(settings?['showMrp'] as bool? ?? true),
          showSavings: Value(settings?['showSavings'] as bool? ?? true),
          showTaxBreakdown: Value(settings?['showTaxBreakdown'] as bool? ?? true),
          showAmountInWords: Value(settings?['showAmountInWords'] as bool? ?? false),
          showCashReceived: Value(settings?['showCashReceived'] as bool? ?? false),
          showBalanceGiven: Value(settings?['showBalanceGiven'] as bool? ?? false),
          showItemHsn: Value(itemCols?['showHsn'] as bool? ?? false),
          showItemMrp: Value(itemCols?['showMrp'] as bool? ?? true),
          showItemRate: Value(itemCols?['showRate'] as bool? ?? true),
          showStoreName: Value(header?['showStoreName'] as bool? ?? true),
          showStoreAddress: Value(header?['showStoreAddress'] as bool? ?? true),
          showStorePhone: Value(header?['showStorePhone'] as bool? ?? true),
          showGstNumber: Value(header?['showGstNumber'] as bool? ?? true),
          showCustomerName: Value(header?['showCustomerName'] as bool? ?? true),
          showThankYouMessage: Value(footer?['showThankYouMessage'] as bool? ?? true),
          thankYouMessage: Value(footer?['thankYouMessage']?.toString() ?? 'Thank you for shopping!'),
          showReturnPolicy: Value(footer?['showReturnPolicy'] as bool? ?? false),
          returnPolicyText: Value(footer?['returnPolicyText']?.toString()),
          customFooterText: Value(footer?['customMessage']?.toString()),
          createdAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
      log('InitialSyncService: Synced receipt settings (templateId=${data['templateId']})');
    } catch (e) {
      log('InitialSyncService: Receipt settings sync error — $e');
    }
  }
}
