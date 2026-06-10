import 'dart:developer';

import 'package:accounting_flutter/model/response_model/online_catalog_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/widgets/loader_overlay.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class OnlineCatalogController extends ChangeNotifier {
  List<OnlineCatalogItem> _catalogItems = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<OnlineCatalogItem> get catalogItems => _catalogItems;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Group items by category
  Map<String, List<OnlineCatalogItem>> get itemsByCategory {
    final Map<String, List<OnlineCatalogItem>> grouped = {};
    for (final item in _catalogItems) {
      final category = item.categoryName ?? 'Other';
      grouped.putIfAbsent(category, () => []).add(item);
    }
    return grouped;
  }

  /// Get unique category names
  List<String> get categories => itemsByCategory.keys.toList();

  Future<void> fetchCatalog({required int branchId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.onlineCatalog}$branchId',
        requiresAuth: true,
      );

      if (response != null && response is List) {
        _catalogItems = response
            .map((e) =>
                OnlineCatalogItem.fromJson(e as Map<String, dynamic>))
            .toList();
        // Sort by displayOrder
        _catalogItems.sort((a, b) =>
            (a.displayOrder ?? 0).compareTo(b.displayOrder ?? 0));
      } else {
        _catalogItems = [];
      }
    } catch (e) {
      log("Fetch online catalog error: $e");
      _errorMessage = "Failed to load catalog";
      _catalogItems = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int?> addCatalogItem({
    required BuildContext context,
    required int branchId,
    required Map<String, dynamic> body,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.post(
        '${ApiEndpoint.onlineCatalog}$branchId',
        body: body,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return null;
        }
        NotifySnackBar.show(
          response['message'] ?? "Item added to catalog",
          SnackBarType.Success,
        );
        // Refresh the catalog
        await fetchCatalog(branchId: branchId);
        return response['id'] as int?;
      } else {
        NotifySnackBar.show("Failed to add item", SnackBarType.Fail);
        return null;
      }
    } catch (e) {
      log("Add catalog item error: $e");
      NotifySnackBar.show("Failed to add item", SnackBarType.Fail);
      return null;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> updateCatalogItem({
    required BuildContext context,
    required int itemId,
    required int branchId,
    required Map<String, dynamic> body,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.onlineCatalogItem}$itemId',
        body: body,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        NotifySnackBar.show(
          response['message'] ?? "Catalog item updated.",
          SnackBarType.Success,
        );
        await fetchCatalog(branchId: branchId);
        return true;
      } else {
        NotifySnackBar.show("Failed to update item", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Update catalog item error: $e");
      NotifySnackBar.show("Failed to update item", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  Future<bool> updateHighlights({
    required BuildContext context,
    required int itemId,
    required int branchId,
    required List<Map<String, dynamic>> highlights,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.onlineCatalogItem}$itemId/highlights',
        body: highlights,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        NotifySnackBar.show(
          response['message'] ?? "Highlights saved.",
          SnackBarType.Success,
        );
        await fetchCatalog(branchId: branchId);
        return true;
      } else {
        NotifySnackBar.show("Failed to update highlights", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Update highlights error: $e");
      NotifySnackBar.show("Failed to update highlights", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Upload images to a catalog item
  Future<bool> uploadImages({
    required BuildContext context,
    required int catalogItemId,
    required FormData formData,
    bool showLoader = true,
  }) async {
    try {
      if (showLoader) LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.postFormData(
        '${ApiEndpoint.onlineCatalogImages}$catalogItemId/images',
        formData: formData,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        return true;
      } else {
        NotifySnackBar.show("Failed to upload images", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Upload images error: $e");
      NotifySnackBar.show("Failed to upload images", SnackBarType.Fail);
      return false;
    } finally {
      if (showLoader) LoaderOverlay.hide();
    }
  }

  /// Update variants for a catalog item
  Future<bool> updateVariants({
    required BuildContext context,
    required int itemId,
    required int branchId,
    required List<Map<String, dynamic>> variants,
  }) async {
    try {
      LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.put(
        '${ApiEndpoint.onlineCatalogVariants}$itemId/variants',
        body: variants,
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        NotifySnackBar.show(
          response['message'] ?? "Variants saved.",
          SnackBarType.Success,
        );
        await fetchCatalog(branchId: branchId);
        return true;
      } else {
        NotifySnackBar.show("Failed to update variants", SnackBarType.Fail);
        return false;
      }
    } catch (e) {
      log("Update variants error: $e");
      NotifySnackBar.show("Failed to update variants", SnackBarType.Fail);
      return false;
    } finally {
      LoaderOverlay.hide();
    }
  }

  /// Delete a catalog image by imageId
  Future<bool> deleteImage({
    required BuildContext context,
    required int imageId,
    bool showLoader = true,
  }) async {
    try {
      if (showLoader) LoaderOverlay.show(context);
      final apiProvider = ApiProvider();

      final response = await apiProvider.delete(
        '${ApiEndpoint.onlineCatalogDeleteImage}$imageId',
        requiresAuth: true,
      );

      if (response != null && response is Map<String, dynamic>) {
        if (response['error'] != null) {
          NotifySnackBar.show(response['error'], SnackBarType.Fail);
          return false;
        }
        return true;
      }
      return true;
    } catch (e) {
      log("Delete image error: $e");
      NotifySnackBar.show("Failed to delete image", SnackBarType.Fail);
      return false;
    } finally {
      if (showLoader) LoaderOverlay.hide();
    }
  }
}
