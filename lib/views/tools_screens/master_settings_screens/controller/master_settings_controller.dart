import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/database/enums/db_enums.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/import_history_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/master_settings_screens/ui/import_preview_screen.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Top-level function for isolate — parses Excel bytes and returns headers + first 50 rows + total count
Map<String, dynamic> _parseExcelInIsolate(List<int> fileBytes) {
  try {
    final excel = Excel.decodeBytes(fileBytes);

    if (excel.tables.isEmpty) {
      return {'error': 'No sheets found in the Excel file'};
    }

    final sheetName = excel.tables.keys.first;
    final sheet = excel.tables[sheetName];

    if (sheet == null || sheet.rows.isEmpty) {
      return {'error': 'The selected sheet is empty'};
    }

    // Extract headers
    final headerRow = sheet.rows.first;
    final headers = headerRow
        .map((cell) => cell?.value?.toString().trim() ?? "")
        .where((h) => h.isNotEmpty)
        .toList();

    if (headers.isEmpty) {
      return {'error': 'No column headers found in the first row'};
    }

    // Extract data rows — only keep first 50 for preview
    final previewRows = <List<String>>[];
    int totalDataRows = 0;

    for (int i = 1; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      final values = List.generate(headers.length, (colIndex) {
        if (colIndex < row.length && row[colIndex] != null) {
          return row[colIndex]!.value?.toString().trim() ?? "";
        }
        return "";
      });

      if (values.any((v) => v.isNotEmpty)) {
        totalDataRows++;
        if (previewRows.length < 50) {
          previewRows.add(values);
        }
      }
    }

    return {
      'headers': headers,
      'previewRows': previewRows,
      'totalRows': totalDataRows,
    };
  } catch (e) {
    return {'error': 'Excel parse failed: $e'};
  }
}

/// Fast isolate function — counts rows and extracts headers using ZIP + XML scanning.
/// 10-100x faster than Excel.decodeBytes for large files because it skips full cell parsing.
Map<String, dynamic> _quickScanExcel(List<int> fileBytes) {
  try {
    final archive = ZipDecoder().decodeBytes(fileBytes);

    // Find shared strings (cell values stored as references)
    final sharedStrings = <String>[];
    final ssFile = archive.findFile('xl/sharedStrings.xml');
    if (ssFile != null) {
      final ssContent = utf8.decode(ssFile.content as List<int>);
      // Extract <t> tag contents from shared strings
      final tRegex = RegExp(r'<t[^>]*>([^<]*)</t>');
      for (final match in tRegex.allMatches(ssContent)) {
        sharedStrings.add(match.group(1) ?? '');
      }
    }

    // Find sheet1
    final sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    if (sheetFile == null) {
      return {'error': 'No worksheet found in the Excel file'};
    }

    final sheetContent = utf8.decode(sheetFile.content as List<int>);

    // Count <row tags for total rows
    final rowMatches = RegExp(r'<row ').allMatches(sheetContent);
    final totalRowCount = rowMatches.length;
    final totalDataRows = totalRowCount > 1 ? totalRowCount - 1 : 0;

    // Extract header row — find first <row ...>...</row> block
    final headers = <String>[];
    // Try r="1" first, then fall back to the very first <row> block
    var firstRowRegex = RegExp(r'<row\s[^>]*r="1"[^>]*>(.*?)</row>', dotAll: true);
    var firstRowMatch = firstRowRegex.firstMatch(sheetContent);
    if (firstRowMatch == null) {
      // Fallback: grab the first <row ...>...</row> regardless of attributes
      firstRowRegex = RegExp(r'<row[^>]*>(.*?)</row>', dotAll: true);
      firstRowMatch = firstRowRegex.firstMatch(sheetContent);
    }

    if (firstRowMatch != null) {
      final rowContent = firstRowMatch.group(1) ?? '';
      // Match cells — handle t="s" in any position within <c> tag attributes
      // Also handle <c> with closing </c> or self-closing variants
      final cellRegex = RegExp(r'<c\s[^>]*?>(.*?)</c>', dotAll: true);
      for (final cellMatch in cellRegex.allMatches(rowContent)) {
        final cellContent = cellMatch.group(0) ?? '';
        final innerContent = cellMatch.group(1) ?? '';

        // Extract cell type from attributes
        final typeMatch = RegExp(r't="([^"]*)"').firstMatch(cellContent);
        final cellType = typeMatch?.group(1) ?? '';

        // Extract value from <v>...</v>
        final valueMatch = RegExp(r'<v>([^<]*)</v>').firstMatch(innerContent);
        final cellValue = valueMatch?.group(1) ?? '';

        if (cellType == 's' && sharedStrings.isNotEmpty) {
          // Shared string reference
          final idx = int.tryParse(cellValue) ?? 0;
          if (idx < sharedStrings.length) {
            final val = sharedStrings[idx].trim();
            if (val.isNotEmpty) headers.add(val);
          }
        } else if (cellValue.isNotEmpty) {
          // Inline value
          final val = cellValue.trim();
          if (val.isNotEmpty) headers.add(val);
        }
      }
    }

    return {
      'headers': headers,
      'totalRows': totalDataRows,
    };
  } catch (e) {
    return {'error': 'Failed to scan file: $e'};
  }
}

