import 'dart:developer';
import 'package:accounting_flutter/model/receipt_template/printer_config_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/widgets/cart_items_widget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AddItemsToKotScreen extends StatefulWidget {
  const AddItemsToKotScreen({super.key});

  @override
  State<AddItemsToKotScreen> createState() => _AddItemsToKotScreenState();
}

class _AddItemsToKotScreenState extends State<AddItemsToKotScreen> {
  bool _isSubmitting = false;
  late ThermalPrintService _thermalPrintService;

  // KOT Printers support
  List<KotPrinterListResponseModel> _apiPrinters = [];
  bool _isLoadingPrinters = true;
  bool _kotBluetoothEnabled = false;
  bool _kotIs80mm = true;
  List<String> _printerErrors = [];
  List<String> _printerSuccesses = [];
  final List<KotPrinterListResponseModel> _failedApiPrinters = [];

  @override
  void initState() {
    super.initState();
    _thermalPrintService = ThermalPrintService();
    _loadKotPrinters();
  }

  Future<void> _loadKotPrinters() async {
    try {
      final btEnabled = await SecureStorage.getKotBluetoothEnabled();
      final paperSize = await SecureStorage.getKotPaperSize();

      if (!mounted) return;
      final kotController = context.read<KotController>();
      final branchId = kotController.selectedBranchId;

      if (branchId != null) {
        await kotController.fetchKotPrinters(
          context: context,
          branchId: branchId,
        );
      }

      if (mounted) {
        setState(() {
          _apiPrinters = kotController.kotPrinterList;
          _kotBluetoothEnabled = btEnabled;
          _kotIs80mm = paperSize == '80';
          _isLoadingPrinters = false;
        });
        log('Add Items KOT printers loaded: ${_apiPrinters.length}, BT: $btEnabled, paper: ${paperSize}mm');
      }
    } catch (e) {
      log('Error loading KOT printers: $e');
      if (mounted) {
        setState(() => _isLoadingPrinters = false);
      }
    }
  }

