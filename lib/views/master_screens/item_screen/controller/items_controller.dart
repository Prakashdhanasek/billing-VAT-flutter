import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:accounting_flutter/model/request_model/master_request_model/add_item_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/item_list_response.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/model/GetAllPermission_model.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/model/GetStockmovementHistory_model.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';

class ItemsController extends ChangeNotifier {
  List<ItemsResponseModel> _allItems = [];
  List<ItemsResponseModel> _filteredItems = [];
  bool _isLoading = true;
  String _searchQuery = '';

  // Filter state
  String? _selectedCategory;
  int? _selectedCategoryId;
  String? _selectedItemCode;
  String? _selectedStockStatus;
  int? _selectedBranch;
  bool _hasActiveFilters = false;

  // Pagination state
  int _currentPage = 1;
  int _pageSize = 20;
  int _totalCount = 0;
  int _totalPages = 1;
  bool _hasNextPage = false;
  bool _isLoadingMore = false;
  bool _isSearching = false;

  // Branch state
  List<Map<String, dynamic>> _branches = [];
  bool _isLoadingBranches = false;

  /// Reset all data (call on logout)
  void resetData() {
    _allItems = [];
    _filteredItems = [];
    _isLoading = true;
    _searchQuery = '';
    _selectedCategory = null;
    _selectedCategoryId = null;
    _selectedItemCode = null;
    _selectedStockStatus = null;
    _selectedBranch = null;
    _hasActiveFilters = false;
    _currentPage = 1;
    _totalCount = 0;
    _totalPages = 1;
    _hasNextPage = false;
    _isLoadingMore = false;
    _isSearching = false;
    _cachedCategories = [];
    _branches = [];
    _isLoadingBranches = false;
    _getAllPermissions = [];
    _errorMessage = null;
    notifyListeners();
  }

  // Getters
  List<ItemsResponseModel> get allItems => _allItems;
  List<ItemsResponseModel> get filteredItems => _filteredItems;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  bool get hasActiveFilters => _hasActiveFilters;
  String? get selectedCategory => _selectedCategory;
  String? get selectedItemCode => _selectedItemCode;
  String? get selectedStockStatus => _selectedStockStatus;
  int? get selectedBranch => _selectedBranch;
  List<Map<String, dynamic>> get branches => _branches;
  bool get isLoadingBranches => _isLoadingBranches;
  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  int get totalPages => _totalPages;
  bool get hasNextPage => _hasNextPage;
  bool get isLoadingMore => _isLoadingMore;

  // Build query string for paginated API call
  String _buildItemsQueryUrl({int page = 1}) {
    final params = <String>[];
    params.add('page=$page');
    params.add('pageSize=$_pageSize');

    // If user is searching, add search param
    if (_searchQuery.isNotEmpty) {
      params.add('search=${Uri.encodeComponent(_searchQuery)}');
    }

    // Add branchId param
    if (_selectedBranch != null) {
      params.add('branchId=$_selectedBranch');
    }

    return '${ApiEndpoint.getItems}?${params.join('&')}';
  }

  // Set branch and re-fetch items
  Future<void> setBranch(int? branchId, {required BuildContext context}) async {
    _selectedBranch = branchId;
    notifyListeners();
    await getItems(context: context);
  }