/// Fast isolate function: Parse ALL Excel rows using ZIP+XML scanning and apply column mapping.
/// 10-100x faster than Excel.decodeBytes — skips full cell object creation.
/// Input: { 'fileBytes': List<int>, 'columnMapping': Map<String, int?>, 'headers': List<String> }
/// Returns: List<Map<String, dynamic>> — mapped items ready for API.
List<Map<String, dynamic>> _parseExcelWithMapping(Map<String, dynamic> input) {
  final fileBytes = input['fileBytes'] as List<int>;
  final columnMapping = Map<String, int?>.from(input['columnMapping'] as Map);

  const numericFields = {'purchaseRate', 'salesRate', 'mrp', 'quantity', 'gst'};
  const boolFields = {'purchaseInclusive', 'salesInclusive'};

  // Helper: convert column letters (A, B, ..., Z, AA, AB...) to 0-based index
  int colLettersToIndex(String letters) {
    int index = 0;
    for (int i = 0; i < letters.length; i++) {
      index = index * 26 + (letters.codeUnitAt(i) - 64); // A=1, B=2, ...
    }
    return index - 1; // 0-based
  }

  try {
    final archive = ZipDecoder().decodeBytes(fileBytes);

    // 1. Parse shared strings — each <si>...</si> is one entry
    final sharedStrings = <String>[];
    final ssFile = archive.findFile('xl/sharedStrings.xml');
    if (ssFile != null) {
      final ssContent = utf8.decode(ssFile.content as List<int>);
      final siRegex = RegExp(r'<si>(.*?)</si>', dotAll: true);
      final tRegex = RegExp(r'<t[^>]*>([^<]*)</t>');
      for (final siMatch in siRegex.allMatches(ssContent)) {
        final siContent = siMatch.group(1) ?? '';
        final buffer = StringBuffer();
        for (final tMatch in tRegex.allMatches(siContent)) {
          buffer.write(tMatch.group(1) ?? '');
        }
        sharedStrings.add(buffer.toString());
      }
    }

    // 2. Find sheet1
    final sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    if (sheetFile == null) return [];
    final sheetContent = utf8.decode(sheetFile.content as List<int>);

    // 3. Pre-compile regexes for performance
    final rowRegex = RegExp(r'<row[^>]*>(.*?)</row>', dotAll: true);
    final cellRegex = RegExp(r'<c\s[^>]*?>(.*?)</c>', dotAll: true);
    final refAttrRegex = RegExp(r'r="([A-Z]+)\d+"');
    final typeAttrRegex = RegExp(r't="([^"]*)"');
    final valueRegex = RegExp(r'<v>([^<]*)</v>');
    final inlineTextRegex = RegExp(r'<t[^>]*>([^<]*)</t>');

    final items = <Map<String, dynamic>>[];
    bool isFirstRow = true;
    int parsedCount = 0;

    for (final rowMatch in rowRegex.allMatches(sheetContent)) {
      // Skip header row (first row)
      if (isFirstRow) {
        isFirstRow = false;
        continue;
      }

      final rowContent = rowMatch.group(1) ?? '';
      final cellValues = <int, String>{}; // colIndex -> value

      for (final cellMatch in cellRegex.allMatches(rowContent)) {
        final fullCell = cellMatch.group(0) ?? '';
        final innerContent = cellMatch.group(1) ?? '';

        // Extract column index from r="XX99"
        final refMatch = refAttrRegex.firstMatch(fullCell);
        if (refMatch == null) continue;
        final colIndex = colLettersToIndex(refMatch.group(1)!);

        // Get cell type
        final typeMatch = typeAttrRegex.firstMatch(fullCell);
        final cellType = typeMatch?.group(1) ?? '';

        // Get cell value based on type
        String cellValue;
        if (cellType == 's') {
          // Shared string reference
          final vMatch = valueRegex.firstMatch(innerContent);
          final idx = int.tryParse(vMatch?.group(1) ?? '') ?? -1;
          cellValue = (idx >= 0 && idx < sharedStrings.length) ? sharedStrings[idx] : '';
        } else if (cellType == 'inlineStr') {
          // Inline string with <is><t>...</t></is>
          final buffer = StringBuffer();
          for (final tMatch in inlineTextRegex.allMatches(innerContent)) {
            buffer.write(tMatch.group(1) ?? '');
          }
          cellValue = buffer.toString();
        } else {
          // Numeric or other direct value
          final vMatch = valueRegex.firstMatch(innerContent);
          cellValue = vMatch?.group(1) ?? '';
        }

        final trimmed = cellValue.trim();
        if (trimmed.isNotEmpty) {
          cellValues[colIndex] = trimmed;
        }
      }

      if (cellValues.isEmpty) continue;

      // Apply column mapping
      final mapped = <String, dynamic>{};
      for (final entry in columnMapping.entries) {
        final fieldKey = entry.key;
        final colIdx = entry.value;
        if (colIdx != null && cellValues.containsKey(colIdx)) {
          mapped[fieldKey] = cellValues[colIdx];
        }
      }

      // Skip rows with no itemName
      if ((mapped['itemName'] ?? '').toString().trim().isEmpty) continue;

      // Convert numeric fields
      for (final field in numericFields) {
        if (mapped.containsKey(field)) {
          final parsed = double.tryParse(mapped[field].toString());
          if (parsed != null) {
            mapped[field] = parsed % 1 == 0 ? parsed.toInt() : parsed;
          } else {
            mapped.remove(field);
          }
        }
      }

      // Convert boolean fields
      for (final field in boolFields) {
        if (mapped.containsKey(field)) {
          final val = mapped[field].toString().trim().toLowerCase();
          mapped[field] = val == 'true' || val == 'yes' || val == '1';
        }
      }

      items.add(mapped);
      parsedCount++;
    }

    return items;
  } catch (e) {
    return [];
  }
}

class MasterSettingsController extends ChangeNotifier {
  final ApiProvider _apiProvider = ApiProvider();

  // Import data modules — built dynamically from branches + history
  List<Map<String, dynamic>> _importDataproducts = [];
  List<Map<String, dynamic>> get importDataproducts => _importDataproducts;

  // Import state
  double _readProgress = 0.0;
  double get readProgress => _readProgress;