  Future<void> _submit(KotController controller) async {
    if (controller.selectedKotId == null) {
      return;
    }
    setState(() => _isSubmitting = true);

    // Capture KOT number before addItemsToKot clears it
    final kotNo = controller.selectedKotNo;

    // Capture identifying info of new cart items BEFORE addItemsToKot clears the cart
    // We'll use these to filter the API response to only the newly added items
    final newItemKeys = controller.cart.values.map((cartItem) {
      return {
        'itemName': cartItem.item.itemName ?? 'Unknown',
        'variantName': cartItem.variant?.name,
        'quantity': cartItem.quantity,
        'note': cartItem.note.isNotEmpty ? cartItem.note : null,
      };
    }).toList();

    final success = await controller.addItemsToKot(
      context: context,
      kotId: controller.selectedKotId!,
    );
    if (mounted && success) {
      // Fetch full KOT details for header info (kotNo, customer, table, etc.)
      Map<String, dynamic>? kotDetails;
      if (kotNo != null) {
        kotDetails = await controller.fetchKotByKotNo(
          context: context,
          kotNo: kotNo,
        );
        log('KOT Details for $kotNo: $kotDetails');
      }

      if (kotDetails != null && mounted) {
        // Filter API items to only the newly added ones (API items have correct categoryId)
        final printData = Map<String, dynamic>.from(kotDetails);
        final apiItems = (kotDetails['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        // Match new items against API response items by name/variant/quantity
        final matchedItems = <Map<String, dynamic>>[];
        final remainingKeys = List<Map<String, dynamic>>.from(newItemKeys);

        for (final apiItem in apiItems) {
          final apiName = apiItem['itemName'] as String? ?? '';
          final apiVariant = apiItem['variantName'] as String?;
          final apiQty = (apiItem['quantity'] as num?)?.toDouble() ?? 0;

          for (int i = 0; i < remainingKeys.length; i++) {
            final key = remainingKeys[i];
            if (key['itemName'] == apiName &&
                key['variantName'] == apiVariant &&
                (key['quantity'] as num).toDouble() == apiQty) {
              matchedItems.add(apiItem);
              remainingKeys.removeAt(i);
              break;
            }
          }
        }

        // If matching found items, use them; otherwise fall back to all API items
        printData['items'] = matchedItems.isNotEmpty ? matchedItems : apiItems;
        log('Add Items: Matched ${matchedItems.length}/${newItemKeys.length} new items from API response');
        await _printAddedItems(printData);
      }
      if (mounted) { 
        Navigator.pop(context, true);
      }
    }
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _printAddedItems(Map<String, dynamic> kotDetails) async {
    // If printers are still loading from initState, wait for them
    if (_isLoadingPrinters) {
      // Wait up to 5 seconds for printers to finish loading
      int waited = 0;
      while (_isLoadingPrinters && waited < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited++;
      }
    }

    // If printers are still empty after initState load, try fetching directly
    // without LoaderOverlay (to avoid conflicting with the print dialog)
    if (_apiPrinters.isEmpty && !_kotBluetoothEnabled) {
      try {
        final btEnabled = await SecureStorage.getKotBluetoothEnabled();
        final paperSize = await SecureStorage.getKotPaperSize();

        if (!mounted) return;
        final kotController = context.read<KotController>();
        final branchId = kotController.selectedBranchId;

        if (branchId != null) {
          // Call the API directly without LoaderOverlay
          final response = await ApiProvider().get(
            '${ApiEndpoint.listKotPrinters}?branchId=$branchId',
            requiresAuth: true,
          );

          if (response != null && response is List) {
            _apiPrinters = KotPrinterListResponseModel.fromJsonList(response);
          }
        }

        _kotBluetoothEnabled = btEnabled;
        _kotIs80mm = paperSize == '80';
        log('Add Items: Re-fetched printers silently: ${_apiPrinters.length}, BT: $btEnabled');
      } catch (e) {
        log('Error silently re-fetching KOT printers: $e');
      }
    }

    final hasIpPrinters = _apiPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    log('Add Items Print: hasIpPrinters=$hasIpPrinters (${_apiPrinters.length}), hasBluetooth=$hasBluetooth');
    for (final p in _apiPrinters) {
      log('  Printer: ${p.name}, isActive=${p.isActive}, isKot=${p.isKot}, isDefault=${p.isDefault}, isCash=${p.isCash}, isPrintAll=${p.isPrintAll}, categories=${p.assignedCategories?.map((c) => c.categoryId).toList()}');
    }

    // Nothing configured at all
    if (!hasIpPrinters && !hasBluetooth) {
      log('KOT Print: No KOT printers configured');
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.print_disabled, color: Colors.orange.shade700, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No KOT Printers Configured',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primaryTextColor),
                  ),
                ),
              ],
            ),
            content: Text(
              'Please configure KOT printers (IP or Bluetooth) in Printer Settings first.',
              style: TextStyle(fontSize: 14, color: AppColors.mediumGrey),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      }
      return;
    }

    _printerErrors.clear();
    _printerSuccesses.clear();
    _failedApiPrinters.clear();

    List<Map<String, dynamic>> allItems = [];
    if (kotDetails['items'] is List) {
      allItems = (kotDetails['items'] as List).cast<Map<String, dynamic>>();
    }

    log('KOT Print: ${_apiPrinters.length} API printers, ${allItems.length} items');

    bool isPrinting = true;
    bool printStarted = false;
    bool btFailed = false;
    int retryCount = 0;
    const int maxDialogRetries = 3;

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              // Fetch KOT print count from GeneralSettings
              int kotPrintCount = 1;
              try {
                final gsController = context.read<GeneralSettingsController>();
                await gsController.fetchGeneralSettings(context: context);
                final gsSettings = gsController.getGeneralSettings;
                final branchId = context.read<KotController>().selectedBranchId;
                if (gsSettings.isNotEmpty) {
                  final branchSettings = branchId != null
                      ? gsSettings.firstWhere((s) => s.branchId == branchId, orElse: () => gsSettings.first)
                      : gsSettings.first;
                  kotPrintCount = branchSettings.kotReceiptPrintCount ?? 1;
                }
              } catch (e) {
                log('Error fetching print counts: $e');
              }

