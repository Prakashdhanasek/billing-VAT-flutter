import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/category_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

/// A single item row in the offline price updater, including optional variant.
class OfflinePriceItem {
  final Item item;
  final ItemVariant? variant;

  OfflinePriceItem({required this.item, this.variant});

  String get displayName {
    if (variant != null && variant!.name.isNotEmpty) {
      return '${item.itemName} (${variant!.name})';
    }
    return item.itemName;
  }

  double get currentSalesRate {
    if (variant != null) {
      return (variant!.saleRate ?? variant!.price ?? item.salesRate).toDouble();
    }
    return item.salesRate.toDouble();
  }
}

class OfflinePriceUpdaterController extends ChangeNotifier {
  final CategoryDao _categoryDao = CategoryDao(AppDatabase.instance);
  final ItemDao _itemDao = ItemDao(AppDatabase.instance);
  final ItemVariantDao _variantDao = ItemVariantDao(AppDatabase.instance);

  // ── Loading states ────────────────────────────────────────────────
  bool _isCategoriesLoading = false;
  bool get isCategoriesLoading => _isCategoriesLoading;

  bool _isItemsLoading = false;
  bool get isItemsLoading => _isItemsLoading;

  bool _isUpdating = false;
  bool get isUpdating => _isUpdating;

  // ── Categories ────────────────────────────────────────────────────
  List<Category> _categories = [];
  List<Category> get categories => _categories;

  int _selectedCategoryIndex = 0;
  int get selectedCategoryIndex => _selectedCategoryIndex;

  int? _selectedCategoryId; // null = All
  int? get selectedCategoryId => _selectedCategoryId;

  // ── Items ─────────────────────────────────────────────────────────
  List<OfflinePriceItem> _items = [];
  List<OfflinePriceItem> get items => _items;

  // ── Search ────────────────────────────────────────────────────────
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  // ── Load categories from local DB ─────────────────────────────────
  Future<void> loadCategories() async {
    _isCategoriesLoading = true;
    notifyListeners();
    try {
      _categories = await _categoryDao.getAll();
    } catch (e) {
      log('OfflinePriceUpdater: error loading categories: $e');
    }
    _isCategoriesLoading = false;
    notifyListeners();
  }

  // ── Select category chip ──────────────────────────────────────────
  Future<void> selectCategory({required int index, required int? categoryId}) async {
    _selectedCategoryIndex = index;
    _selectedCategoryId = categoryId;
    _searchQuery = '';
    notifyListeners();
    await loadItems();
  }

  // ── Load items from local DB ──────────────────────────────────────
  Future<void> loadItems() async {
    _isItemsLoading = true;
    notifyListeners();
    try {
      List<Item> rawItems;
      if (_selectedCategoryId != null) {
        rawItems = await _itemDao.getByCategory(_selectedCategoryId!);
      } else {
        rawItems = await _itemDao.getAll();
      }

      // Filter active items only
      rawItems = rawItems.where((i) => i.isActive).toList();

      // Build flat list with variants expanded
      final result = <OfflinePriceItem>[];
      for (final item in rawItems) {
        if (item.hasVariants) {
          final variants = await _variantDao.getByItem(item.id);
          final activeVariants = variants.where((v) => v.isActive).toList();
          if (activeVariants.isEmpty) {
            result.add(OfflinePriceItem(item: item));
          } else {
            for (final v in activeVariants) {
              result.add(OfflinePriceItem(item: item, variant: v));
            }
          }
        } else {
          result.add(OfflinePriceItem(item: item));
        }
      }
      _items = result;
    } catch (e) {
      log('OfflinePriceUpdater: error loading items: $e');
    }
    _isItemsLoading = false;
    notifyListeners();
  }

  // ── Search ────────────────────────────────────────────────────────
  Future<void> searchItems(String query) async {
    _searchQuery = query;
    _isItemsLoading = true;
    notifyListeners();
    try {
      if (query.trim().isEmpty) {
        await loadItems();
        return;
      }
      // Search items by name/barcode
      final rawItems = await _itemDao.search(query.trim());
      // Also search variant names and collect their parent item IDs
      final matchedVariants = await _variantDao.searchByName(query.trim());
      final variantItemIds = matchedVariants.map((v) => v.itemId).toSet();
      // Load parent items for variant matches not already in rawItems
      final existingIds = rawItems.map((i) => i.id).toSet();
      for (final itemId in variantItemIds) {
        if (!existingIds.contains(itemId)) {
          try {
            final item = await _itemDao.getById(itemId);
            rawItems.add(item);
          } catch (_) {}
        }
      }
      final activeItems = rawItems.where((i) => i.isActive).toList();
      final result = <OfflinePriceItem>[];
      for (final item in activeItems) {
        if (item.hasVariants) {
          final variants = await _variantDao.getByItem(item.id);
          final activeVariants = variants.where((v) => v.isActive).toList();
          if (activeVariants.isEmpty) {
            result.add(OfflinePriceItem(item: item));
          } else {
            for (final v in activeVariants) {
              result.add(OfflinePriceItem(item: item, variant: v));
            }
          }
        } else {
          result.add(OfflinePriceItem(item: item));
        }
      }
      _items = result;
    } catch (e) {
      log('OfflinePriceUpdater: error searching items: $e');
    }
    _isItemsLoading = false;
    notifyListeners();
  }

  // ── Update sale rates in local DB ─────────────────────────────────
  /// [updates] list of {itemId, variantId, saleRate} maps.
  /// variantId == null → update Items table; variantId != null → update ItemVariants table.
  Future<bool> updateSaleRates(List<Map<String, dynamic>> updates) async {
    if (updates.isEmpty) return false;
    _isUpdating = true;
    notifyListeners();
    try {
      for (final u in updates) {
        final double newRate = (u['saleRate'] as num).toDouble();
        final int? variantId = u['variantId'] as int?;
        final int itemId = u['itemId'] as int;

        if (variantId != null) {
          final companion = ItemVariantsCompanion(
            id: Value(variantId),
            saleRate: Value(newRate),
          );
          await _variantDao.updateVariant(companion);
        } else {
          final companion = ItemsCompanion(
            id: Value(itemId),
            salesRate: Value(newRate),
          );
          await _itemDao.updateItem(companion);
        }
      }
      _isUpdating = false;
      notifyListeners();
      return true;
    } catch (e) {
      log('OfflinePriceUpdater: error updating rates: $e');
      _isUpdating = false;
      notifyListeners();
      return false;
    }
  }

  // ── Reset ─────────────────────────────────────────────────────────
  void resetData({bool notify = true}) {
    _categories = [];
    _items = [];
    _searchQuery = '';
    _selectedCategoryIndex = 0;
    _selectedCategoryId = null;
    _isCategoriesLoading = false;
    _isItemsLoading = false;
    _isUpdating = false;
    if (notify) notifyListeners();
  }
}