  String _readStatus = "";
  String get readStatus => _readStatus;

  bool _isImporting = false;
  bool get isImporting => _isImporting;

  double _uploadProgress = 0.0;
  double get uploadProgress => _uploadProgress;

  String _uploadStatus = "";
  String get uploadStatus => _uploadStatus;

  String _uploadFileName = "";
  String get uploadFileName => _uploadFileName;

  Map<String, dynamic>? _lastImportResult;
  Map<String, dynamic>? get lastImportResult => _lastImportResult;

  // Import history
  List<ImportHistoryResponseModel> _importHistory = [];
  List<ImportHistoryResponseModel> get importHistory => _importHistory;

  bool _isLoadingHistory = false;
  bool get isLoadingHistory => _isLoadingHistory;

  bool _isLoadingHistoryPage = false;
  bool get isLoadingHistoryPage => _isLoadingHistoryPage;

  /// Reset all data (call on logout)
  void resetData() {
    _isImporting = false;
    _uploadProgress = 0.0;
    _uploadStatus = "";
    _uploadFileName = "";
    _lastImportResult = null;
    _importHistory = [];
    _isLoadingHistory = false;
    _isLoadingHistoryPage = false;
    _importDataproducts = [];
    notifyListeners();
  }

  /// Fetch import history from API and build branch-wise cards
  Future<void> fetchImportHistory({
    required BuildContext context,
    List<GetBranchResponseModel>? branches,
  }) async {
    if (OfflineManager.isOffline) {
      // Offline: build branch cards from local DB item counts
      try {
        _isLoadingHistory = true;
        notifyListeners();
        final dao = StoreDataDao(AppDatabase.instance);
        final localBranches = await dao.getAllBranches();
        final itemDao = ItemDao(AppDatabase.instance);
        _importDataproducts = await Future.wait(
          localBranches.map((branch) async {
            final items = await itemDao.getByBranch(branch.id);
            return {
              "icon": Icons.store_outlined,
              "title": branch.branchName ?? "Branch ${branch.id}",
              "records": items.length.toString(),
              "date": "",
              "branchId": branch.id,
              "branchType": branch.branchType ?? "",
            };
          }),
        );
      } catch (e) {
        log('fetchImportHistory offline error: $e');
      } finally {
        _isLoadingHistory = false;
        notifyListeners();
      }
      return;
    }
    try {
      _isLoadingHistory = true;
      _importHistory = [];
      notifyListeners();

      await _fetchHistoryFromApi();
      _buildBranchCards(branches ?? []);
    } catch (e) {
      log("Failed to fetch import history: $e");
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  /// Fetch import history only (for history screen) without rebuilding branch cards
  Future<void> fetchImportHistoryOnly() async {
    try {
      _isLoadingHistoryPage = true;
      notifyListeners();

      await _fetchHistoryFromApi();
    } catch (e) {
      log("Failed to fetch import history: $e");
    } finally {
      _isLoadingHistoryPage = false;
      notifyListeners();
    }
  }

  /// Shared API call to fetch history records
  Future<void> _fetchHistoryFromApi() async {
    final response = await _apiProvider.get(
      ApiEndpoint.importHistory,
      requiresAuth: true,
    );

    if (response != null && response is List) {
      _importHistory = response
          .map((e) => ImportHistoryResponseModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _importHistory.sort((a, b) {
        final aDate = DateTime.tryParse(a.importedAt ?? '') ?? DateTime(2000);
        final bDate = DateTime.tryParse(b.importedAt ?? '') ?? DateTime(2000);
        return bDate.compareTo(aDate);
      });
      log("Fetched ${_importHistory.length} import history records");
    } else {
      log("Import history response was null or not a list");
    }
  }

  /// Build one card per branch with its import history stats
  void _buildBranchCards(List<GetBranchResponseModel> branches) {
    final months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    _importDataproducts = branches.map((branch) {
      final branchIdStr = branch.id.toString();

      // Find history records that include this branch
      final branchHistory = _importHistory.where((h) {
        if (h.branchIds == null) return false;
        final ids = h.branchIds!.split(',').map((s) => s.trim()).toList();
        return ids.contains(branchIdStr);
      }).toList();

      int totalImported = 0;
      for (final record in branchHistory) {
        totalImported += record.imported ?? 0;
      }

      String dateStr = "";
      if (branchHistory.isNotEmpty && branchHistory.first.importedAt != null) {
        try {
          final date = DateTime.parse(branchHistory.first.importedAt!).toLocal();
          final day = date.day.toString().padLeft(2, '0');
          dateStr = "$day ${months[date.month]} ${date.year}";
        } catch (_) {
          dateStr = branchHistory.first.importedAt ?? "";
        }
      }

      return {
        "icon": Icons.store_outlined,
        "title": branch.branchName ?? "Branch ${branch.id}",
        "records": totalImported.toString(),
        "date": dateStr,
        "branchId": branch.id,
        "branchType": branch.branchType ?? "",
      };
    }).toList();
  }

  /// Pick an Excel file, parse it locally, and show preview screen
  Future<void> pickAndPreviewItems({
    required BuildContext context,
    required List<int> branchIds,
  }) async {
    try {
      // 1. Pick Excel file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        log("File picker cancelled");
        return;
      }

      final file = result.files.first;
      if (file.path == null) {
        NotifySnackBar.show("Could not read the selected file", SnackBarType.Fail);
        return;
      }

      log("Selected file: ${file.name} (${file.size} bytes)");

      final fileSizeInMB = file.size / (1024 * 1024);

      // Show loading dialog
      _readProgress = 0.0;
      _readStatus = "Reading file...";
      notifyListeners();

      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopScope(
            canPop: false,
            child: ListenableBuilder(
              listenable: this,
              builder: (_, __) => _buildReadProgressDialog(),
            ),
          ),
        );
      }

      final fileBytes = await File(file.path!).readAsBytes();

      _readProgress = 0.4;
      _readStatus = "Scanning data...";
      notifyListeners();

      // Always use fast ZIP-based scan first (~1-2 sec vs 10-30+ sec for Excel.decodeBytes)
      final scanResult = await compute(_quickScanExcel, fileBytes);

      _readProgress = 0.8;
      _readStatus = "Preparing preview...";
      notifyListeners();

      List<String> headers = [];
      int totalRows = 0;
      List<List<String>> previewRows = const [];

      if (!scanResult.containsKey('error')) {
        headers = (scanResult['headers'] as List).cast<String>();
        totalRows = scanResult['totalRows'] as int;
        log("Fast scan: $totalRows rows, ${headers.length} columns: $headers");
      }

      // If fast scan failed or returned empty headers, fall back to full parse in isolate
      if (headers.isEmpty) {
        log("Fast scan returned empty headers. Falling back to full parse in isolate...");
        _readProgress = 0.5;
        _readStatus = "Parsing data...";
        notifyListeners();

        final parseResult = await compute(_parseExcelInIsolate, fileBytes);

        if (parseResult.containsKey('error')) {
          _readProgress = 1.0;
          _readStatus = "Done!";
          notifyListeners();
          if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
          NotifySnackBar.show("Could not read the Excel file. Please check the format.", SnackBarType.Fail);
          return;
        }

        headers = (parseResult['headers'] as List).cast<String>();
        previewRows = (parseResult['previewRows'] as List)
            .map((r) => (r as List).cast<String>())
            .toList();
        totalRows = parseResult['totalRows'] as int;
        log("Full parse fallback: $totalRows rows, ${headers.length} columns: $headers");
      }

      _readProgress = 1.0;
      _readStatus = "Done!";
      notifyListeners();

      // Close loading dialog
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

      if (headers.isEmpty) {
        NotifySnackBar.show("Could not read the Excel file. Please check the format.", SnackBarType.Fail);
        return;
      }

      if (totalRows == 0) {
        NotifySnackBar.show("No data rows found after the header row", SnackBarType.Fail);
        return;
      }

      // Navigate to preview screen
      if (context.mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ImportPreviewScreen(
              fileName: file.name,
              headers: headers,
              rows: previewRows,
              totalRowCount: totalRows,
              filePath: file.path!,
              branchIds: branchIds,
              fileSizeMB: fileSizeInMB,
            ),
          ),
        );
      }
    } catch (e, stacktrace) {
      log("Preview parse error: $e");
      log("Stacktrace: $stacktrace");
      NotifySnackBar.show("Could not read the Excel file. Please check the format.", SnackBarType.Fail);
    }
  }

  /// Reset import state helper
  void _resetImportState() {
    _isImporting = false;
    _uploadProgress = 0.0;
    _uploadStatus = "";
    _uploadFileName = "";
    notifyListeners();
  }

  /// Safely dismiss the progress dialog using the global navigator key.
  /// This works even if the widget context is no longer mounted (e.g. after long timeouts).
  void _dismissProgressDialog() {
    try {
      final navState = ApiProvider.navigatorKey.currentState;
      if (navState != null && navState.canPop()) {
        navState.pop();
        log("Progress dialog dismissed via navigatorKey");
      }
    } catch (e) {
      log("Failed to dismiss progress dialog: $e");
    }
  }

  /// Upload items to bulk-import API (called from preview screen after confirmation).
  /// Sends the original file directly — server handles all processing.
  Future<void> uploadItems({
    required BuildContext context,
    required String filePath,
    required String fileName,
    required List<int> branchIds,
  }) async {
    if (OfflineManager.isOffline) {
      await _importItemsOffline(
        context: context,
        branchIds: branchIds,
        filePath: filePath,
        fileName: fileName,
      );
      return;
    }
    bool dialogShown = false;

    try {
      // 1. Set progress state & show dialog
      _isImporting = true;
      _uploadFileName = fileName;
      _uploadStatus = "Uploading file...";
      _uploadProgress = 0.0;
      notifyListeners();

      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopScope(
            canPop: false,
            child: ListenableBuilder(
              listenable: this,
              builder: (_, __) => _buildProgressDialog(),
            ),
          ),
        );
        dialogShown = true;
      }

      // 2. Build FormData
      final branchIdsString = branchIds.join(",");
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        ),
        'branchIds': branchIdsString,
      });

      log("Uploading to bulk-import with branchIds: $branchIdsString");

      // 3. Upload with progress tracking
      final response = await _apiProvider.postFormData(
        ApiEndpoint.bulkImportItems,
        formData: formData,
        requiresAuth: true,
        onSendProgress: (sent, total) {
          if (total > 0) {
            final progress = sent / total;
            _uploadProgress = progress * 0.5; // Upload = 0-50%
            _uploadStatus = "Uploading file...";
            notifyListeners();
            log("Upload progress: ${(progress * 100).toStringAsFixed(0)}%");
          }
        },
        onReceiveProgress: (received, total) {
          _uploadStatus = "Processing items...";
          if (total > 0) {
            final progress = received / total;
            _uploadProgress = 0.5 + (progress * 0.5); // Processing = 50-100%
          } else {
            _uploadProgress = -1; // -1 = indeterminate
          }
          notifyListeners();
        },
        sendTimeout: const Duration(minutes: 10),
        receiveTimeout: const Duration(minutes: 30),
      );

      // 4. Dismiss dialog (success path)
      if (dialogShown) {
        _dismissProgressDialog();
        dialogShown = false;
      }
      _resetImportState();

      if (response != null && response is Map<String, dynamic>) {
        _lastImportResult = response;
        notifyListeners();

        final imported = int.tryParse(response['imported']?.toString() ?? '') ?? 0;
        final skipped = int.tryParse(response['skipped']?.toString() ?? '') ?? 0;
        final errors = int.tryParse(response['errors']?.toString() ?? '') ?? 0;
        final totalRows = int.tryParse(response['totalRows']?.toString() ?? '') ?? 0;

        log("Import result: total=$totalRows, imported=$imported, skipped=$skipped, errors=$errors");

        // Show result dialog
        if (context.mounted) {
          _showImportResultDialog(
            context: context,
            totalRows: totalRows,
            imported: imported,
            skipped: skipped,
            errors: errors,
            details: response['details'] is List ? response['details'] as List<dynamic> : [],
          );
        }
      } else {
        NotifySnackBar.show("Import failed. No response from server.", SnackBarType.Fail);
      }
    } on DioException catch (e) {
      // Dismiss dialog on error
      if (dialogShown) {
        _dismissProgressDialog();
        dialogShown = false;
      }
      _resetImportState();

      final statusCode = e.response?.statusCode;
      final responseData = e.response?.data;
      log("Import DioException: status=$statusCode, data=$responseData");

      String errorMsg = "Import failed";
      if (responseData is Map) {
        if (responseData['message'] != null) {
          errorMsg = responseData['message'].toString();
        } else if (responseData['error'] != null) {
          errorMsg = responseData['error'].toString();
          if (responseData['details'] != null) {
            errorMsg += ": ${responseData['details']}";
          }
        }
      } else if (statusCode == 400) {
        errorMsg = "Invalid file format. Please use the correct Excel template.";
      } else if (statusCode == 413) {
        errorMsg = "File too large. Please reduce the number of rows.";
      } else if (statusCode == 500) {
        errorMsg = "Server error while processing the file. Please try again.";
      } else if (statusCode == 502) {
        errorMsg = "Server timed out processing the file. Try uploading fewer rows.";
      } else if (e.type == DioExceptionType.receiveTimeout || e.type == DioExceptionType.sendTimeout) {
        errorMsg = "Server is taking too long. Please try with fewer rows.";
      } else if (e.type == DioExceptionType.connectionTimeout) {
        errorMsg = "Connection timed out. Please check your internet and try again.";
      }

      NotifySnackBar.show(errorMsg, SnackBarType.Fail);
    } catch (e, stacktrace) {
      log("Import error: $e");
      log("Stacktrace: $stacktrace");
      NotifySnackBar.show("Something went wrong. Please try again.", SnackBarType.Fail);
    } finally {
      // GUARANTEED cleanup — always dismiss dialog and reset state
      if (dialogShown) {
        _dismissProgressDialog();
      }
      if (_isImporting) {
        _resetImportState();
      }
    }
  }

  /// Upload mapped items as JSON in batches (called from preview screen after user maps columns).
  /// Splits items into chunks of 500 for reliable upload with progress tracking.
  /// For large files: re-parses Excel in isolate using column mapping first.
  static const int _batchSize = 500;

  Future<void> uploadMappedItems({
    required BuildContext context,
    required String fileName,
    required List<int> branchIds,
    required List<Map<String, dynamic>> mappedItems,
    // For large files — re-parse from file using mapping
    String? filePath,
    Map<String, int?>? columnMapping,
    List<String>? headers,
  }) async {
    if (OfflineManager.isOffline) {
      // Resolve full items list before saving offline
      List<Map<String, dynamic>> itemsToSave = mappedItems;
      if (itemsToSave.isEmpty && filePath != null && columnMapping != null) {
        _uploadStatus = "Reading & mapping data...";
        notifyListeners();
        final fileBytes = await File(filePath).readAsBytes();
        itemsToSave = await compute(_parseExcelWithMapping, {
          'fileBytes': fileBytes,
          'columnMapping': columnMapping,
          'headers': headers ?? [],
        });
      }
      await _saveItemsToLocalDb(
        context: context,
        branchIds: branchIds,
        mappedItems: itemsToSave,
        fileName: fileName,
      );
      return;
    }
    bool dialogShown = false;

    try {
      _isImporting = true;
      _uploadFileName = fileName;
      _uploadProgress = 0.0;
      notifyListeners();

      List<Map<String, dynamic>> itemsToSend = mappedItems;

      if (itemsToSend.isEmpty && filePath != null && columnMapping != null) {
        _uploadStatus = "Reading & mapping data...";
        notifyListeners();

        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => PopScope(
              canPop: false,
              child: ListenableBuilder(
                listenable: this,
                builder: (_, __) => _buildProgressDialog(),
              ),
            ),
          );
          dialogShown = true;
        }

        log("Reading file bytes from: $filePath");
        final stopwatch = Stopwatch()..start();
        final fileBytes = await File(filePath).readAsBytes();
        log("File read complete: ${fileBytes.length} bytes in ${stopwatch.elapsedMilliseconds}ms");

        _uploadProgress = 0.05;
        _uploadStatus = "Parsing file with mapping...";
        notifyListeners();

        // Yield so UI shows 5% before starting isolate
        await Future.delayed(const Duration(milliseconds: 50));

        log("Starting fast ZIP+XML parse in isolate (mapping ${columnMapping.entries.where((e) => e.value != null).length} columns)...");
        stopwatch.reset();

        itemsToSend = await compute(_parseExcelWithMapping, {
          'fileBytes': fileBytes,
          'columnMapping': columnMapping,
          'headers': headers ?? [],
        });

        log("Isolate parse complete: ${itemsToSend.length} items in ${stopwatch.elapsedMilliseconds}ms");

        _uploadProgress = 0.1;
        _uploadStatus = "Parsed ${itemsToSend.length} items, preparing upload...";
        notifyListeners();

        if (itemsToSend.isEmpty) {
          if (dialogShown) {
            _dismissProgressDialog();
            dialogShown = false;
          }
          _resetImportState();
          NotifySnackBar.show("No valid items found after mapping. Please check your column mapping.", SnackBarType.Fail);
          return;
        }

        log("Ready to upload ${itemsToSend.length} mapped items from large file");
      } else {
        // Small file — show dialog now
        _uploadStatus = "Preparing upload...";
        notifyListeners();

        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => PopScope(
              canPop: false,
              child: ListenableBuilder(
                listenable: this,
                builder: (_, __) => _buildProgressDialog(),
              ),
            ),
          );
          dialogShown = true;
        }
      }

      // ── Split into batches of _batchSize ──
      final totalItems = itemsToSend.length;
      final batches = <List<Map<String, dynamic>>>[];
      for (int i = 0; i < totalItems; i += _batchSize) {
        final end = (i + _batchSize > totalItems) ? totalItems : i + _batchSize;
        batches.add(itemsToSend.sublist(i, end));
      }

      log("Uploading $totalItems items in ${batches.length} batches of $_batchSize");

      // ── Aggregate results across batches ──
      int totalImported = 0;
      int totalSkipped = 0;
      int totalErrors = 0;
      final allDetails = <dynamic>[];

      for (int batchIndex = 0; batchIndex < batches.length; batchIndex++) {
        final batch = batches[batchIndex];
        final batchNum = batchIndex + 1;
        final itemsProcessedSoFar = batchIndex * _batchSize;

        // Update progress: 10% for parsing, 90% for uploading
        final batchProgress = 0.1 + (0.9 * itemsProcessedSoFar / totalItems);
        _uploadProgress = batchProgress;
        _uploadStatus = "Uploading batch $batchNum/${batches.length} (${batch.length} items)...";
        notifyListeners();

        // Yield to let the UI repaint before starting the network call
        await Future.delayed(const Duration(milliseconds: 50));

        log("Batch $batchNum/${batches.length}: ${batch.length} items, branchIds: $branchIds");

        final body = {
          'branchIds': branchIds,
          'items': batch,
        };

        try {
          final response = await _apiProvider.post(
            ApiEndpoint.bulkImportMappedItems,
            body: body,
            requiresAuth: true,
            sendTimeout: const Duration(minutes: 5),
            receiveTimeout: const Duration(minutes: 10),
          );

          if (response != null && response is Map<String, dynamic>) {
            final batchImported = int.tryParse(response['imported']?.toString() ?? '') ?? 0;
            final batchSkipped = int.tryParse(response['skipped']?.toString() ?? '') ?? 0;
            final batchErrors = int.tryParse(response['errors']?.toString() ?? '') ?? 0;
            totalImported += batchImported;
            totalSkipped += batchSkipped;
            totalErrors += batchErrors;
            if (response['details'] is List) {
              allDetails.addAll(response['details'] as List);
            }
            log("Batch $batchNum result: imported=$batchImported, skipped=$batchSkipped, errors=$batchErrors");
          } else {
            // Treat null/unexpected response as all errors for this batch
            totalErrors += batch.length;
            log("Batch $batchNum: unexpected response type=${response?.runtimeType}, treating as error");
          }
        } on DioException catch (e) {
          final statusCode = e.response?.statusCode;
          log("Batch $batchNum failed: status=$statusCode");
          totalErrors += batch.length;
          // Continue with next batch instead of aborting
        }
      }

      // ── Final progress ──
      _uploadProgress = 1.0;
      _uploadStatus = "Done!";
      notifyListeners();

      // Small delay so user sees 100%
      await Future.delayed(const Duration(milliseconds: 300));

      // Dismiss dialog
      if (dialogShown) {
        _dismissProgressDialog();
        dialogShown = false;
      }
      _resetImportState();

      // Store aggregate result
      _lastImportResult = {
        'totalRows': totalItems,
        'imported': totalImported,
        'skipped': totalSkipped,
        'errors': totalErrors,
        'details': allDetails,
      };
      notifyListeners();

      log("Import complete: total=$totalItems, imported=$totalImported, skipped=$totalSkipped, errors=$totalErrors");

      // Show snackbar summary
      if (totalImported > 0) {
        NotifySnackBar.show(
          "$totalImported items imported successfully${totalSkipped > 0 ? ', $totalSkipped skipped' : ''}${totalErrors > 0 ? ', $totalErrors errors' : ''}",
          SnackBarType.Success,
        );
      } else {
        NotifySnackBar.show(
          "Import failed. $totalErrors errors, $totalSkipped skipped out of $totalItems items.",
          SnackBarType.Fail,
        );
      }

      if (context.mounted) {
        _showImportResultDialog(
          context: context,
          totalRows: totalItems,
          imported: totalImported,
          skipped: totalSkipped,
          errors: totalErrors,
          details: allDetails,
        );
      }
    } on DioException catch (e) {
      if (dialogShown) {
        _dismissProgressDialog();
        dialogShown = false;
      }
      _resetImportState();

      final statusCode = e.response?.statusCode;
      final responseData = e.response?.data;
      log("Mapped import DioException: status=$statusCode, data=$responseData");

      String errorMsg = "Import failed";
      if (responseData is Map) {
        if (responseData['message'] != null) {
          errorMsg = responseData['message'].toString();
        } else if (responseData['error'] != null) {
          errorMsg = responseData['error'].toString();
          if (responseData['details'] != null) {
            errorMsg += ": ${responseData['details']}";
          }
        }
      } else if (statusCode == 400) {
        errorMsg = "Invalid data format. Please check your column mapping.";
      } else if (statusCode == 413) {
        errorMsg = "Too many items. Try uploading in smaller batches.";
      } else if (statusCode == 500) {
        errorMsg = "Server error. Please try again.";
      } else if (statusCode == 502) {
        errorMsg = "Server timed out. Try uploading fewer items.";
      }

      NotifySnackBar.show(errorMsg, SnackBarType.Fail);
    } catch (e, stacktrace) {
      log("Mapped import error (${e.runtimeType}): $e");
      log("Stacktrace: $stacktrace");
      NotifySnackBar.show("Something went wrong: ${e.toString().length > 80 ? e.toString().substring(0, 80) : e}", SnackBarType.Fail);
    } finally {
      if (dialogShown) {
        _dismissProgressDialog();
      }
      if (_isImporting) {
        _resetImportState();
      }
    }
  }

  // ─── Offline helpers ───────────────────────────────────────────────────────

  /// Parse Excel file and save all items to local DB (offline uploadItems path).
  Future<void> _importItemsOffline({
    required BuildContext context,
    required List<int> branchIds,
    required String filePath,
    required String fileName,
  }) async {
    _readProgress = 0.0;
    _readStatus = "Reading file...";
    notifyListeners();

    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: ListenableBuilder(
            listenable: this,
            builder: (_, __) => _buildReadProgressDialog(),
          ),
        ),
      );
    }

    try {
      final fileBytes = await File(filePath).readAsBytes();
      _readProgress = 0.4;
      _readStatus = "Parsing data...";
      notifyListeners();

      final parseResult = await compute(_parseExcelInIsolate, fileBytes);

      _readProgress = 1.0;
      _readStatus = "Done!";
      notifyListeners();
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

      if (parseResult.containsKey('error')) {
        NotifySnackBar.show("Could not read Excel file: ${parseResult['error']}", SnackBarType.Fail);
        return;
      }

      final headers = (parseResult['headers'] as List).cast<String>();
      final previewRows = (parseResult['previewRows'] as List)
          .map((r) => (r as List).cast<String>())
          .toList();
      final totalRows = parseResult['totalRows'] as int;

      if (headers.isEmpty || totalRows == 0) {
        NotifySnackBar.show("No data rows found in Excel file", SnackBarType.Fail);
        return;
      }

      // Navigate to preview screen so user can map columns, then offline save
      if (context.mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ImportPreviewScreen(
              fileName: fileName,
              headers: headers,
              rows: previewRows,
              totalRowCount: totalRows,
              filePath: filePath,
              branchIds: branchIds,
            ),
          ),
        );
      }
    } catch (e) {
      log("_importItemsOffline error: $e");
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      NotifySnackBar.show("Failed to read file", SnackBarType.Fail);
    }
  }

  /// Save a list of mapped items directly to the local Drift DB (offline).
  Future<void> _saveItemsToLocalDb({
    required BuildContext context,
    required List<int> branchIds,
    required List<Map<String, dynamic>> mappedItems,
    required String fileName,
  }) async {
    if (mappedItems.isEmpty) {
      NotifySnackBar.show("No valid items to import", SnackBarType.Fail);
      return;
    }

    _isImporting = true;
    _uploadFileName = fileName;
    _uploadProgress = 0.0;
    _uploadStatus = "Saving to local database...";
    notifyListeners();

    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: ListenableBuilder(
            listenable: this,
            builder: (_, __) => _buildProgressDialog(),
          ),
        ),
      );
    }

    try {
      final storeIdStr = await SecureStorage.getStoreId();
      final storeId = int.tryParse(storeIdStr ?? '0') ?? 0;

      final itemDao = ItemDao(AppDatabase.instance);
      final storeDao = StoreDataDao(AppDatabase.instance);

      // Load existing categories to match by name
      // (Categories are keyed by name; create new ones if not found)
      final db = AppDatabase.instance;
      final existingCategories = await db.select(db.categories).get();
      final categoryMap = <String, int>{};
      for (final cat in existingCategories) {
        categoryMap[cat.categoryName.toLowerCase()] = cat.id;
      }

      int imported = 0;
      int skipped = 0;
      final total = mappedItems.length;

      for (int i = 0; i < mappedItems.length; i++) {
        final item = mappedItems[i];
        _uploadProgress = (i + 1) / total;
        _uploadStatus = "Saving item ${i + 1} of $total...";
        notifyListeners();

        try {
          final itemName = (item['itemName'] ?? '').toString().trim();
          if (itemName.isEmpty) { skipped++; continue; }

          // Resolve categoryId
          int categoryId = 1; // fallback
          final categoryName = (item['category'] ?? '').toString().trim().toLowerCase();
          if (categoryName.isNotEmpty) {
            if (categoryMap.containsKey(categoryName)) {
              categoryId = categoryMap[categoryName]!;
            } else {
              // Create category on the fly
              final newCatId = await db.into(db.categories).insert(
                CategoriesCompanion(
                  storeId: Value(storeId),
                  categoryCode: Value(categoryName.substring(0, categoryName.length > 10 ? 10 : categoryName.length).toUpperCase()),
                  categoryName: Value(item['category'].toString().trim()),
                ),
              );
              categoryMap[categoryName] = newCatId;
              categoryId = newCatId;
            }
          }

          final purchaseRate = _toDouble(item['purchaseRate']) ?? 0.0;
          final salesRate = _toDouble(item['salesRate']) ?? 0.0;
          final mrp = _toDouble(item['mrp']) ?? salesRate;
          final tax = _toDouble(item['gst']) ?? 0.0;
          final stock = _toDouble(item['quantity']) ?? 0.0;
          final purchaseInclusive = _toBool(item['purchaseInclusive']);
          final salesInclusive = _toBool(item['salesInclusive']);

          // Save for each branch
          for (final branchId in branchIds) {
            final companion = ItemsCompanion(
              itemCode: Value(itemName.substring(0, itemName.length > 20 ? 20 : itemName.length).toUpperCase().replaceAll(' ', '_')),
              itemName: Value(itemName),
              barcode: Value(item['barcode']?.toString()),
              hsnCode: Value(item['hsnCode']?.toString()),
              regionalName: Value(item['regionalName']?.toString()),
              unit: Value(item['unit']?.toString()),
              rack: Value(item['rack']?.toString()),
              categoryId: Value(categoryId),
              itemClass: const Value(ItemClass.general),
              variantType: const Value(VariantType.none),
              purchaseRate: Value(purchaseRate),
              salesRate: Value(salesRate),
              mrp: Value(mrp),
              tax: Value(tax),
              gstType: const Value('exclusive'),
              stock: Value(stock),
              purchaseInclusive: Value(purchaseInclusive),
              salesInclusive: Value(salesInclusive),
              isActive: const Value(true),
              storeId: Value(storeId),
              branchId: Value(branchId),
            );
            await itemDao.insertItem(companion);
          }
          imported++;
        } catch (e) {
          log("Offline import row error: $e");
          skipped++;
        }
      }

      _uploadProgress = 1.0;
      _uploadStatus = "Done!";
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 200));

      _dismissProgressDialog();
      _resetImportState();

      _lastImportResult = {
        'totalRows': total,
        'imported': imported,
        'skipped': skipped,
        'errors': 0,
        'details': <dynamic>[],
      };
      notifyListeners();

      log("Offline import complete: imported=$imported, skipped=$skipped of $total");

      if (context.mounted) {
        _showImportResultDialog(
          context: context,
          totalRows: total,
          imported: imported,
          skipped: skipped,
          errors: 0,
          details: [],
        );
      }
    } catch (e) {
      log("_saveItemsToLocalDb error: $e");
      _dismissProgressDialog();
      _resetImportState();
      NotifySnackBar.show("Failed to save items locally", SnackBarType.Fail);
    }
  }

  double? _toDouble(dynamic value) {
    if (value == null) return null;
    return double.tryParse(value.toString());
  }

  bool _toBool(dynamic value) {
    if (value == null) return false;
    final s = value.toString().trim().toLowerCase();
    return s == 'true' || s == 'yes' || s == '1';
  }

  /// Show import result dialog with summary and row details
  void _showImportResultDialog({
    required BuildContext context,
    required int totalRows,
    required int imported,
    required int skipped,
    required int errors,
    required List<dynamic> details,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header icon
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: errors > 0 && imported == 0
                          ? Colors.red.withOpacity(0.1)
                          : Colors.green.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      errors > 0 && imported == 0
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      color: errors > 0 && imported == 0
                          ? Colors.red
                          : Colors.green,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    imported > 0 ? "Import Complete!" : "Import Failed",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Summary cards
                  Row(
                    children: [
                      _summaryCard("Total", totalRows, Colors.blue),
                      const SizedBox(width: 8),
                      _summaryCard("Imported", imported, Colors.green),
                      const SizedBox(width: 8),
                      _summaryCard("Skipped", skipped, Colors.orange),
                      const SizedBox(width: 8),
                      _summaryCard("Errors", errors, Colors.red),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Details list (scrollable)
                  if (details.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Details",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(8),
                          itemCount: details.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: Colors.grey.shade200,
                          ),
                          itemBuilder: (_, index) {
                            final detail = details[index];
                            if (detail is! Map) return const SizedBox.shrink();

                            final row = detail['row'] ?? '';
                            final itemName = detail['itemName'] ?? '';
                            final status = (detail['status'] ?? '').toString().toLowerCase();
                            final reason = detail['reason'] ?? detail['message'] ?? '';

                            IconData icon;
                            Color iconColor;
                            if (status == 'imported' || status == 'created') {
                              icon = Icons.check_circle;
                              iconColor = Colors.green;
                            } else if (status == 'skipped') {
                              icon = Icons.skip_next_rounded;
                              iconColor = Colors.orange;
                            } else {
                              icon = Icons.cancel;
                              iconColor = Colors.red;
                            }

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(icon, size: 18, color: iconColor),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Row $row — ${itemName.isNotEmpty ? itemName : 'Unknown'}",
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (reason.toString().isNotEmpty)
                                          Text(
                                            reason.toString(),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: iconColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: iconColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Close button
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Done",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Summary stat card widget
  Widget _summaryCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: color.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build the read/parse progress dialog with percentage
  Widget _buildReadProgressDialog() {
    final progress = _readProgress;
    final status = _readStatus;
    final percent = (progress * 100).clamp(0, 100).toInt();

    return Center(
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: Color(0xFF2563EB),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                status,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress > 0.5 ? null : progress * 2, // indeterminate during parsing
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(height: 10),

              // Percentage text
              Text(
                progress <= 0.5 ? "$percent%" : "Processing...",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 6),

              Text(
                "Please wait",
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build progress dialog driven by controller state
  Widget _buildProgressDialog() {
    final progress = _uploadProgress;
    final status = _uploadStatus;
    final fileName = _uploadFileName;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_upload_outlined,
                color: Color(0xFF2563EB),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              "Importing Items",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),

            Text(
              fileName,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 20),

            // Progress bar
            if (progress < 0) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: const LinearProgressIndicator(
                  minHeight: 8,
                  backgroundColor: Color(0xFFE5E7EB),
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(height: 8),
            ] else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "${(progress * 100).clamp(0, 100).toInt()}%",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
            const SizedBox(height: 8),

            // Status text
            Text(
              status,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Please don't close the app",
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
