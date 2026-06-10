import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/category_dao.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

/// Represents one row in the offline stock adjustment list.
class OfflineStockItem {
  final Item item;
  final ItemVariant? variant;

  OfflineStockItem({required this.item, this.variant});

  double get currentStock {
    if (variant != null) return (variant!.stock).toDouble();
    return item.stock.toDouble();
  }

  String get displayName => item.itemName;
}

class OfflineStockAdjustmentController extends ChangeNotifier {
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
  List<OfflineStockItem> _items = [];
  List<OfflineStockItem> get items => _items;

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
      log('OfflineStockAdjustment: error loading categories: $e');
    }
    _isCategoriesLoading = false;
    notifyListeners();
  }

  // ── Select category chip ──────────────────────────────────────────
  Future<void> selectCategory({
    required int index,
    required int? categoryId,
  }) async {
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
      rawItems = rawItems.where((i) => i.isActive).toList();

      final result = <OfflineStockItem>[];
      for (final item in rawItems) {
        result.add(OfflineStockItem(item: item));
      }
      _items = result;
    } catch (e) {
      log('OfflineStockAdjustment: error loading items: $e');
    }
    _isItemsLoading = false;
    notifyListeners();
  }

  /// Returns variants for a given item (variantType == feature/2).
  Future<List<ItemVariant>> loadVariants(int itemId) async {
    try {
      final variants = await _variantDao.getByItem(itemId);
      return variants.where((v) => v.isActive).toList();
    } catch (e) {
      log('OfflineStockAdjustment: error loading variants for item $itemId: $e');
      return [];
    }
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
      final rawItems = await _itemDao.search(query.trim());
      final activeItems = rawItems.where((i) => i.isActive).toList();
      _items = activeItems.map((i) => OfflineStockItem(item: i)).toList();
    } catch (e) {
      log('OfflineStockAdjustment: error searching items: $e');
    }
    _isItemsLoading = false;
    notifyListeners();
  }

  // ── Update stock in local DB ──────────────────────────────────────
  /// Each entry: { 'itemId': int, 'variantId': int?, 'newQuantity': double }
  Future<bool> updateStock(List<Map<String, dynamic>> updates) async {
    if (updates.isEmpty) return false;
    _isUpdating = true;
    notifyListeners();
    try {
      for (final u in updates) {
        final double newQty = (u['newQuantity'] as num).toDouble();
        final int? variantId = u['variantId'] as int?;
        final int itemId = u['itemId'] as int;

        if (variantId != null && variantId != 0) {
          // Update variant stock
          final companion = ItemVariantsCompanion(
            id: Value(variantId),
            stock: Value(newQty),
          );
          await _variantDao.updateVariant(companion);
        } else {
          // Update item stock
          final companion = ItemsCompanion(
            id: Value(itemId),
            stock: Value(newQty),
          );
          await _itemDao.updateItem(companion);
        }
      }
      // Reload items to reflect updated stock
      await loadItems();
      _isUpdating = false;
      notifyListeners();
      return true;
    } catch (e) {
      log('OfflineStockAdjustment: error updating stock: $e');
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
