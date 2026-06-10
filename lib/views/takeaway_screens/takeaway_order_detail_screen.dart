import 'dart:developer';

import 'package:accounting_flutter/model/receipt_template/printer_config_model.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/takeaway_order_response_model.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class TakeawayOrderDetailScreen extends StatefulWidget {
  final int id;

  const TakeawayOrderDetailScreen({super.key, required this.id});

  @override
  State<TakeawayOrderDetailScreen> createState() => _TakeawayOrderDetailScreenState();
}

class _TakeawayOrderDetailScreenState extends State<TakeawayOrderDetailScreen> {
  double _dragPosition = 0.0;
  bool _isCompleted = false;
  static const double _sliderHeight = 60.0;
  static const double _thumbSize = 52.0;
  static const double _horizontalPadding = 4.0;

  String _currentStatus = 'Pending';
  TakeawayOrderResponseModel? _order;
  bool _isLoading = true;

  // Printer support
  late ThermalPrintService _thermalPrintService;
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
    _fetchOrderDetail();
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
        log('KOT printers loaded: ${_apiPrinters.length}, BT: $btEnabled, paper: ${paperSize}mm');
      }
    } catch (e) {
      log('Error loading KOT printers: $e');
      if (mounted) {
        setState(() => _isLoadingPrinters = false);
      }
    }
  }

  Future<void> _fetchOrderDetail() async {
    final kotController = context.read<KotController>();
    final freshOrder = await kotController.fetchTakeawayOrderById(id: widget.id);
    if (mounted) {
      setState(() {
        _order = freshOrder;
        if (freshOrder != null) {
          _currentStatus = freshOrder.takeawayStatus ?? 'Pending';
          _isCompleted = _currentStatus.toLowerCase() == 'completed';
        }
        _isLoading = false;
      });
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'completed':
      case 'delivered':
        return AppColors.green;
      case 'cancelled':
        return AppColors.redColor;
      case 'preparing':
        return AppColors.primaryBlueColor;
      default:
        return AppColors.mediumGrey;
    }
  }

  Color _getPaymentStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return AppColors.green;
      case 'unpaid':
        return Colors.orange;
      case 'partial':
        return Colors.orange;
      default:
        return AppColors.primaryTextColor;
    }
  }

  Future<void> _completeOrder() async {
    if (_order?.id == null) return;

    final kotController = context.read<KotController>();
    final success = await kotController.updateTakeawayStatus(
      context: context,
      kotId: _order!.id!,
      takeawayStatus: 'Completed',
    );

    if (success && mounted) {
      setState(() {
        _isCompleted = true;
        _currentStatus = 'Completed';
      });
      NotifySnackBar.show('Order marked as completed', SnackBarType.Success);
      _fetchOrderDetail();
    } else if (mounted) {
      setState(() {
        _dragPosition = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final order = _order;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.whiteColor,
        appBar: CustomAppBar(
          title: 'Takeaway Order',
          showBackButton: true,
          centerTitle: false,
        ),
        body: const Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryBlueColor,
          ),
        ),
      );
    }

    if (order == null) {
      return Scaffold(
        backgroundColor: AppColors.whiteColor,
        appBar: CustomAppBar(
          title: 'Takeaway Order',
          showBackButton: true,
          centerTitle: false,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 56, color: AppColors.mediumGrey.withOpacity(0.5)),
              const SizedBox(height: 12),
              AppText(
                text: 'Failed to load order',
                style: appTextStyle(15, FontWeight.w600, AppColors.mediumGrey),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() => _isLoading = true);
                  _fetchOrderDetail();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: order.kotNo ?? 'Takeaway Order',
        showBackButton: true,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _isLoadingPrinters ? null : _onQuickBillPrint,
            icon: Icon(
              Icons.print_rounded,
              color: _isLoadingPrinters
                  ? AppColors.mediumGrey
                  : AppColors.primaryBlueColor,
              size: 22,
            ),
            tooltip: 'Quick Bill Print',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(_currentStatus).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: AppText(
                text: _currentStatus,
                style: appTextStyle(
                  11,
                  FontWeight.w600,
                  _getStatusColor(_currentStatus),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _currentStatus.toLowerCase() != 'completed'
          ? _buildSwipeToComplete(width)
          : _buildCompletedBar(width),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Info Card
            Container(
              margin: EdgeInsets.all(width * 0.04),
              padding: EdgeInsets.all(width * 0.04),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    spreadRadius: 0,
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.takeout_dining,
                          color: Colors.green,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: order.kotNo ?? 'Order',
                              style: appTextStyle(
                                16,
                                FontWeight.w700,
                                AppColors.primaryTextColor,
                              ),
                            ),
                            if (order.invoiceNumber != null)
                              AppText(
                                text: order.invoiceNumber!,
                                style: appTextStyle(
                                  12,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.02),
                  Divider(height: 1, color: Colors.grey.shade200),
                  SizedBox(height: height * 0.015),
                  // Order Details
                  _buildInfoRow("Customer", order.customerName ?? 'Walk-in'),
                  SizedBox(height: height * 0.006),
                  _buildInfoRow("Order Type", order.orderTypeName ?? '-'),
                  SizedBox(height: height * 0.006),
                  _buildInfoRow("Payment Method", order.paymentMethod ?? '-'),
                  SizedBox(height: height * 0.006),
                  _buildInfoRow("Payment Status", order.paymentStatus ?? '-',
                      valueColor: _getPaymentStatusColor(order.paymentStatus)),
                  SizedBox(height: height * 0.006),
                  _buildInfoRow("Tax Type", order.taxType ?? '-'),
                  SizedBox(height: height * 0.006),
                  _buildInfoRow("Date", _formatDate(order.createdAt)),
                  SizedBox(height: height * 0.015),
                  Divider(height: 1, color: Colors.grey.shade200),
                  SizedBox(height: height * 0.015),
                  // Pricing
                  if (order.subtotal != null)
                    _buildInfoRow("Subtotal", "₹${order.subtotal!.toStringAsFixed(2)}"),
                  if (order.subtotal != null)
                    SizedBox(height: height * 0.006),
                  if (order.tax != null && order.tax! > 0) ...[
                    _buildInfoRow("Tax", "₹${order.tax!.toStringAsFixed(2)}"),
                    SizedBox(height: height * 0.006),
                  ],
                  if (order.discount != null && order.discount! > 0) ...[
                    _buildInfoRow("Discount", "₹${order.discount!.toStringAsFixed(2)}"),
                    SizedBox(height: height * 0.006),
                  ],
                  if (order.total != null)
                    _buildInfoRow(
                      "Total",
                      "₹${order.total!.toStringAsFixed(2)}",
                      isBold: true,
                    ),
                ],
              ),
            ),

            // Items Section
            if (order.items != null && order.items!.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                child: Row(
                  children: [
                    Icon(
                      Icons.list_alt,
                      size: 18,
                      color: AppColors.primaryBlueColor,
                    ),
                    const SizedBox(width: 8),
                    AppText(
                      text: "Items (${order.items!.length})",
                      style: appTextStyle(
                        14,
                        FontWeight.w700,
                        AppColors.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: height * 0.01),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                itemCount: order.items!.length,
                itemBuilder: (context, index) {
                  return _buildItemCard(order.items![index]);
                },
              ),
              SizedBox(height: height * 0.02),
            ],
          ],
        ),
      ),
    );
  }

  // --- Quick Bill Print Flow ---

  Future<void> _onQuickBillPrint() async {
    if (_order == null) return;

    final kotDetails = _order!.toJson();
    final hasIpPrinters = _apiPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    // No printers configured
    if (!hasIpPrinters && !hasBluetooth) {
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.print_disabled,
                    color: Colors.orange.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No KOT Printers Configured',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Please configure KOT printers (IP or Bluetooth) in Printer Settings first.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.mediumGrey,
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'OK',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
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

    // Get all items from the order
    List<Map<String, dynamic>> allItems = [];
    if (kotDetails['items'] is List) {
      allItems = (kotDetails['items'] as List).cast<Map<String, dynamic>>();
    }

    log('Quick Bill Print: ${_apiPrinters.length} API printers, ${allItems.length} items');

    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;
    int retryCount = 0;
    const int maxDialogRetries = 1;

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

                    if (itemsForPrinter.isEmpty) continue;

                    final filteredKotDetails = Map<String, dynamic>.from(kotDetails);
                    filteredKotDetails['items'] = itemsForPrinter;
                    await _printToApiPrinter(printer: printer, kotDetails: filteredKotDetails);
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

                    if (unassignedItems.isEmpty) continue;

                    final filteredKotDetails = Map<String, dynamic>.from(kotDetails);
                    filteredKotDetails['items'] = unassignedItems;
                    await _printToApiPrinter(printer: printer, kotDetails: filteredKotDetails);
                  }

                  for (final printer in printAllPrinters) {
                    if (allItems.isEmpty) continue;
                    await _printToApiPrinter(printer: printer, kotDetails: kotDetails);
                  }
                }

                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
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
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.orange.withValues(alpha: 0.1)),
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
                          Center(
                            child: Text(
                              'No printers processed',
                              style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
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
                          setDialogState(() {
                            isPrinting = false;
                          });
                        },
                        child: Text('Retry', style: TextStyle(color: AppColors.primaryBlueColor, fontWeight: FontWeight.w600)),
                      ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'OK',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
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
    final ip = addressParts[0];
    final port = addressParts.length > 1 ? (int.tryParse(addressParts[1]) ?? 9100) : 9100;
    final name = printer.name ?? 'Unknown Printer';

    if (ip.isEmpty) {
      _printerErrors.add('$name: Invalid IP address');
      _failedApiPrinters.add(printer);
      return;
    }

    const maxRetries = 3;
    PrintResult? lastResult;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      lastResult = await _thermalPrintService.printKotToIP(
        ip: ip,
        port: port,
        kotData: kotDetails,
        is80mm: _kotIs80mm,
      );

      if (lastResult.success) {
        _printerSuccesses.add('$name: Print sent successfully');
        return;
      }

      if (attempt < maxRetries) {
        await Future.delayed(const Duration(milliseconds: 800));
      }
    }

    _printerErrors.add('$name: ${lastResult?.message ?? "Unknown error"}');
    _failedApiPrinters.add(printer);
  }

  Widget _buildSwipeToComplete(double screenWidth) {
    final totalAmount = _order?.total?.toStringAsFixed(0) ?? '0';
    final maxDrag = screenWidth - (2 * 20) - _thumbSize - (2 * _horizontalPadding);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
           
            // Slide to Complete
            Container(
          height: _sliderHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_sliderHeight / 2),
            color: AppColors.primaryBlueColor,
          ),
          child: Stack(
            children: [
              // Center text
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppText(
                      text: 'Slide to Complete Order',
                      style: appTextStyle(
                        15,
                        FontWeight.w700,
                        Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              // Draggable thumb
              Positioned(
                left: _horizontalPadding + _dragPosition,
                top: (_sliderHeight - _thumbSize) / 2,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragPosition = (_dragPosition + details.delta.dx)
                          .clamp(0.0, maxDrag);
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragPosition >= maxDrag * 0.85) {
                      setState(() {
                        _dragPosition = maxDrag;
                      });
                      _completeOrder();
                    } else {
                      setState(() {
                        _dragPosition = 0.0;
                      });
                    }
                  },
                  child: Container(
                    width: _thumbSize,
                    height: _thumbSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.double_arrow_rounded,
                      color: AppColors.primaryBlueColor,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedBar(double screenWidth) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Container(
          height: _sliderHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_sliderHeight / 2),
            color: AppColors.primaryBlueColor.withOpacity(0.12),
            border: Border.all(
              color: AppColors.primaryBlueColor.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryBlueColor,
                  size: 22,
                ),
                const SizedBox(width: 8),
                AppText(
                  text: 'Order Completed',
                  style: appTextStyle(
                    15,
                    FontWeight.w700,
                    AppColors.primaryBlueColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value,
      {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            12,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            12,
            isBold ? FontWeight.w700 : FontWeight.w600,
            valueColor ??
                (isBold
                    ? AppColors.primaryBlueColor
                    : AppColors.primaryTextColor),
          ),
        ),
      ],
    );
  }

  Widget _buildItemCard(TakeawayOrderItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: AppText(
              text: "${item.quantity ?? 1}x",
              style: appTextStyle(
                12,
                FontWeight.w700,
                AppColors.primaryBlueColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: item.itemName ?? 'Item',
                  style: appTextStyle(
                    13,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                if (item.variantName != null)
                  AppText(
                    text: item.variantName!,
                    style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                  ),
                if (item.categoryName != null)
                  AppText(
                    text: item.categoryName!,
                    style: appTextStyle(10, FontWeight.w400, AppColors.mediumGrey),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppText(
                text: "₹${item.amount?.toStringAsFixed(2) ?? '0.00'}",
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              if (item.status != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getStatusColor(item.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: AppText(
                    text: item.status!,
                    style: appTextStyle(
                      9,
                      FontWeight.w600,
                      _getStatusColor(item.status),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