  // Get items from API (first page)
  Future<void> getItems({required BuildContext context}) async {
    try {
      _setLoading(true);
      LoaderOverlay.show(context);
      _currentPage = 1;
      _hasNextPage = false;
      _isSearching = _searchQuery.isNotEmpty;

      if (OfflineManager.isOffline) {
        await _getItemsOffline();
        _setLoading(false);
        return;
      }

      ApiProvider apiProvider = ApiProvider();

      final url = _buildItemsQueryUrl(page: 1);
      log("getItems URL: $url");

      final response = await apiProvider.get(url, requiresAuth: true);

      if (response != null) {
        final paginatedResponse = ItemListResponse.fromJson(
          response is Map<String, dynamic>
              ? response
              : jsonDecode(jsonEncode(response)),
        );

        _allItems = paginatedResponse.data;
        _currentPage = paginatedResponse.page;
        _totalCount = paginatedResponse.totalCount;
        _totalPages = paginatedResponse.totalPages;
        _hasNextPage = paginatedResponse.hasNextPage;

        // Apply local filters on the fetched response
        _applyFiltersAndSearch();
        _setLoading(false);

        log(
          "Items page=$_currentPage, fetched=${_allItems.length}, total=$_totalCount",
        );
      } else {
        // API returned null (network down) — fallback to local cache
        log('getItems: API unavailable, falling back to local cache');
        await _getItemsOffline();
        _setLoading(false);
      }
    } catch (e) {
      // Network error — fallback to local cache
      log('getItems: Error fetching from API ($e), falling back to local cache');
      await _getItemsOffline();
      _setLoading(false);
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Load next page of items (for infinite scroll)
  Future<void> loadMoreItems({required BuildContext context}) async {
    if (_isLoadingMore || !_hasNextPage) return;

    _isLoadingMore = true;
    notifyListeners();

    if (OfflineManager.isOffline) {
      _isLoadingMore = false;
      notifyListeners();
      return;
    }

    try {
      final nextPage = _currentPage + 1;
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.get(
        _buildItemsQueryUrl(page: nextPage),
        requiresAuth: true,
      );

      if (response != null) {
        final paginatedResponse = ItemListResponse.fromJson(
          response is Map<String, dynamic>
              ? response
              : jsonDecode(jsonEncode(response)),
        );

        _allItems.addAll(paginatedResponse.data);
        _currentPage = paginatedResponse.page;
        _totalCount = paginatedResponse.totalCount;
        _totalPages = paginatedResponse.totalPages;
        _hasNextPage = paginatedResponse.hasNextPage;

        // Re-apply local filters on the full list
        _applyFiltersAndSearch();
        log("LoadMore Items page=$nextPage, total=${_allItems.length}");
      }
    } catch (e) {
      log("LoadMore Items error ---> $e");
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  // Apply filters based on selected criteria
  Future<void> applyFilters({
    String? category,
    String? itemCode,
    String? stockStatus,
    String? branch,
    BuildContext? context,
  }) async {
    _selectedCategory = (category == 'All Categories') ? null : category;
    _selectedItemCode = (itemCode?.isEmpty ?? true) ? null : itemCode;
    _selectedStockStatus = (stockStatus == 'All Status') ? null : stockStatus;

    // Resolve categoryId from cached categories for server-side filtering
    if (_selectedCategory != null && _cachedCategories.isNotEmpty) {
      final matchedCategory = _cachedCategories.firstWhere(
        (c) =>
            (c.categoryName ?? '').toLowerCase() ==
            _selectedCategory!.toLowerCase(),
        orElse: () => PosCategory(),
      );
      _selectedCategoryId = matchedCategory.id;
    } else {
      _selectedCategoryId = null;
    }

    if (branch != null) {
      _selectedBranch = int.tryParse(branch.toString());
    } else if (_branches.isNotEmpty) {
      _selectedBranch = int.tryParse(_branches.first['id']?.toString() ?? '');
    }

    log("applyFilters: branch param=$branch, _selectedBranch=$_selectedBranch");

    _updateHasActiveFilters();

    // Always re-fetch from API since branch is a server-side filter
    if (context != null) {
      await getItems(context: context);
    } else {
      _applyFiltersAndSearch();
    }
  }

  // Clear all filters (but keep first branch selected)
  Future<void> clearFilters({BuildContext? context}) async {
    _selectedCategory = null;
    _selectedCategoryId = null;
    _selectedItemCode = null;
    _selectedStockStatus = null;
    _searchQuery = '';
    _isSearching = false;

    // Reset to first branch instead of null
    if (_branches.isNotEmpty) {
      _selectedBranch = int.tryParse(_branches.first['id']?.toString() ?? '');
    } else {
      _selectedBranch = null;
    }

    _hasActiveFilters = false;

    // Always re-fetch from API to ensure clean state
    if (context != null) {
      await getItems(context: context);
    } else {
      _applyFiltersAndSearch();
    }
  }

  // Private method to apply both filters and search locally from the response
  void _applyFiltersAndSearch() {
    List<ItemsResponseModel> result = List.from(_allItems);
    // Branch filter is handled server-side via branchId query param in POS API
    // Category filter removed as requested
    // Apply item code filter
    if (_selectedItemCode != null) {
      result = result
          .where(
            (item) => (item.itemCode ?? '').toLowerCase().contains(
              _selectedItemCode!.toLowerCase(),
            ),
          )
          .toList();
    }

    // Apply stock status filter
    if (_selectedStockStatus != null) {
      switch (_selectedStockStatus) {
        case 'In Stock':
          result = result.where((item) => (item.stock ?? 0) > 0).toList();
          break;
        case 'Out of Stock':
          result = result.where((item) => (item.stock ?? 0) <= 0).toList();
          break;
        case 'Low Stock':
          result = result
              .where((item) => (item.stock ?? 0) > 0 && (item.stock ?? 0) <= 10)
              .toList();
          break;
      }
    }

    // Search is now handled server-side via API query params

    _filteredItems = result;
    notifyListeners();
  }

  // Search items using server-side search
  Future<void> searchItems(
    String query, {
    required BuildContext context,
  }) async {
    _searchQuery = query.toLowerCase().trim();
    _isSearching = _searchQuery.isNotEmpty;
    await getItems(context: context);
  }

  // Clear search and reload all items
  Future<void> clearSearch({required BuildContext context}) async {
    _searchQuery = '';
    _isSearching = false;
    await getItems(context: context);
  }

  // Refresh items (for pull-to-refresh)
  Future<void> refreshItems({required BuildContext context}) async {
    await getItems(context: context);
  }

  // Load items from local Drift DB for offline mode
  Future<void> _getItemsOffline() async {
    final db = AppDatabase.instance;
    final itemDao = ItemDao(db);
    final variantDao = ItemVariantDao(db);

    List<Item> rows;
    if (_searchQuery.isNotEmpty) {
      rows = await itemDao.search(_searchQuery);
    } else if (_selectedBranch != null) {
      rows = await itemDao.getByBranch(_selectedBranch!);
    } else {
      rows = await (db.select(db.items)).get();
    }

    // Build category name lookup from local DB
    final catRows = await db.select(db.categories).get();
    final catMap = {for (final c in catRows) c.id: c.categoryName};

    // Build items list with variants
    final List<ItemsResponseModel> items = [];
    for (final r in rows) {
      // Load variants for items that have them
      List<ItemVariantResponse>? variants;
      if (r.hasVariants) {
        final variantRows = await variantDao.getByItem(r.id);
        if (variantRows.isNotEmpty) {
          variants = variantRows.map((v) => ItemVariantResponse(
            id: v.id,
            itemId: v.itemId,
            name: v.name,
            multiplier: v.multiplier,
            price: v.price,
            mrp: v.mrp,
            saleRate: v.saleRate,
            purchaseRate: v.purchaseRate,
            tax: v.tax,
            stock: v.stock,
            barcode: v.barcode,
            sortOrder: v.sortOrder,
            isActive: v.isActive,
            serialNumberAvailable: v.serialNumberAvailable,
          )).toList();
        }
      }

      items.add(ItemsResponseModel(
        id: r.id,
        itemCode: r.itemCode,
        barcode: r.barcode,
        itemName: r.itemName,
        categoryId: r.categoryId,
        categoryName: catMap[r.categoryId],
        itemClass: r.itemClass.index,
        purchaseRate: r.purchaseRate,
        salesRate: r.salesRate,
        mrp: r.mrp,
        stock: r.stock,
        tax: r.tax,
        cost: r.purchaseInclusive && r.tax > 0
            ? r.purchaseRate / (1 + r.tax / 100)
            : r.purchaseRate,
        saleGstType: r.salesInclusive ? 'Inclusive' : 'Exclusive',
        purchaseGstType: r.purchaseInclusive ? 'Inclusive' : 'Exclusive',
        hsnCode: r.hsnCode,
        regionalName: r.regionalName,
        manufacturerId: r.manufacturerId,
        salesInclusive: r.salesInclusive,
        purchaseInclusive: r.purchaseInclusive,
        unit: r.unit,
        netWeight: r.netWeight,
        rack: r.rack,
        imageUrl: r.imageUrl,
        isActive: r.isActive,
        serialNumberAvailable: r.serialNumberAvailable,
        branchId: r.branchId,
        variantType: r.variantType.index,
        baseUnit: r.baseUnit,
        hasVariants: r.hasVariants,
        variants: variants,
      ));
    }

    _allItems = items;
    _totalCount = _allItems.length;
    _totalPages = 1;
    _hasNextPage = false;
    _applyFiltersAndSearch();
  }

  // Private helper method to set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Cached categories list
  List<PosCategory> _cachedCategories = [];
  List<PosCategory> get cachedCategories => _cachedCategories;

  Future<List<PosCategory>> getCategories({
    required BuildContext context,
    bool forceRefresh = false,
  }) async {
    if (_cachedCategories.isNotEmpty && !forceRefresh) {
      return _cachedCategories;
    }

    if (OfflineManager.isOffline) {
      final db = AppDatabase.instance;
      final rows = await db.select(db.categories).get();
      _cachedCategories = rows
          .map((r) => PosCategory(
                id: r.id,
                categoryCode: r.categoryCode,
                categoryName: r.categoryName,
              ))
          .toList();
      return _cachedCategories;
    }

    try {
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.get(
        ApiEndpoint.posCategories,
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _cachedCategories = PosCategory.fromJsonList(
          response.cast<Map<String, dynamic>>(),
        );
        return _cachedCategories;
      } else {
        NotifySnackBar.show("No categories found", SnackBarType.Fail);
        return [];
      }
    } catch (e) {
      NotifySnackBar.show(
        "Failed to fetch categories: ${e.toString()}",
        SnackBarType.Fail,
      );
      return [];
    }
  }

  Future<bool> addItem({
    required BuildContext context,
    required AddItemsRequestModel items,
    File? imageFile,
  }) async {
    if (OfflineManager.isOffline) {
      return _addItemOffline(context: context, items: items, imageFile: imageFile);
    }
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      // Create FormData
      FormData formData = FormData.fromMap({
        if (items.barcode != null && items.barcode!.isNotEmpty)
          'barcode': items.barcode,
        'itemName': items.itemName,
        'categoryId': items.categoryId,
        'itemClass': items.itemClass,
        if (items.hsnCode != null && items.hsnCode!.isNotEmpty)
          'hsnCode': items.hsnCode,
        if (items.sacCode != null && items.sacCode!.isNotEmpty)
          'sacCode': items.sacCode,
        if (items.manufacturerId != null)
          'manufacturerId': items.manufacturerId,
        if (items.purchaseRate != null) 'purchaseRate': items.purchaseRate,
        if (items.salesRate != null) 'salesRate': items.salesRate,
        if (items.mrp != null) 'mrp': items.mrp,
        if (items.stock != null) 'stock': items.stock,
        if (items.tax != null) 'tax': items.tax,
        if (items.salesInclusive != null)
          'salesInclusive': items.salesInclusive,
        if (items.purchaseInclusive != null)
          'purchaseInclusive': items.purchaseInclusive,
        if (items.unit != null && items.unit!.isNotEmpty) 'unit': items.unit,
        if (items.netWeight != null) 'netWeight': items.netWeight,
        if (items.rack != null && items.rack!.isNotEmpty) 'rack': items.rack,
        if (items.variantType != null) 'variantType': items.variantType,
        if (items.baseUnit != null && items.baseUnit!.isNotEmpty)
          'baseUnit': items.baseUnit,
        if (items.hasVariants != null) 'hasVariants': items.hasVariants,
        if (items.isActive != null) 'isActive': items.isActive,
        if (items.serialNumberAvailable != null)
          'SerialNumberAvailable': items.serialNumberAvailable,
        if (items.alsoRental != null) 'alsoRental': items.alsoRental,
        if (items.rentalRate != null) 'rentalRate': items.rentalRate,
      });

      // Add BranchIds array items individually for proper FormData serialization
      if (items.branchIds != null && items.branchIds!.isNotEmpty) {
        for (int i = 0; i < items.branchIds!.length; i++) {
          formData.fields.add(
            MapEntry('BranchIds[$i]', items.branchIds![i].toString()),
          );
        }
      }

      // Add regionalNames array items individually for proper FormData serialization
      if (items.regionalNames != null && items.regionalNames!.isNotEmpty) {
        for (int i = 0; i < items.regionalNames!.length; i++) {
          formData.fields.add(
            MapEntry('regionalNames[$i]', items.regionalNames![i]),
          );
        }
      }

      // Add variants array items for proper FormData serialization
      if (items.hasVariants == true &&
          items.variants != null &&
          items.variants!.isNotEmpty) {
        for (int i = 0; i < items.variants!.length; i++) {
          final variant = items.variants![i];
          log(
            "DEBUG addItem variant[$i]: name=${variant.name}, saleRate=${variant.saleRate}, price=${variant.price}, mrp=${variant.mrp}, purchaseRate=${variant.purchaseRate}, tax=${variant.tax}, multiplier=${variant.multiplier}",
          );
          if (variant.name != null && variant.name!.isNotEmpty) {
            formData.fields.add(MapEntry('variants[$i].name', variant.name!));
          }
          if (variant.multiplier != null) {
            formData.fields.add(
              MapEntry(
                'variants[$i].multiplier',
                variant.multiplier.toString(),
              ),
            );
          }
          formData.fields.add(
            MapEntry('variants[$i].price', (variant.price ?? 0).toString()),
          );
          formData.fields.add(
            MapEntry('variants[$i].mrp', (variant.mrp ?? 0).toString()),
          );
          formData.fields.add(
            MapEntry(
              'variants[$i].saleRate',
              (variant.saleRate ?? 0).toString(),
            ),
          );
          formData.fields.add(
            MapEntry(
              'variants[$i].purchaseRate',
              (variant.purchaseRate ?? 0).toString(),
            ),
          );
          formData.fields.add(
            MapEntry('variants[$i].tax', (variant.tax ?? 0).toString()),
          );
          if (variant.stock != null) {
            formData.fields.add(
              MapEntry('variants[$i].stock', variant.stock.toString()),
            );
          }
          if (variant.barcode != null && variant.barcode!.isNotEmpty) {
            formData.fields.add(
              MapEntry('variants[$i].barcode', variant.barcode!),
            );
          }
          if (variant.sortOrder != null) {
            formData.fields.add(
              MapEntry('variants[$i].sortOrder', variant.sortOrder.toString()),
            );
          }
          if (variant.rentalRate != null) {
            formData.fields.add(
              MapEntry('variants[$i].rentalRate', variant.rentalRate.toString()),
            );
          }
        }
      }

      // Add serialNumbers array items individually when provided
      if (items.serialNumbers != null && items.serialNumbers!.isNotEmpty) {
        for (int i = 0; i < items.serialNumbers!.length; i++) {
          formData.fields.add(
            MapEntry('SerialNumbers[$i]', items.serialNumbers![i]),
          );
        }
      }

      // Add image file if provided
      if (imageFile != null) {
        String fileName = imageFile.path.split(Platform.pathSeparator).last;
        String fileExtension = fileName.split('.').last.toLowerCase();

        // Determine content type based on file extension
        MediaType contentType;
        switch (fileExtension) {
          case 'jpg':
          case 'jpeg':
            contentType = MediaType('image', 'jpeg');
            break;
          case 'png':
            contentType = MediaType('image', 'png');
            break;
          case 'gif':
            contentType = MediaType('image', 'gif');
            break;
          case 'webp':
            contentType = MediaType('image', 'webp');
            break;
          default:
            contentType = MediaType('image', 'jpeg');
        }

        formData.files.add(
          MapEntry(
            'Image',
            await MultipartFile.fromFile(
              imageFile.path,
              filename: fileName,
              contentType: contentType,
            ),
          ),
        );
      }

      // Use KOT endpoint if module is kitchen_order_ticket
      final moduleName = await SecureStorage.getUserModuleName();
      final endpoint = moduleName == 'kitchen_order_ticket'
          ? ApiEndpoint.addKotItem
          : ApiEndpoint.addItem;

      final response = await apiProvider.postFormData(
        endpoint,
        formData: formData,
        requiresAuth: true,
      );

      if (response != null) {
        NotifySnackBar.show("Item added successfully", SnackBarType.Success);
        // Refresh items after adding a new one and reapply filters
        await refreshItems(context: context);
        return true;
      } else {
        NotifySnackBar.show("Failed to add item", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      String errorMessage = 'Failed to add item';
      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      return false;
    } catch (e) {
      NotifySnackBar.show(
        "Error adding item: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Saves a new item to the local Drift DB and queues it in the PendingItems
  /// outbox so it can be synced to the server when connectivity is restored.
  Future<bool> _addItemOffline({
    required BuildContext context,
    required AddItemsRequestModel items,
    File? imageFile,
  }) async {
    try {
      LoaderOverlay.show(context);
      final db = AppDatabase.instance;
      final itemDao = ItemDao(db);
      final branchIdStr = await SecureStorage.getBranchId();
      final branchId = int.tryParse(branchIdStr ?? '');

      // Insert into local Items table
      // Auto-generate itemCode in numeric series if not provided
      String itemCode;
      if (items.itemCode != null && items.itemCode!.isNotEmpty) {
        itemCode = items.itemCode!;
      } else {
        // Find the max numeric item code and increment
        final allItems = await itemDao.getAll();
        int maxCode = 0;
        for (final item in allItems) {
          final num = int.tryParse(item.itemCode);
          if (num != null && num > maxCode) maxCode = num;
        }
        itemCode = (maxCode + 1).toString();
      }
      final companion = ItemsCompanion(
        itemCode: Value(itemCode),
        barcode: Value(items.barcode?.isNotEmpty == true ? items.barcode : null),
        itemName: Value(items.itemName ?? ''),
        categoryId: Value(items.categoryId ?? 0),
        itemClass: Value(ItemClass.values.elementAtOrNull(items.itemClass ?? 0) ?? ItemClass.general),
        variantType: Value(VariantType.values.elementAtOrNull(items.variantType ?? 0) ?? VariantType.none),
        baseUnit: Value(items.baseUnit),
        hasVariants: Value(items.hasVariants ?? false),
        purchaseRate: Value(items.purchaseRate ?? 0),
        salesRate: Value(items.salesRate ?? 0),
        mrp: Value(items.mrp ?? 0),
        stock: Value(items.stock ?? 0),
        tax: Value(items.tax ?? 0),
        gstType: Value(items.salesInclusive == true ? 'Inclusive' : 'Exclusive'),
        hsnCode: Value(items.hsnCode),
        regionalName: Value(items.regionalNames?.isNotEmpty == true ? items.regionalNames!.first : null),
        manufacturerId: Value(items.manufacturerId),
        salesInclusive: Value(items.salesInclusive ?? false),
        purchaseInclusive: Value(items.purchaseInclusive ?? false),
        unit: Value(items.unit),
        netWeight: Value(items.netWeight),
        rack: Value(items.rack),
        imageUrl: Value(imageFile?.path),
        isActive: Value(items.isActive ?? true),
        serialNumberAvailable: Value(items.serialNumberAvailable ?? false),
        branchId: Value(branchId),
      );

      final localItemId = await itemDao.insertItem(companion);

      // Insert variants if any
      if (items.hasVariants == true && items.variants != null) {
        final variantDao = ItemVariantDao(db);
        for (final v in items.variants!) {
          await variantDao.insertVariant(ItemVariantsCompanion(
            itemId: Value(localItemId),
            name: Value(v.name ?? ''),
            multiplier: Value(v.multiplier ?? 1.0),
            price: Value(v.price),
            mrp: Value(v.mrp),
            saleRate: Value(v.saleRate),
            purchaseRate: Value(v.purchaseRate),
            tax: Value(v.tax),
            stock: Value(v.stock ?? 0),
            barcode: Value(v.barcode),
            sortOrder: Value(v.sortOrder ?? 0),
            branchId: Value(branchId),
          ));
        }
      }

      // Queue in PendingItems outbox for later sync
      final jsonPayload = jsonEncode(items.toJson());
      await db.into(db.pendingItems).insert(PendingItemsCompanion(
        localItemId: Value(localItemId),
        jsonPayload: Value(jsonPayload),
        imagePath: Value(imageFile?.path),
        createdAt: Value(DateTime.now()),
      ));

      NotifySnackBar.show('Item saved locally', SnackBarType.Success);

      // Refresh items list from local DB
      await refreshItems(context: context);
      return true;
    } catch (e) {
      log('Offline addItem error: $e');
      NotifySnackBar.show('Error saving item locally: $e', SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> _updateItemOffline({
    required BuildContext context,
    required String itemId,
    required AddItemsRequestModel items,
    File? imageFile,
  }) async {
    try {
      LoaderOverlay.show(context);
      final db = AppDatabase.instance;
      final itemDao = ItemDao(db);
      final id = int.tryParse(itemId);
      if (id == null) {
        NotifySnackBar.show('Invalid item ID', SnackBarType.Fail);
        return false;
      }

      // Only update imageUrl if a new image file was provided; keep existing otherwise
      final imageUrlValue = imageFile != null
          ? Value<String?>(imageFile.path)
          : const Value<String?>.absent();

      final companion = ItemsCompanion(
        id: Value(id),
        itemCode: Value(items.itemCode ?? ''),
        barcode: Value(items.barcode?.isNotEmpty == true ? items.barcode : null),
        itemName: Value(items.itemName ?? ''),
        categoryId: Value(items.categoryId ?? 0),
        itemClass: Value(ItemClass.values.elementAtOrNull(items.itemClass ?? 0) ?? ItemClass.general),
        variantType: Value(VariantType.values.elementAtOrNull(items.variantType ?? 0) ?? VariantType.none),
        baseUnit: Value(items.baseUnit),
        hasVariants: Value(items.hasVariants ?? false),
        purchaseRate: Value(items.purchaseRate ?? 0),
        salesRate: Value(items.salesRate ?? 0),
        mrp: Value(items.mrp ?? 0),
        stock: Value(items.stock ?? 0),
        tax: Value(items.tax ?? 0),
        gstType: Value(items.salesInclusive == true ? 'Inclusive' : 'Exclusive'),
        hsnCode: Value(items.hsnCode),
        regionalName: Value(items.regionalNames?.isNotEmpty == true ? items.regionalNames!.first : null),
        manufacturerId: Value(items.manufacturerId),
        salesInclusive: Value(items.salesInclusive ?? false),
        purchaseInclusive: Value(items.purchaseInclusive ?? false),
        unit: Value(items.unit),
        netWeight: Value(items.netWeight),
        rack: Value(items.rack),
        imageUrl: imageUrlValue,
        isActive: Value(items.isActive ?? true),
        serialNumberAvailable: Value(items.serialNumberAvailable ?? false),
      );

      await itemDao.updateItem(companion);

      // Update variants
      if (items.hasVariants == true && items.variants != null) {
        final variantDao = ItemVariantDao(db);
        // Remove old variants and insert fresh ones
        await variantDao.deleteByItem(id);
        final branchIdStr = await SecureStorage.getBranchId();
        final branchId = int.tryParse(branchIdStr ?? '');
        for (final v in items.variants!) {
          await variantDao.insertVariant(ItemVariantsCompanion(
            itemId: Value(id),
            name: Value(v.name ?? ''),
            multiplier: Value(v.multiplier ?? 1.0),
            price: Value(v.price),
            mrp: Value(v.mrp),
            saleRate: Value(v.saleRate),
            purchaseRate: Value(v.purchaseRate),
            tax: Value(v.tax),
            stock: Value(v.stock ?? 0),
            barcode: Value(v.barcode),
            sortOrder: Value(v.sortOrder ?? 0),
            branchId: Value(branchId),
          ));
        }
      }

      NotifySnackBar.show('Item updated locally', SnackBarType.Success);
      await refreshItems(context: context);
      return true;
    } catch (e) {
      log('Offline updateItem error: $e');
      NotifySnackBar.show('Error updating item locally: $e', SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> updateItems({
    required String itemId,
    required AddItemsRequestModel items,
    required BuildContext context,
    File? imageFile,
  }) async {
    if (OfflineManager.isOffline) {
      return _updateItemOffline(
        context: context,
        itemId: itemId,
        items: items,
        imageFile: imageFile,
      );
    }
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      // Create FormData
      FormData formData = FormData.fromMap({
        if (items.itemCode != null && items.itemCode!.isNotEmpty)
          'itemCode': items.itemCode,
        if (items.barcode != null && items.barcode!.isNotEmpty)
          'barcode': items.barcode,
        'itemName': items.itemName,
        'categoryId': items.categoryId,
        'itemClass': items.itemClass,
        if (items.purchaseRate != null) 'purchaseRate': items.purchaseRate,
        if (items.salesRate != null) 'salesRate': items.salesRate,
        if (items.mrp != null) 'mrp': items.mrp,
        if (items.stock != null) 'stock': items.stock,
        if (items.tax != null) 'tax': items.tax,
        if (items.hsnCode != null && items.hsnCode!.isNotEmpty)
          'hsnCode': items.hsnCode,
        if (items.sacCode != null && items.sacCode!.isNotEmpty)
          'sacCode': items.sacCode,
        if (items.manufacturerId != null)
          'manufacturerId': items.manufacturerId,
        if (items.salesInclusive != null)
          'salesInclusive': items.salesInclusive,
        if (items.purchaseInclusive != null)
          'purchaseInclusive': items.purchaseInclusive,
        if (items.unit != null && items.unit!.isNotEmpty) 'unit': items.unit,
        if (items.netWeight != null) 'netWeight': items.netWeight,
        if (items.rack != null && items.rack!.isNotEmpty) 'rack': items.rack,
        // Variant fields
        if (items.variantType != null) 'variantType': items.variantType,
        if (items.baseUnit != null && items.baseUnit!.isNotEmpty)
          'baseUnit': items.baseUnit,
        if (items.hasVariants != null) 'hasVariants': items.hasVariants,
        if (items.isActive != null) 'isActive': items.isActive,
        if (items.serialNumberAvailable != null)
          'SerialNumberAvailable': items.serialNumberAvailable,
        if (items.alsoRental != null) 'alsoRental': items.alsoRental,
        if (items.rentalRate != null) 'rentalRate': items.rentalRate,
      });

      // Add regionalNames array items individually for proper FormData serialization
      if (items.regionalNames != null && items.regionalNames!.isNotEmpty) {
        for (int i = 0; i < items.regionalNames!.length; i++) {
          formData.fields.add(
            MapEntry('regionalNames[$i]', items.regionalNames![i]),
          );
        }
      }

      // Add variants array items individually for proper FormData serialization
      if (items.variants != null && items.variants!.isNotEmpty) {
        for (int i = 0; i < items.variants!.length; i++) {
          final variant = items.variants![i];
          log(
            "DEBUG variant[$i]: name=${variant.name}, saleRate=${variant.saleRate}, price=${variant.price}, mrp=${variant.mrp}, purchaseRate=${variant.purchaseRate}, tax=${variant.tax}, multiplier=${variant.multiplier}",
          );
          if (variant.name != null && variant.name!.isNotEmpty) {
            formData.fields.add(MapEntry('variants[$i].name', variant.name!));
          }
          if (variant.multiplier != null) {
            formData.fields.add(
              MapEntry(
                'variants[$i].multiplier',
                variant.multiplier.toString(),
              ),
            );
          }
          formData.fields.add(
            MapEntry('variants[$i].price', (variant.price ?? 0).toString()),
          );
          formData.fields.add(
            MapEntry('variants[$i].mrp', (variant.mrp ?? 0).toString()),
          );
          formData.fields.add(
            MapEntry(
              'variants[$i].saleRate',
              (variant.saleRate ?? 0).toString(),
            ),
          );
          formData.fields.add(
            MapEntry(
              'variants[$i].purchaseRate',
              (variant.purchaseRate ?? 0).toString(),
            ),
          );
          formData.fields.add(
            MapEntry('variants[$i].tax', (variant.tax ?? 0).toString()),
          );
          if (variant.stock != null) {
            formData.fields.add(
              MapEntry('variants[$i].stock', variant.stock.toString()),
            );
          }
          if (variant.barcode != null && variant.barcode!.isNotEmpty) {
            formData.fields.add(
              MapEntry('variants[$i].barcode', variant.barcode!),
            );
          }
          if (variant.sortOrder != null) {
            formData.fields.add(
              MapEntry('variants[$i].sortOrder', variant.sortOrder.toString()),
            );
          }
          if (variant.rentalRate != null) {
            formData.fields.add(
              MapEntry('variants[$i].rentalRate', variant.rentalRate.toString()),
            );
          }
        }
      }

      // Add serialNumbers array items individually when provided
      if (items.serialNumbers != null && items.serialNumbers!.isNotEmpty) {
        for (int i = 0; i < items.serialNumbers!.length; i++) {
          formData.fields.add(
            MapEntry('SerialNumbers[$i]', items.serialNumbers![i]),
          );
        }
      }

      // Add image file if provided
      if (imageFile != null) {
        String fileName = imageFile.path.split(Platform.pathSeparator).last;
        String fileExtension = fileName.split('.').last.toLowerCase();

        // Determine content type based on file extension
        MediaType contentType;
        switch (fileExtension) {
          case 'jpg':
          case 'jpeg':
            contentType = MediaType('image', 'jpeg');
            break;
          case 'png':
            contentType = MediaType('image', 'png');
            break;
          case 'gif':
            contentType = MediaType('image', 'gif');
            break;
          case 'webp':
            contentType = MediaType('image', 'webp');
            break;
          default:
            contentType = MediaType('image', 'jpeg');
        }

        formData.files.add(
          MapEntry(
            'Image',
            await MultipartFile.fromFile(
              imageFile.path,
              filename: fileName,
              contentType: contentType,
            ),
          ),
        );
      }

      // Use KOT endpoint if module is kitchen_order_ticket
      final moduleName = await SecureStorage.getUserModuleName();
      final endpoint = moduleName == 'kitchen_order_ticket'
          ? ApiEndpoint.updateKotItem + itemId
          : ApiEndpoint.updateItem + itemId;

      final response = await apiProvider.put(
        endpoint,
        body: formData,
        requiresAuth: true,
      );

      if (response != null) {
        NotifySnackBar.show("Item updated successfully", SnackBarType.Success);
        // Refresh items after updating and reapply filters
        await refreshItems(context: context);
        return true;
      } else {
        NotifySnackBar.show("Failed to update item", SnackBarType.Fail);
        return false;
      }
    } on DioException catch (e) {
      String errorMessage = 'Failed to update item';
      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map<String, dynamic> && data.containsKey('error')) {
          errorMessage = data['error'];
        } else if (data is String && data.isNotEmpty) {
          errorMessage = data;
        }
      }
      NotifySnackBar.show(errorMessage, SnackBarType.Fail);
      return false;
    } catch (e) {
      NotifySnackBar.show(
        "Error updating item: ${e.toString()}",
        SnackBarType.Fail,
      );
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  deleteItems({required String itemId, required BuildContext context}) async {
    if (OfflineManager.isOffline) {
      try {
        LoaderOverlay.show(context);
        final id = int.tryParse(itemId);
        if (id == null) {
          NotifySnackBar.show('Invalid item ID', SnackBarType.Fail);
          return;
        }
        final db = AppDatabase.instance;
        final itemDao = ItemDao(db);
        final variantDao = ItemVariantDao(db);
        await variantDao.deleteByItem(id);
        await itemDao.deleteItem(id);
        NotifySnackBar.show('Item deleted locally', SnackBarType.Success);
        await refreshItems(context: context);
      } catch (e) {
        NotifySnackBar.show('Error deleting item: $e', SnackBarType.Fail);
      } finally {
        LoaderOverlay.hide();
      }
      return;
    }
    try {
      LoaderOverlay.show(context);
      ApiProvider apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        ApiEndpoint.deleteItem + itemId,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic> && (response.containsKey('message') || response.containsKey('error'))) {
        // API returned an error message (e.g., 409 Conflict)
        NotifySnackBar.show(response['message'] ?? response['error'], SnackBarType.Fail);
      } else if (response != null) {
        NotifySnackBar.show("Item deleted successfully", SnackBarType.Success);
        // Refresh items after deleting and reapply filters
        await refreshItems(context: context);
      } else {
        NotifySnackBar.show("Failed to delete item", SnackBarType.Fail);
      }
    } catch (e) {
      NotifySnackBar.show(
        "Error deleting item: ${e.toString()}",
        SnackBarType.Fail,
      );
    } finally {
      LoaderOverlay.hide();
    }
  }

  // Fetch branches from API
  Future<void> loadBranches() async {
    try {
      _isLoadingBranches = true;
      notifyListeners();

      if (OfflineManager.isOffline) {
        final db = AppDatabase.instance;
        final rows = await db.select(db.branches).get();
        _branches = rows
            .map((r) => {
                  'id': r.id.toString(),
                  'name': r.branchName ?? 'Unknown Branch',
                })
            .toList();
        _isLoadingBranches = false;
        notifyListeners();
        return;
      }

      ApiProvider apiProvider = ApiProvider();
      final response = await apiProvider.get(
        ApiEndpoint.getBranch,
        requiresAuth: true,
      );

      // Build branches list from API response
      _branches = [];

      if (response != null) {
        List<dynamic> branchList = [];

        // Handle wrapped response with 'branch' or 'branches' array
        if (response is Map &&
            (response['branch'] is List || response['branches'] is List)) {
          branchList = (response['branch'] is List)
              ? response['branch']
              : response['branches'];
        } else if (response is List) {
          // Fallback for direct array response
          branchList = response;
        }

        for (var branch in branchList) {
          if (branch is Map) {
            _branches.add({
              'id': branch['id']?.toString() ?? '',
              'name': branch['branchName']?.toString() ?? 'Unknown Branch',
            });
          }
        }
      }

      _isLoadingBranches = false;
      notifyListeners();
    } catch (e) {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  // Apply first branch filter (for initial load)
  void applyFirstBranchFilter() {
    if (_branches.isNotEmpty) {
      _selectedBranch = int.tryParse(_branches.first['id']?.toString() ?? '');
    } else {
      _selectedBranch = null;
    }
    _selectedCategory = null;
    _selectedItemCode = null;
    _selectedStockStatus = null;
    _searchQuery = '';
    _hasActiveFilters = false;
    // Branch is already set before getItems is called in _loadItems,
    // so just apply local filters on already-fetched data
    _applyFiltersAndSearch();
  }

  // Set initial branch without triggering API call (used before first getItems)
  void setInitialBranch(int? branchId) {
    _selectedBranch = branchId;
  }

  // Apply branch filter
  void selectBranch(String? branchId) {
    if (branchId == null && _branches.isNotEmpty) {
      _selectedBranch = int.tryParse(_branches.first['id']?.toString() ?? '');
    } else {
      _selectedBranch = int.tryParse(branchId ?? '');
    }

    _updateHasActiveFilters();
    _applyFiltersAndSearch();
  }

  // Update the hasActiveFilters flag
  // Only show as "active filters" if filters other than the default first branch are applied
  void _updateHasActiveFilters() {
    // Check if branch is different from first branch (non-default selection)
    bool isBranchFilterActive =
        _selectedBranch != null &&
        _branches.isNotEmpty &&
        _selectedBranch != _branches.first['id']?.toString();

    _hasActiveFilters =
        _selectedCategory != null ||
        _selectedItemCode != null ||
        _selectedStockStatus != null ||
        isBranchFilterActive;
  }

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ---------------- API permissions----------------

  List<GetAllPermissions> _getAllPermissions = [];
  List<GetAllPermissions> get getAllPermissions => _getAllPermissions;

  Future<void> fetchAllPermissions({
    required BuildContext context,
    bool showLoader = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getAllPermissions = [];
    if (showLoader) LoaderOverlay.show(context);
    notifyListeners();

    try {
      if (OfflineManager.isOffline) {
        final cached = await SecureStorage.getPermissionsJson();
        if (cached != null && cached.isNotEmpty) {
          _getAllPermissions = [getAllPermissionsFromJson(cached)];
        } else {
          _getAllPermissions = [];
        }
      } else {
        final apiProvider = ApiProvider();
        final response = await apiProvider.get(
          "/api/Permission/my",
          requiresAuth: true,
        );

        if (response != null) {
          final jsonString = jsonEncode(response);
          _getAllPermissions = [getAllPermissionsFromJson(jsonString)];
        } else {
          _getAllPermissions = [];
        }
      }

      log("_getAllPermissions count ---> ${_getAllPermissions.length}");
    } catch (e) {
      _errorMessage = e.toString();
      log("_getAllPermissions error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      if (showLoader) LoaderOverlay.hide();
      notifyListeners();
    }
  }

  // ---------------- API FETCH ITEM MOVEMENT HISTORY----------------

  List<GetStockmovementHistory> _getItemMovementHistory = [];
  List<GetStockmovementHistory> get getItemMovementHistory =>
      _getItemMovementHistory;

  Future<void> fetchItemMovementHistory({
    required BuildContext context,
    required int id,
    String? fromDate,
    String? toDate,
  }) async {
    if (OfflineManager.isOffline) {
      await _fetchItemMovementHistoryOffline(
        id: id,
        fromDate: fromDate,
        toDate: toDate,
      );
      return;
    }
    _isLoading = true;
    _errorMessage = null;
    _getItemMovementHistory = [];
    LoaderOverlay.show(context);
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      String endpoint = "/api/Items/$id/stock-movement-history";
      final queryParams = <String>[];
      if (fromDate != null) queryParams.add("fromDate=$fromDate");
      if (toDate != null) queryParams.add("toDate=$toDate");
      if (queryParams.isNotEmpty) {
        endpoint += "?${queryParams.join("&")}";
      }
      final response = await apiProvider.get(endpoint, requiresAuth: true);

      final jsonString = jsonEncode(response);
      _getItemMovementHistory = [getStockmovementHistoryFromJson(jsonString)];

      log(
        "_getItemMovementHistory count ---> ${_getItemMovementHistory.length}",
      );
    } catch (e) {
      _errorMessage = e.toString();
      log("_getItemMovementHistory error ---> $_errorMessage");
    } finally {
      _isLoading = false;
      LoaderOverlay.hide();
      notifyListeners();
    }
  }

  Future<void> _fetchItemMovementHistoryOffline({
    required int id,
    String? fromDate,
    String? toDate,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _getItemMovementHistory = [];
    notifyListeners();

    try {
      final db = AppDatabase.instance;

      // Parse date filters
      final from = fromDate != null ? DateTime.tryParse(fromDate) : null;
      final to = toDate != null
          ? DateTime.tryParse(toDate)?.add(const Duration(days: 1))
          : null;

      // ── Item details ──
      final itemDao = ItemDao(db);
      final item = await (db.select(db.items)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (item == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      // ── Customer lookup ──
      final allCustomers = await db.select(db.customers).get();
      final customerMap = {for (final c in allCustomers) c.id: c.name};

      // ── Vendor lookup ──
      final allVendors = await db.select(db.vendors).get();
      final vendorMap = {for (final v in allVendors) v.id: v.vendorName};

      final List<Movement> movements = [];

      // ── Opening Stock ──
      final openingRows = await (db.select(db.openingStocks)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final os in openingRows) {
        if (_inRange(os.openingDate, from, to)) {
          movements.add(Movement(
            movementType: 'Opening Stock',
            referenceNumber: null,
            referenceId: os.id,
            quantityMoved: os.quantity,
            rate: os.cost,
            taxPercent: 0,
            taxAmount: 0,
            totalAmount: os.quantity * os.cost,
            movementDate: os.openingDate,
            partyName: null,
            remarks: null,
          ));
        }
      }

      // ── Sales (outgoing) ──
      final salesItemRows = await (db.select(db.salesItems)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final si in salesItemRows) {
        final header = await (db.select(db.salesHeaders)
              ..where((t) => t.id.equals(si.salesHeaderId)))
            .getSingleOrNull();
        if (header == null) continue;
        final movDate = header.invoiceDate ?? header.createdAt;
        if (!_inRange(movDate, from, to)) continue;
        movements.add(Movement(
          movementType: 'Sale',
          referenceNumber: header.invoiceNumber,
          referenceId: header.id,
          quantityMoved: -si.quantity,
          rate: si.rate,
          taxPercent: si.taxPercent,
          taxAmount: si.tax,
          totalAmount: si.amount,
          movementDate: movDate,
          partyName: header.customerId != null
              ? customerMap[header.customerId]
              : null,
          remarks: null,
        ));
      }

      // ── Sales Returns (incoming) ──
      final srItemRows = await (db.select(db.salesReturnItems)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final sri in srItemRows) {
        final header = await (db.select(db.salesReturnHeaders)
              ..where((t) => t.id.equals(sri.salesReturnHeaderId)))
            .getSingleOrNull();
        if (header == null) continue;
        final movDate = header.returnDate;
        if (!_inRange(movDate, from, to)) continue;
        movements.add(Movement(
          movementType: 'Sales Return',
          referenceNumber: header.returnNumber,
          referenceId: header.id,
          quantityMoved: sri.quantity,
          rate: sri.rate,
          taxPercent: 0,
          taxAmount: sri.tax,
          totalAmount: sri.amount,
          movementDate: movDate,
          partyName: header.customerName ??
              (header.customerId != null
                  ? customerMap[header.customerId]
                  : null),
          remarks: null,
        ));
      }

      // ── Purchases (incoming) ──
      final purchaseItemRows = await (db.select(db.purchaseItems)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final pi in purchaseItemRows) {
        final header = await (db.select(db.purchaseHeaders)
              ..where((t) => t.purchaseId.equals(pi.purchaseId)))
            .getSingleOrNull();
        if (header == null) continue;
        final movDate = header.invoiceDate;
        if (!_inRange(movDate, from, to)) continue;
        movements.add(Movement(
          movementType: 'Purchase',
          referenceNumber: header.invoiceNumber,
          referenceId: header.purchaseId,
          quantityMoved: pi.quantity,
          rate: pi.rate,
          taxPercent: pi.taxPercent,
          taxAmount: pi.taxAmount,
          totalAmount: pi.lineTotal,
          movementDate: movDate,
          partyName: vendorMap[header.vendorId],
          remarks: header.remarks,
        ));
      }

      // ── Stock Adjustments ──
      final adjustRows = await (db.select(db.stockAdjustments)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final adj in adjustRows) {
        if (!_inRange(adj.adjustmentDate, from, to)) continue;
        movements.add(Movement(
          movementType: 'Adjustment',
          referenceNumber: null,
          referenceId: adj.id,
          quantityMoved: adj.difference,
          rate: 0,
          taxPercent: 0,
          taxAmount: 0,
          totalAmount: 0,
          movementDate: adj.adjustmentDate,
          partyName: null,
          remarks: adj.reason,
        ));
      }

      // ── Purchase Returns (outgoing) ──
      final prItemRows = await (db.select(db.purchaseReturnItems)
            ..where((t) => t.itemId.equals(id)))
          .get();
      for (final pri in prItemRows) {
        final header = await (db.select(db.purchaseReturns)
              ..where((t) => t.purchaseReturnId.equals(pri.purchaseReturnId)))
            .getSingleOrNull();
        if (header == null) continue;
        final movDate = header.returnDate;
        if (!_inRange(movDate, from, to)) continue;
        movements.add(Movement(
          movementType: 'Purchase Return',
          referenceNumber: header.returnNumber,
          referenceId: header.purchaseReturnId,
          quantityMoved: -pri.quantity,
          rate: pri.rate,
          taxPercent: pri.taxPercent,
          taxAmount: pri.taxAmount,
          totalAmount: pri.lineTotal,
          movementDate: movDate,
          partyName: vendorMap[header.vendorId],
          remarks: header.remarks,
        ));
      }

      // Sort by date ascending, compute running stockAfterMovement
      movements.sort((a, b) =>
          (a.movementDate ?? DateTime(0))
              .compareTo(b.movementDate ?? DateTime(0)));

      double running = 0;
      for (final m in movements) {
        running += (m.quantityMoved ?? 0).toDouble();
        m.stockAfterMovement = running;
      }

      _getItemMovementHistory = [
        GetStockmovementHistory(
          itemId: item.id,
          itemCode: item.itemCode,
          itemName: item.itemName,
          currentStock: item.stock,
          movements: movements,
        ),
      ];

      log('_fetchItemMovementHistoryOffline movements: ${movements.length}');
    } catch (e) {
      _errorMessage = e.toString();
      log('_fetchItemMovementHistoryOffline error: $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _inRange(DateTime date, DateTime? from, DateTime? to) {
    if (from != null && date.isBefore(from)) return false;
    if (to != null && date.isAfter(to)) return false;
    return true;
  }
}