              for (int copy = 0; copy < kotPrintCount; copy++) {
                if (hasIpPrinters) {
                  final activePrinters = _apiPrinters.where((p) => p.isActive == true).toList();
                  final kotPrinters = activePrinters.where((p) => p.isKot == true).toList();
                  final defaultPrinters = activePrinters.where((p) => p.isDefault == true).toList();
                  final printAllPrinters = activePrinters.where((p) => p.isPrintAll == true).toList();
                  final cashPrinters = activePrinters.where((p) => p.isCash == true).toList();

                  final allKotCategoryIds = <int>{};
                  for (final printer in kotPrinters) {
                    if (printer.assignedCategories != null) {
                      allKotCategoryIds.addAll(
                        printer.assignedCategories!.map((c) => c.categoryId).whereType<int>(),
                      );
                    }
                  }

                  for (final printer in kotPrinters) {
                    final assignedCategoryIds = printer.assignedCategories
                        ?.map((c) => c.categoryId)
                        .whereType<int>()
                        .toSet() ?? <int>{};

                    List<Map<String, dynamic>> itemsForPrinter;
                    if (assignedCategoryIds.isEmpty) {
                      itemsForPrinter = allItems;
                    } else {
                      itemsForPrinter = allItems.where((item) {
                        final itemCategoryId = item['categoryId'] as int?;
                        return itemCategoryId != null && assignedCategoryIds.contains(itemCategoryId);
                      }).toList();
                    }

                    log('KOT Print: KOT Printer "${printer.name}" categories=$assignedCategoryIds -> ${itemsForPrinter.length} items matched');
                    if (itemsForPrinter.isEmpty) continue;
                    final filtered = Map<String, dynamic>.from(kotDetails);
                    filtered['items'] = itemsForPrinter;
                    await _printToApiPrinter(printer: printer, kotDetails: filtered);
                  }

                  for (final printer in defaultPrinters) {
                    List<Map<String, dynamic>> unassignedItems;
                    if (allKotCategoryIds.isEmpty) {
                      unassignedItems = allItems;
                    } else {
                      unassignedItems = allItems.where((item) {
                        final itemCategoryId = item['categoryId'] as int?;
                        return itemCategoryId == null || !allKotCategoryIds.contains(itemCategoryId);
                      }).toList();
                    }

                    log('KOT Print: Default Printer "${printer.name}" -> ${unassignedItems.length} unassigned items');
                    if (unassignedItems.isEmpty) continue;
                    final filtered = Map<String, dynamic>.from(kotDetails);
                    filtered['items'] = unassignedItems;
                    await _printToApiPrinter(printer: printer, kotDetails: filtered);
                  }

                  for (final printer in printAllPrinters) {
                    log('KOT Print: Print All Printer "${printer.name}" -> ${allItems.length} items');
                    if (allItems.isEmpty) continue;
                    await _printToApiPrinter(printer: printer, kotDetails: kotDetails);
                  }

                  if (cashPrinters.isNotEmpty) {
                    log('KOT Print: ${cashPrinters.length} cash printer(s) skipped (not applicable for KOT)');
                  }
                }

                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    log('KOT printing to Bluetooth printer');
                    final result = await _thermalPrintService.printKotBluetooth(kotDetails, is80mm: _kotIs80mm);
                    if (result.success) {
                      _printerSuccesses.add('Bluetooth Printer: Print sent successfully${kotPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                    } else {
                      _printerErrors.add('Bluetooth Printer: ${result.message}');
                      btFailed = true;
                    }
                  } else {
                    _printerErrors.add('Bluetooth Printer: Not connected');
                    btFailed = true;
                  }
                }
              }

              if (dialogContext.mounted) {
                setDialogState(() {
                  isPrinting = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPrinting
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isPrinting
                        ? Icons.print_rounded
                        : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? Icons.check_circle : Icons.warning_rounded),
                    color: isPrinting
                        ? AppColors.primaryBlueColor
                        : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? Colors.green.shade700 : Colors.orange.shade700),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Checking Printers...'
                        : (_printerSuccesses.isNotEmpty && _printerErrors.isEmpty ? 'Print Sent Successfully' : 'Print Status'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connecting to assigned printers...',
                          style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Please wait',
                          style: TextStyle(fontSize: 11, color: AppColors.mediumGrey.withOpacity(0.7)),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_printerSuccesses.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text('Successful', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green.shade700)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ..._printerSuccesses.map((message) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check, color: Colors.green.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(message, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green.shade700))),
                                ],
                              ),
                            );
                          }),
                          if (_printerErrors.isNotEmpty) const SizedBox(height: 16),
                        ],
                        if (_printerErrors.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Text('Issues', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ..._printerErrors.map((error) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close, color: Colors.red.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(error, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.red.shade700))),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (_printerSuccesses.isEmpty && _printerErrors.isEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'No printers found. Please check printer settings.',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.red.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    if (_printerErrors.isNotEmpty && retryCount < maxDialogRetries)
                      TextButton(
                        onPressed: () async {
                          setDialogState(() => isPrinting = true);

                          _printerErrors.clear();
                          _printerSuccesses.clear();
                          final retryPrinters = List<KotPrinterListResponseModel>.from(_failedApiPrinters);
                          _failedApiPrinters.clear();

                          for (final printer in retryPrinters) {
                            if (!mounted) break;
                            await _printToApiPrinter(printer: printer, kotDetails: kotDetails);
                          }

                          bool newBtFailed = false;
                          if (btFailed) {
                            if (_thermalPrintService.isConnected) {
                              final result = await _thermalPrintService.printKotBluetooth(kotDetails, is80mm: _kotIs80mm);
                              if (result.success) {
                                _printerSuccesses.add('Bluetooth Printer: Print sent successfully');
                              } else {
                                _printerErrors.add('Bluetooth Printer: ${result.message}');
                                newBtFailed = true;
                              }
                            } else {
                              _printerErrors.add('Bluetooth Printer: Not connected');
                              newBtFailed = true;
                            }
                          }

                          btFailed = newBtFailed;
                          retryCount++;
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                            });
                          }
                        },
                        child: Text('Retry', style: TextStyle(color: AppColors.primaryBlueColor, fontWeight: FontWeight.w600)),
                      ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ],
          );
        },
      ),
    );
  }

  Future<void> _printToApiPrinter({
    required KotPrinterListResponseModel printer,
    required Map<String, dynamic> kotDetails,
  }) async {
    final addressParts = (printer.address ?? '').split(':');
    final ip = addressParts.isNotEmpty ? addressParts[0] : '';
    final port = addressParts.length > 1 ? (int.tryParse(addressParts[1]) ?? 9100) : 9100;
    final name = printer.name ?? 'Unknown Printer';

    if (ip.isEmpty) {
      log('KOT Print: Invalid printer IP for $name');
      _printerErrors.add('$name: Invalid IP address');
      _failedApiPrinters.add(printer);
      return;
    }

    // Retry up to 3 times with a short delay between attempts
    const maxRetries = 3;
    PrintResult? lastResult;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        log('KOT Print: Attempt $attempt/$maxRetries → $name at $ip:$port');

        lastResult = await _thermalPrintService.printKotToIP(
          ip: ip,
          port: port,
          kotData: kotDetails,
          is80mm: _kotIs80mm,
        );

        if (lastResult.success) {
          log('KOT Print sent to $name (attempt $attempt)');
          _printerSuccesses.add('$name: Print sent successfully');
          return;
        }

        log('KOT Print: Attempt $attempt failed for $name: ${lastResult.message}');
      } catch (e) {
        log('KOT Print error on $name (attempt $attempt): $e');
        lastResult = PrintResult.error('$e');
      }

      if (attempt < maxRetries) {
        await Future.delayed(const Duration(milliseconds: 800));
      }
    }

    final errorMsg = lastResult?.message ?? 'Unknown error';
    log('KOT Print: All $maxRetries attempts failed for $name: $errorMsg');
    _printerErrors.add('$name: $errorMsg');
    _failedApiPrinters.add(printer);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;

    return Consumer<KotController>(
      builder: (context, controller, child) {
        return Scaffold(
          appBar: CustomAppBar(
            title: "Add Items",
            centerTitle: true,
          ),
          body: controller.cart.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 16),
                      AppText(
                        text: "No items in cart",
                        style: appTextStyle(
                          16,
                          FontWeight.w500,
                          AppColors.hintTextColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon:
                            Icon(Icons.add, color: AppColors.primaryBlueColor),
                        label: Text(
                          "Add Items", 
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: AppColors.primaryBlueColor, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    vertical: height * 0.02,
                    horizontal: isTablet ? width * 0.08 : width * 0.03,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Order Type + Table display (same style as Generate KOT)
                      _buildOrderAndTableCard(controller, width, height),
                      SizedBox(height: height * 0.02),

                      // Optional header: show selected KOT number if present
                      if (controller.selectedKotNo != null) ...[
                        AppText(
                          text: "Order : ${controller.selectedKotNo}",
                          style: appTextStyle(
                            16,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        SizedBox(height: height * 0.01),
                      ],

                      CartItemsWidget(
                        onAddMoreItems: () => Navigator.pop(context),
                        canManageDiscount: controller.canManageDiscount(),
                      ),
                    ],
                  ),
                ),
          bottomNavigationBar: controller.cart.isEmpty
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 16,
                          offset: const Offset(0, -6),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.fromLTRB(
                      width * 0.05,
                      height * 0.015,
                      width * 0.05,
                      height * 0.015,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: "Sub",
                                    style: appTextStyle(12, FontWeight.w600,
                                        AppColors.mediumGrey),
                                  ),
                                  AppText(
                                    text:
                                        "₹ ${controller.subtotalAmount.toStringAsFixed(2)}",
                                    style: appTextStyle(14, FontWeight.w700,
                                        AppColors.primaryTextColor),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: "Tax",
                                    style: appTextStyle(12, FontWeight.w600,
                                        AppColors.mediumGrey),
                                  ),
                                  AppText(
                                    text:
                                        "₹ ${controller.totalTax.toStringAsFixed(2)}",
                                    style: appTextStyle(14, FontWeight.w700,
                                        AppColors.primaryTextColor),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AppText(
                                    text: "Total",
                                    style: appTextStyle(12, FontWeight.w600,
                                        AppColors.mediumGrey),
                                  ),
                                  AppText(
                                    text:
                                        "₹ ${controller.totalAmount.toStringAsFixed(2)}",
                                    style: appTextStyle(14, FontWeight.w700,
                                        AppColors.primaryTextColor),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: height * 0.01),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.hintTextColor.withOpacity(0.4),
                        ),
                        SizedBox(height: height * 0.01),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed:
                                _isSubmitting ? null : () => _submit(controller),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                          Colors.white),
                                    ),
                                  )
                                : AppText(
                                    text: "Generate KOT",
                                    style: appTextStyle(
                                      15,
                                      FontWeight.w700,
                                      AppColors.whiteColor,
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

  Widget _buildOrderAndTableCard(
    KotController controller,
    double width,
    double height,
  ) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.mediumGrey.withAlpha(30),
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: height * 0.012,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 18,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Order Type",
                      style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                    ),
                    SizedBox(height: 2),
                    AppText(
                      text: controller.selectedOrderType?.name ?? '-',
                      style: appTextStyle(
                        12,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.mediumGrey.withAlpha(30),
            ),
          ),
          Row(
            children: [
              Icon(
                Icons.grid_view_rounded,
                size: 18,
                color: AppColors.primaryBlueColor,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: "Table",
                      style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                    ),
                    SizedBox(height: 2),
                    AppText(
                      text: controller.selectedTableName ?? controller.selectedTable ?? '-',
                      style: appTextStyle(
                        12,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
