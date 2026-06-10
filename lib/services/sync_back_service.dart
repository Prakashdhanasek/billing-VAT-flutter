import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:http_parser/http_parser.dart';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';

/// Pushes locally-created data (sales, items) to the server.
/// Call this when the device regains connectivity.
class SyncBackService {
  final AppDatabase _db;
  final ApiProvider _api;

  SyncBackService({AppDatabase? db, ApiProvider? api})
      : _db = db ?? AppDatabase.instance,
        _api = api ?? ApiProvider();

  /// Returns the number of pending (un-synced) sales.
  Future<int> pendingCount() async {
    final rows = await (_db.select(_db.pendingSales)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    return rows.length;
  }

  /// Attempt to push all pending sales to the API.
  /// Returns the number of successfully synced sales.
  /// Skipped entirely for offline-plan users (no server to push to).
  Future<int> syncPendingSales() async {
    if (OfflineManager.isOffline) return 0;

    final pending = await (_db.select(_db.pendingSales)
          ..where((t) => t.isSynced.equals(false)))
        .get();

    if (pending.isEmpty) return 0;

    int synced = 0;

    for (final sale in pending) {
      try {
        final body = jsonDecode(sale.jsonPayload) as Map<String, dynamic>;

        // Always inject branchId from SecureStorage — the queued value may be
        // 0 (null-coalesced), or a local SQLite auto-increment ID that the
        // server doesn't recognise.
        final storedBranchStr = await SecureStorage.getBranchId();
        final serverBranchId = int.tryParse(storedBranchStr ?? '') ?? 0;
        final originalBranchId = body['branchId'];
        if (serverBranchId > 0) {
          body['branchId'] = serverBranchId;
          if (originalBranchId != serverBranchId) {
            log('SyncBackService: Patched branchId $originalBranchId → $serverBranchId for sale #${sale.id}');
          }
        } else {
          log('SyncBackService: WARNING — no valid branchId in SecureStorage, sending original: $originalBranchId for sale #${sale.id}');
        }

        // Check if this is an update or a create
        final pendingAction = body.remove('_pendingAction');
        final invoiceId = body.remove('_invoiceId');

        final dynamic response;
        if (pendingAction == 'update' && invoiceId != null) {
          response = await _api.put(
            '${ApiEndpoint.getPosSaleById}$invoiceId',
            body: body,
            requiresAuth: true,
          );
        } else {
          response = await _api.post(
            ApiEndpoint.createPosSale,
            body: body,
            requiresAuth: true,
          );
        }

        if (response != null) {
          final success = response is Map ? response['success'] : true;
          if (success != false) {
            await (_db.update(_db.pendingSales)
                  ..where((t) => t.id.equals(sale.id)))
                .write(const PendingSalesCompanion(
              isSynced: Value(true),
            ));
            synced++;
            log('SyncBackService: Synced sale #${sale.id}');
          } else {
            final msg = response is Map ? response['message'] : 'API error';
            await (_db.update(_db.pendingSales)
                  ..where((t) => t.id.equals(sale.id)))
                .write(PendingSalesCompanion(
              errorMessage: Value(msg?.toString()),
            ));
            log('SyncBackService: API rejected sale #${sale.id} — $msg');
          }
        } else {
          // API returned null — network check failed during sync
          await (_db.update(_db.pendingSales)
                ..where((t) => t.id.equals(sale.id)))
              .write(const PendingSalesCompanion(
            errorMessage: Value('Network unavailable — will retry'),
          ));
          log('SyncBackService: Network unavailable for sale #${sale.id}');
        }
      } catch (e) {
        await (_db.update(_db.pendingSales)
              ..where((t) => t.id.equals(sale.id)))
            .write(PendingSalesCompanion(
          errorMessage: Value(e.toString()),
        ));
        log('SyncBackService: Failed sale #${sale.id} — $e');
      }
    }

    log('SyncBackService: Synced $synced / ${pending.length} pending sales');

    // Clean up successfully synced records to prevent DB bloat
    if (synced > 0) {
      await (_db.delete(_db.pendingSales)
            ..where((t) => t.isSynced.equals(true)))
          .go();
    }

    return synced;
  }

  /// Returns the number of pending (un-synced) items.
  Future<int> pendingItemsCount() async {
    final rows = await (_db.select(_db.pendingItems)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    return rows.length;
  }

  /// Attempt to push all pending items to the API.
  /// Returns the number of successfully synced items.
  /// Skipped entirely for offline-plan users (no server to push to).
  Future<int> syncPendingItems() async {
    if (OfflineManager.isOffline) return 0;

    final pending = await (_db.select(_db.pendingItems)
          ..where((t) => t.isSynced.equals(false)))
        .get();

    if (pending.isEmpty) return 0;

    int synced = 0;

    // Determine endpoint based on user module
    final moduleName = await SecureStorage.getUserModuleName();
    final endpoint = moduleName == 'kitchen_order_ticket'
        ? ApiEndpoint.addKotItem
        : ApiEndpoint.addItem;

    for (final item in pending) {
      try {
        final body = jsonDecode(item.jsonPayload) as Map<String, dynamic>;

        final serialNumberAvailable =
          body['serialNumberAvailable'] ?? body['SerialNumberAvailable'];
        final serialNumbers =
          (body['serialNumbers'] ?? body['SerialNumbers']) as List?;

        // Build FormData (mirrors the online addItem logic)
        final formData = FormData.fromMap({
          if (body['barcode'] != null) 'barcode': body['barcode'],
          'itemName': body['itemName'],
          'categoryId': body['categoryId'],
          'itemClass': body['itemClass'],
          if (body['hsnCode'] != null) 'hsnCode': body['hsnCode'],
          if (body['manufacturerId'] != null) 'manufacturerId': body['manufacturerId'],
          if (body['purchaseRate'] != null) 'purchaseRate': body['purchaseRate'],
          if (body['salesRate'] != null) 'salesRate': body['salesRate'],
          if (body['mrp'] != null) 'mrp': body['mrp'],
          if (body['stock'] != null) 'stock': body['stock'],
          if (body['tax'] != null) 'tax': body['tax'],
          if (body['salesInclusive'] != null) 'salesInclusive': body['salesInclusive'],
          if (body['purchaseInclusive'] != null) 'purchaseInclusive': body['purchaseInclusive'],
          if (body['unit'] != null) 'unit': body['unit'],
          if (body['netWeight'] != null) 'netWeight': body['netWeight'],
          if (body['rack'] != null) 'rack': body['rack'],
          if (body['variantType'] != null) 'variantType': body['variantType'],
          if (body['baseUnit'] != null) 'baseUnit': body['baseUnit'],
          if (body['hasVariants'] != null) 'hasVariants': body['hasVariants'],
          if (body['isActive'] != null) 'isActive': body['isActive'],
          if (serialNumberAvailable != null)
            'SerialNumberAvailable': serialNumberAvailable,
        });

        // Add BranchIds
        final branchIds = body['branchIds'] as List?;
        if (branchIds != null) {
          for (int i = 0; i < branchIds.length; i++) {
            formData.fields.add(MapEntry('BranchIds[$i]', branchIds[i].toString()));
          }
        }

        // Add regionalNames
        final regionalNames = body['regionalNames'] as List?;
        if (regionalNames != null) {
          for (int i = 0; i < regionalNames.length; i++) {
            formData.fields.add(MapEntry('regionalNames[$i]', regionalNames[i].toString()));
          }
        }

        // Add variants
        final variants = body['variants'] as List?;
        if (body['hasVariants'] == true && variants != null) {
          for (int i = 0; i < variants.length; i++) {
            final v = variants[i] as Map<String, dynamic>;
            if (v['name'] != null) formData.fields.add(MapEntry('variants[$i].name', v['name'].toString()));
            if (v['multiplier'] != null) formData.fields.add(MapEntry('variants[$i].multiplier', v['multiplier'].toString()));
            formData.fields.add(MapEntry('variants[$i].price', (v['price'] ?? 0).toString()));
            formData.fields.add(MapEntry('variants[$i].mrp', (v['mrp'] ?? 0).toString()));
            formData.fields.add(MapEntry('variants[$i].saleRate', (v['saleRate'] ?? 0).toString()));
            formData.fields.add(MapEntry('variants[$i].purchaseRate', (v['purchaseRate'] ?? 0).toString()));
            formData.fields.add(MapEntry('variants[$i].tax', (v['tax'] ?? 0).toString()));
            if (v['stock'] != null) formData.fields.add(MapEntry('variants[$i].stock', v['stock'].toString()));
            if (v['barcode'] != null) formData.fields.add(MapEntry('variants[$i].barcode', v['barcode'].toString()));
            if (v['sortOrder'] != null) formData.fields.add(MapEntry('variants[$i].sortOrder', v['sortOrder'].toString()));
          }
        }

        // Add serialNumbers when provided
        if (serialNumbers != null && serialNumbers.isNotEmpty) {
          for (int i = 0; i < serialNumbers.length; i++) {
            formData.fields.add(
              MapEntry('SerialNumbers[$i]', serialNumbers[i].toString()),
            );
          }
        }

        // Attach image if file still exists on disk
        if (item.imagePath != null && item.imagePath!.isNotEmpty) {
          final imageFile = File(item.imagePath!);
          if (await imageFile.exists()) {
            final fileName = imageFile.path.split(Platform.pathSeparator).last;
            final ext = fileName.split('.').last.toLowerCase();
            final subType = (ext == 'png') ? 'png' : (ext == 'gif') ? 'gif' : (ext == 'webp') ? 'webp' : 'jpeg';
            formData.files.add(MapEntry(
              'Image',
              await MultipartFile.fromFile(
                imageFile.path,
                filename: fileName,
                contentType: MediaType('image', subType),
              ),
            ));
          }
        }

        final response = await _api.postFormData(
          endpoint,
          formData: formData,
          requiresAuth: true,
        );

        if (response != null) {
          await (_db.update(_db.pendingItems)
                ..where((t) => t.id.equals(item.id)))
              .write(const PendingItemsCompanion(isSynced: Value(true)));
          synced++;
          log('SyncBackService: Synced item #${item.id}');
        }
      } catch (e) {
        await (_db.update(_db.pendingItems)
              ..where((t) => t.id.equals(item.id)))
            .write(PendingItemsCompanion(errorMessage: Value(e.toString())));
        log('SyncBackService: Failed item #${item.id} — $e');
      }
    }

    log('SyncBackService: Synced $synced / ${pending.length} pending items');
    return synced;
  }

  /// Returns the number of pending (un-synced) sales returns.
  Future<int> pendingSalesReturnsCount() async {
    final rows = await (_db.select(_db.pendingSalesReturns)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    return rows.length;
  }

  /// Attempt to push all pending sales returns to the API.
  /// Returns the number of successfully synced sales returns.
  /// Skipped entirely for offline-plan users (no server to push to).
  Future<int> syncPendingSalesReturns() async {
    if (OfflineManager.isOffline) return 0;

    final pending = await (_db.select(_db.pendingSalesReturns)
          ..where((t) => t.isSynced.equals(false)))
        .get();

    if (pending.isEmpty) return 0;

    int synced = 0;

    for (final sr in pending) {
      try {
        final body = jsonDecode(sr.jsonPayload) as Map<String, dynamic>;

        final response = await _api.post(
          ApiEndpoint.createSalesReturn,
          body: body,
          requiresAuth: true,
        );

        if (response != null) {
          await (_db.update(_db.pendingSalesReturns)
                ..where((t) => t.id.equals(sr.id)))
              .write(const PendingSalesReturnsCompanion(
            isSynced: Value(true),
          ));
          synced++;
          log('SyncBackService: Synced sales return #${sr.id}');
        }
      } catch (e) {
        await (_db.update(_db.pendingSalesReturns)
              ..where((t) => t.id.equals(sr.id)))
            .write(PendingSalesReturnsCompanion(
          errorMessage: Value(e.toString()),
        ));
        log('SyncBackService: Failed sales return #${sr.id} — $e');
      }
    }

    log('SyncBackService: Synced $synced / ${pending.length} pending sales returns');
    return synced;
  }

  /// Returns the number of pending (un-synced) quotations.
  Future<int> pendingQuotationsCount() async {
    final rows = await (_db.select(_db.pendingQuotations)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    return rows.length;
  }

  /// Attempt to push all pending quotations to the API.
  /// Skipped entirely for offline-plan users (no server to push to).
  Future<int> syncPendingQuotations() async {
    if (OfflineManager.isOffline) return 0;

    final pending = await (_db.select(_db.pendingQuotations)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    if (pending.isEmpty) return 0;
    int synced = 0;
    for (final q in pending) {
      try {
        final body = jsonDecode(q.jsonPayload) as Map<String, dynamic>;
        final response = await _api.post(
          ApiEndpoint.createQuatation,
          body: body,
          requiresAuth: true,
        );
        if (response != null) {
          await (_db.update(_db.pendingQuotations)
                ..where((t) => t.id.equals(q.id)))
              .write(const PendingQuotationsCompanion(
            isSynced: Value(true),
          ));
          synced++;
          log('SyncBackService: Synced quotation #${q.id}');
        }
      } catch (e) {
        await (_db.update(_db.pendingQuotations)
              ..where((t) => t.id.equals(q.id)))
            .write(PendingQuotationsCompanion(
          errorMessage: Value(e.toString()),
        ));
        log('SyncBackService: Failed quotation #${q.id} — $e');
      }
    }
    log('SyncBackService: Synced $synced / ${pending.length} pending quotations');
    return synced;
  }

  /// Returns the number of pending (un-synced) purchases.
  Future<int> pendingPurchasesCount() async {
    final rows = await (_db.select(_db.pendingPurchases)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    return rows.length;
  }

  /// Attempt to push all pending purchases to the API.
  /// Returns the number of successfully synced purchases.
  /// Skipped entirely for offline-plan users (no server to push to).
  Future<int> syncPendingPurchases() async {
    if (OfflineManager.isOffline) return 0;

    final pending = await (_db.select(_db.pendingPurchases)
          ..where((t) => t.isSynced.equals(false)))
        .get();

    if (pending.isEmpty) return 0;

    int synced = 0;

    for (final purchase in pending) {
      try {
        final body = jsonDecode(purchase.jsonPayload) as Map<String, dynamic>;

        final response = await _api.post(
          '/api/Purchase',
          body: body,
          requiresAuth: true,
        );

        if (response != null) {
          final success = response is Map ? response['purchaseId'] != null : true;
          if (success) {
            await (_db.update(_db.pendingPurchases)
                  ..where((t) => t.id.equals(purchase.id)))
                .write(const PendingPurchasesCompanion(
              isSynced: Value(true),
            ));
            synced++;
            log('SyncBackService: Synced purchase #${purchase.id}');
          } else {
            final msg = response is Map ? response['message'] : 'API error';
            await (_db.update(_db.pendingPurchases)
                  ..where((t) => t.id.equals(purchase.id)))
                .write(PendingPurchasesCompanion(
              errorMessage: Value(msg?.toString()),
            ));
            log('SyncBackService: API rejected purchase #${purchase.id} — $msg');
          }
        } else {
          // API returned null — network check failed during sync
          await (_db.update(_db.pendingPurchases)
                ..where((t) => t.id.equals(purchase.id)))
              .write(const PendingPurchasesCompanion(
            errorMessage: Value('Network unavailable — will retry'),
          ));
          log('SyncBackService: Network unavailable for purchase #${purchase.id}');
        }
      } catch (e) {
        await (_db.update(_db.pendingPurchases)
              ..where((t) => t.id.equals(purchase.id)))
            .write(PendingPurchasesCompanion(
          errorMessage: Value(e.toString()),
        ));
        log('SyncBackService: Failed purchase #${purchase.id} — $e');
      }
    }

    log('SyncBackService: Synced $synced / ${pending.length} pending purchases');

    // Clean up successfully synced records to prevent DB bloat
    if (synced > 0) {
      await (_db.delete(_db.pendingPurchases)
            ..where((t) => t.isSynced.equals(true)))
          .go();
    }

    return synced;
  }
}
