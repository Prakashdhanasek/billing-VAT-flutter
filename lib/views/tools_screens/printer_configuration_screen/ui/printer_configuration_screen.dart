import 'dart:async';
import 'dart:io';
import 'package:accounting_flutter/model/receipt_template/printer_config_model.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

class PrinterConfigurationScreen extends StatefulWidget {
  const PrinterConfigurationScreen({super.key});

  @override
  State<PrinterConfigurationScreen> createState() =>
      _PrinterConfigurationScreenState();
}

class _PrinterConfigurationScreenState
    extends State<PrinterConfigurationScreen> {
  final ThermalPrintService _printService = ThermalPrintService();

  bool _isScanning = false;
  bool _isConnecting = false;
  List<BluetoothDeviceInfo> _devices = [];
  BluetoothDeviceInfo? _selectedDevice;
  PrinterStatus _printerStatus = PrinterStatus.disconnected;
  String? _errorMessage;

  // Settings
  PrinterPaperSize _paperSize = PrinterPaperSize.mm80;
  bool _autoCut = true;
  int _printDensity = 5;

  // Saved printer info
  String? _savedPrinterAddress;
  String? _savedPrinterName;
  bool _isQuickConnecting = false;

  // Discovered devices filter
  bool _showAllDevices = false;

  // KOT Multi-Printer
  bool _isKotModule = false;

  bool _kotBluetoothEnabled = false;
  String _kotPaperSize = '80'; // '80' or '58'
  int? _selectedKotBranchId;

  // Retail IP Printer
  String? _retailIpPrinterIp;
  String? _retailIpPrinterPort;
  String? _retailIpPrinterName;
  bool? _retailIpConnectionStatus;
  bool _isCheckingRetailIp = false;

  // Printer connection status: printerId -> true (connected), false (failed), null (not checked)
  final Map<int, bool?> _printerConnectionStatus = {};
  final Set<int> _checkingPrinters = {};

  /// Check connection for a single printer by id, ip, port
  Future<void> _checkSinglePrinterConnection(int printerId, String ip, String port) async {
    if (_checkingPrinters.contains(printerId)) return;
    if (ip.isEmpty) return;

    setState(() {
      _checkingPrinters.add(printerId);
    });

    final success = await _testKotPrinterConnection(ip, port);

    if (mounted) {
      setState(() {
        _printerConnectionStatus[printerId] = success;
        _checkingPrinters.remove(printerId);
      });
    }
  }

  /// Check connection for all KOT printers
  Future<void> _checkAllPrinterConnections() async {
    final kotController = context.read<KotController>();
    final printers = kotController.kotPrinterList;
    if (printers.isEmpty) return;
    setState(() {
      _printerConnectionStatus.clear();
    });
    await Future.wait(printers.map((p) {
      final id = p.id;
      final addressParts = (p.address ?? '').split(':');
      final ip = addressParts.isNotEmpty ? addressParts[0] : '';
      final port = addressParts.length > 1 ? addressParts[1] : '9100';
      if (id == null) return Future.value();
      return _checkSinglePrinterConnection(id, ip, port);
    }));
  }

  @override
  void initState() {
    super.initState();
    _initService();
    _setupCallbacks();
    _checkPermissions();
    _loadSavedPrinter();
    _loadRetailIpPrinter();
    _checkUserModule();
    // Listen for tab changes to fetch KOT printers when print tab is selected
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navController = context.read<NavigationController>();
      navController.addListener(_onTabChanged);
    });
  }

  void _onTabChanged() {
    if (!mounted) return;
    try {
      final navController = context.read<NavigationController>();
      // Index 4 is the Print tab in the bottom navigation
      if (navController.currentIndex == 4 && _isKotModule && mounted) {
        _fetchKotPrintersForSelectedBranch();
      }
    } catch (e) {
      debugPrint('Error in _onTabChanged: $e');
    }
  }

  Future<void> _fetchKotPrintersForSelectedBranch() async {
    if (!mounted) return;
    final branchController = context.read<BranchController>();
    final kotController = context.read<KotController>();

    // Ensure branches are loaded
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
      if (!mounted) return;
    }

    if (branchController.branches.isNotEmpty) {
      final branchId = _selectedKotBranchId ?? branchController.branches.first.id;
      if (branchId != null) {
        setState(() {
          _selectedKotBranchId = branchId;
          _printerConnectionStatus.clear(); // Clear stale statuses before reload
        });
        await kotController.fetchKotPrinters(
          context: context,
          branchId: branchId,
        );
        if (mounted) {
          _checkAllPrinterConnections();
        }
      }
    }
  }

  Future<void> _initService() async {
    await _printService.init();
  }

  Future<void> _loadSavedPrinter() async {
    final address = await SecureStorage.getPrinterAddress();
    final name = await SecureStorage.getPrinterName();
    if (!mounted) return;
    if (address != null && address.isNotEmpty) {
      setState(() {
        _savedPrinterAddress = address;
        _savedPrinterName = name;
      });
    }
  }

  Future<void> _loadRetailIpPrinter() async {
    final config = await SecureStorage.getRetailIpPrinter();
    if (!mounted) return;
    if (config != null) {
      setState(() {
        _retailIpPrinterIp = config['ip'];
        _retailIpPrinterPort = config['port'];
        _retailIpPrinterName = config['name'];
      });
      _checkRetailIpConnection();
    }
  }

  Future<void> _checkRetailIpConnection() async {
    if (_retailIpPrinterIp == null || _retailIpPrinterIp!.isEmpty) return;
    if (_isCheckingRetailIp) return;
    setState(() { _isCheckingRetailIp = true; });
    final success = await _testKotPrinterConnection(
      _retailIpPrinterIp!,
      _retailIpPrinterPort ?? '9100',
    );
    if (mounted) {
      setState(() {
        _retailIpConnectionStatus = success;
        _isCheckingRetailIp = false;
      });
    }
  }

  void _showRetailIpPrinterDialog({bool isEdit = false}) {
    final nameController = TextEditingController(text: isEdit ? (_retailIpPrinterName ?? '') : '');
    final ipController = TextEditingController(text: isEdit ? (_retailIpPrinterIp ?? '') : '');
    final portController = TextEditingController(text: isEdit ? (_retailIpPrinterPort ?? '9100') : '9100');
    bool isTesting = false;
    String? testResult;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(
                    isEdit ? Icons.edit : Icons.add_circle_outline,
                    color: AppColors.primaryBlueColor,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  AppText(
                    text: isEdit ? 'Edit IP Printer' : 'Add IP Printer',
                    style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Printer Name',
                      hintText: 'e.g. Receipt Printer',
                      prefixIcon: const Icon(Icons.label_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ipController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'IP Address',
                      hintText: 'e.g. 192.168.1.100',
                      prefixIcon: const Icon(Icons.wifi),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: portController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Port',
                      hintText: '9100',
                      prefixIcon: const Icon(Icons.settings_ethernet),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Test connection
                  GestureDetector(
                    onTap: isTesting
                        ? null
                        : () async {
                            final ip = ipController.text.trim();
                            final port = portController.text.trim().isEmpty ? '9100' : portController.text.trim();
                            if (ip.isEmpty) {
                              setDialogState(() { testResult = 'Please enter an IP address'; });
                              return;
                            }
                            setDialogState(() { isTesting = true; testResult = null; });
                            final success = await _testKotPrinterConnection(ip, port);
                            setDialogState(() {
                              isTesting = false;
                              testResult = success ? '✓ Connected successfully!' : '✗ Connection failed. Check IP and port.';
                            });
                          },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Center(
                        child: isTesting
                            ? SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryBlueColor))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.network_check, size: 18, color: AppColors.primaryBlueColor),
                                  const SizedBox(width: 8),
                                  AppText(text: 'Test Connection', style: appTextStyle(13, FontWeight.w600, AppColors.primaryBlueColor)),
                                ],
                              ),
                      ),
                    ),
                  ),
                  if (testResult != null) ...[
                    const SizedBox(height: 10),
                    AppText(
                      text: testResult!,
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        testResult!.startsWith('✓') ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: AppText(text: 'Cancel', style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameController.text.trim().isEmpty ? 'IP Printer' : nameController.text.trim();
                          final ip = ipController.text.trim();
                          final port = portController.text.trim().isEmpty ? '9100' : portController.text.trim();
                          if (ip.isEmpty) {
                            setDialogState(() { testResult = 'IP address is required'; });
                            return;
                          }
                          setDialogState(() { isSaving = true; });
                          await SecureStorage.storeRetailIpPrinter(ip: ip, port: port, name: name);
                          if (mounted) {
                            setState(() {
                              _retailIpPrinterIp = ip;
                              _retailIpPrinterPort = port;
                              _retailIpPrinterName = name;
                              _retailIpConnectionStatus = null;
                            });
                          }
                          if (dialogContext.mounted) Navigator.pop(dialogContext);
                          _checkRetailIpConnection();
                          _showSnackBar('IP printer saved successfully', isSuccess: true);
                        },
                  child: isSaving
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : AppText(text: isEdit ? 'Update' : 'Save', style: appTextStyle(14, FontWeight.w600, Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _removeRetailIpPrinter() async {
    await SecureStorage.clearRetailIpPrinter();
    if (mounted) {
      setState(() {
        _retailIpPrinterIp = null;
        _retailIpPrinterPort = null;
        _retailIpPrinterName = null;
        _retailIpConnectionStatus = null;
      });
      _showSnackBar('IP printer removed', isSuccess: true);
    }
  }

  Future<void> _checkUserModule() async {
    try {
      final moduleName = await SecureStorage.getUserModuleName();
      if (!mounted) return;
      
      final isKot = moduleName == 'kitchen_order_ticket';
      setState(() {
        _isKotModule = isKot;
      });
      
      if (isKot) {
        await _loadKotPrinters();
        if (!mounted) return;
        
        // Fetch branches and load first branch's KOT printers
        final branchController = context.read<BranchController>();
        if (branchController.branches.isEmpty) {
          await branchController.getBranches(context: context);
          if (!mounted) return;
        }
        
        if (branchController.branches.isNotEmpty) {
          final firstBranchId = branchController.branches.first.id;
          if (mounted) {
            setState(() {
              _selectedKotBranchId = firstBranchId;
            });
          }
          
          if (firstBranchId != null && mounted) {
            final kotController = context.read<KotController>();
            await kotController.fetchKotPrinters(
              context: context,
              branchId: firstBranchId,
            );
            // Auto-check all printer connections every time the screen opens
            if (mounted) {
              _checkAllPrinterConnections();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking user module: $e');
    }
  }

  Future<void> _loadKotPrinters() async {
    final btEnabled = await SecureStorage.getKotBluetoothEnabled();
    final paperSize = await SecureStorage.getKotPaperSize();
    if (!mounted) return;
    setState(() {
      _kotBluetoothEnabled = btEnabled;
      _kotPaperSize = paperSize;
    });
  }

  /// Returns null on success, or an error message on failure.
  Future<String?> _addKotPrinter(String name, String ip, String port, List<int> categoryIds, {bool isDefault = false, bool isKot = false, bool isPrintAll = false, bool isCash = false}) async {
    final kotController = context.read<KotController>();
    final branchId = _selectedKotBranchId ?? 0;
    final error = await kotController.saveKotPrinter(
      context: context,
      name: name,
      address: '$ip:$port',
      connectionType: 'Network',
      paperSize: '${_kotPaperSize}mm',
      autoCut: _autoCut,
      printDensity: _printDensity,
      branchId: branchId,
      categoryIds: categoryIds,
      isDefault: isDefault,
      isKot: isKot,
      isPrintAll: isPrintAll,
      isCash: isCash,
    );
    if (error == null && _selectedKotBranchId != null && mounted) {
      await kotController.fetchKotPrinters(
        context: context,
        branchId: _selectedKotBranchId!,
      );
    }
    return error;
  }

  /// Returns null on success, or an error message on failure.
  Future<String?> _updateKotPrinterApi(int printerId, String name, String ip, String port, List<int> categoryIds, {bool isDefault = false, bool isKot = false, bool isPrintAll = false, bool isCash = false}) async {
    final kotController = context.read<KotController>();
    final branchId = _selectedKotBranchId ?? 0;
    final error = await kotController.updateKotPrinter(
      context: context,
      printerId: printerId,
      name: name,
      address: '$ip:$port',
      connectionType: 'Network',
      paperSize: '${_kotPaperSize}mm',
      autoCut: _autoCut,
      printDensity: _printDensity,
      branchId: branchId,
      categoryIds: categoryIds,
      isDefault: isDefault,
      isKot: isKot,
      isPrintAll: isPrintAll,
      isCash: isCash,
    );
    if (error == null && _selectedKotBranchId != null && mounted) {
      await kotController.fetchKotPrinters(
        context: context,
        branchId: _selectedKotBranchId!,
      );
    }
    return error;
  }

  Future<bool> _testKotPrinterConnection(String ip, String port) async {
    try {
      final socket = await Socket.connect(
        ip,
        int.tryParse(port) ?? 9100,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      return true;
    } catch (e) {
      return false;
    }
  }

  void _showAddKotPrinterDialog({KotPrinterListResponseModel? editPrinter}) {
    // Parse IP and port from address for editing
    String editIp = '';
    String editPort = '9100';
    if (editPrinter != null && editPrinter.address != null) {
      final parts = editPrinter.address!.split(':');
      editIp = parts.isNotEmpty ? parts[0] : '';
      editPort = parts.length > 1 ? parts[1] : '9100';
    }

    final nameController = TextEditingController(
      text: editPrinter?.name ?? '',
    );
    final ipController = TextEditingController(
      text: editIp,
    );
    final portController = TextEditingController(
      text: editPrinter != null
          ? editPort
          : '9100',
    );
    bool isTesting = false;
    String? testResult;
    String? apiError;
    bool isSaving = false;
    final dialogScrollController = ScrollController();

    // Print type toggles
    bool printDefault = editPrinter?.isDefault ?? false;
    bool printKot = editPrinter?.isKot ?? false;
    bool printAll = editPrinter?.isPrintAll ?? false;
    bool printCash = editPrinter?.isCash ?? false;
    String? printTypeError;

    // Category selection state
    final kotController = context.read<KotController>();
    List<int> selectedCategoryIds = [];
    String categorySearchQuery = '';
    final categorySearchController = TextEditingController();
    if (editPrinter != null && editPrinter.assignedCategories != null) {
      selectedCategoryIds = editPrinter.assignedCategories!
          .where((c) => c.categoryId != null)
          .map((c) => c.categoryId!)
          .toList();
    }

    // Always fetch latest categories when dialog opens
    kotController.fetchPrinterCategories(context: context);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    editPrinter != null ? Icons.edit : Icons.add_circle_outline,
                    color: AppColors.primaryBlueColor,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  AppText(
                    text: editPrinter != null
                        ? 'Edit KOT Printer'
                        : 'Add KOT Printer',
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                controller: dialogScrollController,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Printer Name
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Printer Name',
                        hintText: 'e.g. Kitchen Printer 1',
                        prefixIcon: const Icon(Icons.label_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // IP Address
                    TextField(
                      controller: ipController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'IP Address',
                        hintText: 'e.g. 192.168.1.100',
                        prefixIcon: const Icon(Icons.wifi),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Port
                    TextField(
                      controller: portController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Port',
                        hintText: '9100',
                        prefixIcon: const Icon(Icons.settings_ethernet),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Print Type Options
                    AppText(
                      text: 'Print Types',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      text: 'Select which receipts this printer should print',
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            title: AppText(
                              text: 'Default',
                              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                            value: printDefault,
                            activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.5),
                            activeThumbColor: AppColors.primaryBlueColor,
                            onChanged: (value) {
                              if (value && (printKot || printAll)) {
                                setDialogState(() {
                                  printTypeError = 'Only one of Default, KOT, or Print All can be selected at a time';
                                });
                                return;
                              }
                              setDialogState(() {
                                printDefault = value;
                                printTypeError = null;
                              });
                            },
                          ),
                          Divider(height: 1, color: Colors.grey.shade300),
                          SwitchListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            title: AppText(
                              text: 'KOT',
                              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                            value: printKot,
                            activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.5),
                            activeThumbColor: AppColors.primaryBlueColor,
                            onChanged: (value) {
                              if (value && (printDefault || printAll)) {
                                setDialogState(() {
                                  printTypeError = 'Only one of Default, KOT, or Print All can be selected at a time';
                                });
                                return;
                              }
                              setDialogState(() {
                                printKot = value;
                                printTypeError = null;
                              });
                            },
                          ),
                          Divider(height: 1, color: Colors.grey.shade300),
                          SwitchListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            title: AppText(
                              text: 'Print All',
                              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                            value: printAll,
                            activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.5),
                            activeThumbColor: AppColors.primaryBlueColor,
                            onChanged: (value) {
                              if (value && (printDefault || printKot)) {
                                setDialogState(() {
                                  printTypeError = 'Only one of Default, KOT, or Print All can be selected at a time';
                                });
                                return;
                              }
                              setDialogState(() {
                                printAll = value;
                                printTypeError = null;
                              });
                            },
                          ),
                          Divider(height: 1, color: Colors.grey.shade300),
                          SwitchListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            title: AppText(
                              text: 'Cash',
                              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                            value: printCash,
                            activeTrackColor: AppColors.primaryBlueColor.withOpacity(0.5),
                            activeThumbColor: AppColors.primaryBlueColor,
                            onChanged: (value) {
                              setDialogState(() {
                                printCash = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    if (printTypeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          printTypeError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    if (printKot) ...[
                    const SizedBox(height: 16),
                    // Category Assignment Section
                    AppText(
                      text: 'Assign Categories',
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      text: 'Select which item categories this printer should handle',
                      style: appTextStyle(
                        12,
                        FontWeight.w400,
                        AppColors.mediumGrey,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Category search field
                    TextField(
                      controller: categorySearchController,
                      decoration: InputDecoration(
                        hintText: 'Search categories...',
                        hintStyle: appTextStyle(13, FontWeight.w400, AppColors.hintTextColor),
                        prefixIcon: Icon(Icons.search, size: 20, color: AppColors.mediumGrey),
                        suffixIcon: categorySearchQuery.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  categorySearchController.clear();
                                  setDialogState(() {
                                    categorySearchQuery = '';
                                  });
                                },
                                child: Icon(Icons.clear, size: 18, color: AppColors.mediumGrey),
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: AppColors.primaryBlueColor),
                        ),
                        isDense: true,
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          categorySearchQuery = value.trim().toLowerCase();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    // Category list with checkboxes
                    ChangeNotifierProvider.value(
                      value: kotController,
                      child: Consumer<KotController>(
                        builder: (_, controller, __) {
                          if (controller.isFetchingPrinterCategories) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          }
                          if (controller.printerCategories.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: AppText(
                                  text: 'No categories available',
                                  style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                                ),
                              ),
                            );
                          }
                          final filteredCategories = categorySearchQuery.isEmpty
                              ? controller.printerCategories
                              : controller.printerCategories
                                  .where((c) =>
                                      (c.categoryName ?? '').toLowerCase().contains(categorySearchQuery))
                                  .toList();
                          if (filteredCategories.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: AppText(
                                  text: 'No categories match "$categorySearchQuery"',
                                  style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                                ),
                              ),
                            );
                          }
                          return Container(
                            constraints: const BoxConstraints(maxHeight: 200),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredCategories.length,
                              itemBuilder: (_, index) {
                                final category = filteredCategories[index];
                                final isSelected = selectedCategoryIds.contains(category.id);
                                return CheckboxListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                                  title: AppText(
                                    text: category.categoryName ?? 'Unknown',
                                    style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                                  ),
                                  value: isSelected,
                                  activeColor: AppColors.primaryBlueColor,
                                  onChanged: (checked) {
                                    setDialogState(() {
                                      if (category.categoryCode == 'ALL') {
                                        // Select or deselect all categories
                                        if (checked == true) {
                                          selectedCategoryIds = controller.printerCategories
                                              .where((c) => c.id != null)
                                              .map((c) => c.id!)
                                              .toList();
                                        } else {
                                          selectedCategoryIds.clear();
                                        }
                                      } else {
                                        if (checked == true && category.id != null) {
                                          selectedCategoryIds.add(category.id!);
                                        } else if (category.id != null) {
                                          selectedCategoryIds.remove(category.id);
                                          // Also uncheck "All" if it was selected
                                          final allCategory = controller.printerCategories
                                              .where((c) => c.categoryCode == 'ALL')
                                              .firstOrNull;
                                          if (allCategory?.id != null) {
                                            selectedCategoryIds.remove(allCategory!.id);
                                          }
                                        }
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    if (selectedCategoryIds.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      AppText(
                        text: '${selectedCategoryIds.length} categor${selectedCategoryIds.length == 1 ? 'y' : 'ies'} selected',
                        style: appTextStyle(12, FontWeight.w500, AppColors.primaryBlueColor),
                      ),
                    ],
                    ], // end printKot categories
                    const SizedBox(height: 16),
                    // Test Connection Button
                    GestureDetector(
                      onTap: isTesting
                          ? null
                          : () async {
                              final ip = ipController.text.trim();
                              final port = portController.text.trim();
                              if (ip.isEmpty) {
                                setDialogState(() {
                                  testResult = 'Please enter an IP address';
                                });
                                return;
                              }
                              setDialogState(() {
                                isTesting = true;
                                testResult = null;
                              });
                              final success =
                                  await _testKotPrinterConnection(ip, port);
                              setDialogState(() {
                                isTesting = false;
                                testResult = success
                                    ? 'Connection successful!'
                                    : 'Connection failed. Check IP & port.';
                              });
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (dialogScrollController.hasClients) {
                                  dialogScrollController.animateTo(
                                    dialogScrollController.position.maxScrollExtent,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOut,
                                  );
                                }
                              });
                            },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Center(
                          child: isTesting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.network_check,
                                      size: 18,
                                      color: AppColors.primaryBlueColor,
                                    ),
                                    const SizedBox(width: 6),
                                    AppText(
                                      text: 'Test Connection',
                                      style: appTextStyle(
                                        13,
                                        FontWeight.w600,
                                        AppColors.primaryBlueColor,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    if (testResult != null) ...[
                      const SizedBox(height: 10),
                      AppText(
                        text: testResult!,
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          testResult!.contains('successful')
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                    ],
                    if (apiError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Text(
                          apiError!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: AppText(
                    text: 'Cancel',
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.mediumGrey,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isSaving ? null : () async {
                    final name = nameController.text.trim();
                    final ip = ipController.text.trim();
                    final port = portController.text.trim().isEmpty
                        ? '9100'
                        : portController.text.trim();
                    // Validation
                    if (name.isEmpty) {
                      setDialogState(() { apiError = 'Printer name is required'; });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(dialogScrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                        }
                      });
                      return;
                    }
                    if (ip.isEmpty) {
                      setDialogState(() { apiError = 'IP address is required'; });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(dialogScrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                        }
                      });
                      return;
                    }
                    if (port.isEmpty) {
                      setDialogState(() { apiError = 'Port is required'; });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(dialogScrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                        }
                      });
                      return;
                    }
                    if (!printDefault && !printKot && !printAll && !printCash) {
                      setDialogState(() { apiError = 'Please select at least one print type'; });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(dialogScrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                        }
                      });
                      return;
                    }
                    if (printKot && selectedCategoryIds.isEmpty) {
                      setDialogState(() { apiError = 'Please select at least one category for KOT printer'; });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(dialogScrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                        }
                      });
                      return;
                    }
                    setDialogState(() {
                      isSaving = true;
                      apiError = null;
                    });
                    // Only send category IDs when KOT is enabled, filter out "All" (id 0)
                    final categoryIdsToSend = printKot
                        ? selectedCategoryIds.where((id) => id != 0).toList()
                        : <int>[];
                    String? error;
                    if (editPrinter != null && editPrinter.id != null) {
                      error = await _updateKotPrinterApi(editPrinter.id!, name, ip, port, categoryIdsToSend, isDefault: printDefault, isKot: printKot, isPrintAll: printAll, isCash: printCash);
                    } else {
                      error = await _addKotPrinter(name, ip, port, categoryIdsToSend, isDefault: printDefault, isKot: printKot, isPrintAll: printAll, isCash: printCash);
                    }
                    if (error != null) {
                      setDialogState(() {
                        apiError = error;
                        isSaving = false;
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (dialogScrollController.hasClients) {
                          dialogScrollController.animateTo(
                            dialogScrollController.position.maxScrollExtent,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                    } else if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      // Refresh printer listing
                      _fetchKotPrintersForSelectedBranch();
                    }
                  },
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : AppText(
                          text: editPrinter != null ? 'Update' : 'Save',
                          style: appTextStyle(14, FontWeight.w600, Colors.white),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _quickConnectSavedPrinter() async {
    if (_savedPrinterAddress == null || !mounted) return;

    setState(() {
      _isQuickConnecting = true;
      _errorMessage = null;
    });

    try {
      final device = BluetoothDeviceInfo(
        name: _savedPrinterName,
        address: _savedPrinterAddress,
      );
      final result = await _printService.connect(device);
      if (!mounted) return;
      
      setState(() {
        _isQuickConnecting = false;
        if (result.success) {
          _selectedDevice = device;
        }
      });

      if (result.success) {
        _showSnackBar('Connected to ${_savedPrinterName ?? "printer"}', isSuccess: true);
      } else {
        _showSnackBar(
          result.message ?? 'Connection failed. Try scanning for devices.',
          isSuccess: false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isQuickConnecting = false;
          _errorMessage = 'Quick connect failed: $e';
        });
      }
    }
  }

  void _setupCallbacks() {
    _printService.onStatusChanged = (status) {
      if (mounted) {
        setState(() => _printerStatus = status);
      }
    };

    _printService.onDevicesFound = (devices) {
      if (!mounted) return;
      // Sort devices: likely printers first, then others
      final sortedDevices = List<BluetoothDeviceInfo>.from(devices);
      sortedDevices.sort((a, b) {
        final aIsPrinter = _isLikelyPrinter(a.name);
        final bIsPrinter = _isLikelyPrinter(b.name);
        if (aIsPrinter && !bIsPrinter) return -1;
        if (!aIsPrinter && bIsPrinter) return 1;
        return 0;
      });
      if (mounted) {
        setState(() => _devices = sortedDevices);
      }
    };
  }

  /// Check if device name suggests it's a printer
  bool _isLikelyPrinter(String? name) {
    if (name == null) return false;
    final lowerName = name.toLowerCase();
    // Common thermal printer name patterns
    final printerKeywords = [
      'print',
      'pos',
      'mpt',
      'mtp',
      'thermal',
      'receipt',
      'bluetooth printer',
      'bt-',
      'hm-',
      'pt-',
      'rp-',
      'esc',
      'zj-',
      'xp-',
      'nt-',
      'sp-',
      'ts-',
      'wh-',
      'gprinter',
      'epson',
      'star',
      'bixolon',
      'zebra',
      'sunmi',
      'munbyn',
      'gainscha',
      'rongta',
      'cashino',
    ];
    return printerKeywords.any((keyword) => lowerName.contains(keyword));
  }

  Future<void> _checkPermissions() async {
    if (Platform.isIOS) {
      // On iOS, Bluetooth permission covers scanning and connecting.
      // Location is generally not required for Bluetooth scanning on iOS.
      final bluetooth = await Permission.bluetooth.request();
      if (bluetooth.isDenied) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Bluetooth permission is required to scan for printers';
          });
        }
      }
    } else {
      // Request Bluetooth and Location permissions for Android
      final bluetoothScan = await Permission.bluetoothScan.request();
      final bluetoothConnect = await Permission.bluetoothConnect.request();
      final location = await Permission.location.request();

      if (bluetoothScan.isDenied ||
          bluetoothConnect.isDenied ||
          location.isDenied) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Bluetooth and Location permissions are required';
          });
        }
      }
    }
  }

  Future<void> _startScan() async {
    // Check permissions first
    if (Platform.isIOS) {
      final bluetooth = await Permission.bluetooth.status;
      if (bluetooth.isDenied) {
        await _checkPermissions();
        final status = await Permission.bluetooth.status;
        if (status.isDenied) {
          if (mounted) {
            setState(() => _errorMessage = 'Bluetooth permission is required to scan');
          }
          return;
        }
      }
    } else {
      final bluetoothScan = await Permission.bluetoothScan.status;
      final bluetoothConnect = await Permission.bluetoothConnect.status;
      final location = await Permission.location.status;
      
      if (bluetoothScan.isDenied || bluetoothConnect.isDenied || location.isDenied) {
        await _checkPermissions();
        // Re-check after request
        final scanStatus = await Permission.bluetoothScan.status;
        final connectStatus = await Permission.bluetoothConnect.status;
        final locationStatus = await Permission.location.status;
        
        if (scanStatus.isDenied || connectStatus.isDenied || locationStatus.isDenied) {
          if (mounted) {
            setState(() => _errorMessage = 'Bluetooth and Location permissions are required to scan');
          }
          return;
        }
      }
    }

    // Check if Bluetooth is enabled
    final isBluetoothOn = await _printService.isBluetoothOn();
    if (!isBluetoothOn) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Bluetooth is Off'),
            content: const Text('Please turn on Bluetooth to scan for printers.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await openAppSettings();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isScanning = true;
        _devices = [];
        _errorMessage = null;
      });
    }

    try {
      await _printService.startScan(timeout: const Duration(seconds: 10));

      // Stop scanning after timeout
      Future.delayed(const Duration(seconds: 10), () {
        if (_isScanning && mounted) {
          _stopScan();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to scan: $e';
          _isScanning = false;
        });
      }
    }
  }

  Future<void> _stopScan() async {
    await _printService.stopScan();
    if (mounted) {
      setState(() => _isScanning = false);
    }
  }

  Future<void> _connectDevice(BluetoothDeviceInfo device) async {
    if (!mounted) return;
    setState(() {
      _isConnecting = true;
      _selectedDevice = device;
      _errorMessage = null;
    });

    try {
      final result = await _printService.connect(device);
      if (!mounted) return;
      
      setState(() => _isConnecting = false);

      if (result.success) {
        // Save printer info to storage
        if (device.address != null) {
          await SecureStorage.storePrinterAddress(device.address!);
        }
        if (device.name != null) {
          await SecureStorage.storePrinterName(device.name!);
        }
        if (mounted) {
          _showSnackBar('Connected to ${device.name}', isSuccess: true);
        }
      } else {
        if (mounted) {
          _showSnackBar(
            result.message ?? 'Connection failed',
            isSuccess: false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConnecting = false;
          _errorMessage = 'Connection failed: $e';
        });
      }
    }
  }

  Future<void> _disconnectDevice() async {
    await _printService.disconnect();
    // Don't clear saved printer settings - keep them for quick reconnect
    setState(() => _selectedDevice = null);
    _showSnackBar('Printer disconnected', isSuccess: true);
  }

  Future<void> _printTestPage() async {
    final result = await _printService.printTestPage();
    _showSnackBar(
      result.message ?? (result.success ? 'Test printed' : 'Print failed'),
      isSuccess: result.success,
    );
  }

  void _showSnackBar(String message, {bool isSuccess = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    try {
      if (mounted) {
        final navController = context.read<NavigationController>();
        navController.removeListener(_onTabChanged);
      }
    } catch (e) {
      debugPrint('Error removing listener: $e');
    }
    _printService.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Printer Configuration',
        centerTitle: true,
        callback: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            // Navigate back to Home tab when used in bottom nav
            final navController = context.read<NavigationController>();
            navController.updateIndex(0);
          }
        },
      ),
      body: isTablet && isLandscape
        ? _buildTabletLandscapeBody(width, height)
        : SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 24 : width * 0.04,
          vertical: isTablet ? 20 : height * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Status Card
            _buildStatusCard(width),

            SizedBox(height: isTablet ? 16 : height * 0.02),

            // KOT Multi-Printer Section (show only if module is kitchen_order_ticket)
            if (_isKotModule) _buildKotPrinterSection(width, height),

            if (_isKotModule) SizedBox(height: isTablet ? 16 : height * 0.02),

            // IP Printer Section (show for non-KOT / retail module)
            if (!_isKotModule) _buildRetailIpPrinterSection(width, height),

            if (!_isKotModule) SizedBox(height: isTablet ? 16 : height * 0.02),

            // Quick Connect Section (show only if saved printer exists and not connected)
            if (_savedPrinterAddress != null && !_printService.isConnected)
              _buildQuickConnectSection(width, height),

            if (_savedPrinterAddress != null && !_printService.isConnected)
              SizedBox(height: isTablet ? 16 : height * 0.02),

            // Scan Section
            _buildScanSection(width, height),

            SizedBox(height: isTablet ? 16 : height * 0.02),

            // Discovered Printers
            _buildDiscoveredPrinters(width, height),

            SizedBox(height: isTablet ? 16 : height * 0.02),

            // Settings Section
            _buildSettingsSection(width, height),

            SizedBox(height: isTablet ? 16 : height * 0.02),

            // Actions
            if (_printService.isConnected) _buildActionsSection(width, height),
          ],
        ),
      ),
    );
  }

  /// Tablet landscape: two-column layout
  Widget _buildTabletLandscapeBody(double width, double height) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left column: Status + KOT/IP Printers + Quick Connect
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusCard(width),
                const SizedBox(height: 16),
                if (_isKotModule) ...[  
                  _buildKotPrinterSection(width, height),
                  const SizedBox(height: 16),
                ],
                if (!_isKotModule) ...[
                  _buildRetailIpPrinterSection(width, height),
                  const SizedBox(height: 16),
                ],
                if (_savedPrinterAddress != null && !_printService.isConnected) ...[  
                  _buildQuickConnectSection(width, height),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
          const SizedBox(width: 20),
          // Right column: Scan + Discovered Printers + Settings + Actions
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildScanSection(width, height),
                const SizedBox(height: 16),
                _buildDiscoveredPrinters(width, height),
                const SizedBox(height: 16),
                _buildSettingsSection(width, height),
                const SizedBox(height: 16),
                if (_printService.isConnected) _buildActionsSection(width, height),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKotPrinterSection(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.restaurant_menu,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'KOT Printers',
                        style: appTextStyle(
                          16,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      Consumer<KotController>(
                        builder: (_, ctrl, __) {
                          final count = ctrl.kotPrinterList.length;
                          return AppText(
                            text: '$count printer${count == 1 ? '' : 's'} configured',
                            style: appTextStyle(
                              12,
                              FontWeight.w400,
                              AppColors.mediumGrey,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showAddKotPrinterDialog(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      AppText(
                        text: 'Add',
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Branch Selection
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedKotBranchId,
                    isExpanded: true,
                    isDense: true,
                    hint: Row(
                      children: [
                        Icon(Icons.store_rounded, size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Text(
                          'Select Branch',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    icon: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade600, size: 20),
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Row(
                          children: [
                            Icon(Icons.store_rounded, size: 18, color: AppColors.primaryBlueColor),
                            const SizedBox(width: 8),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedKotBranchId = value;
                        });
                        context.read<KotController>().fetchKotPrinters(
                          context: context,
                          branchId: value,
                        );
                      }
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Consumer<KotController>(
            builder: (context, kotController, child) {
              final apiPrinters = kotController.kotPrinterList;
              if (apiPrinters.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.shade200,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.print_disabled,
                        size: 40,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 8),
                      AppText(
                        text: 'No KOT printers configured',
                        style: appTextStyle(
                          14,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      AppText(
                        text: 'Add printers via IP to send kitchen orders',
                        style: appTextStyle(
                          12,
                          FontWeight.w400,
                          AppColors.hintTextColor,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: apiPrinters.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final printer = apiPrinters[index];
                  return _buildApiKotPrinterCard(printer, width);
                },
              );
            },
          ),

          const SizedBox(height: 14),

          // Paper size selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.receipt_long, size: 18, color: Colors.blue.shade700),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'Paper Size',
                        style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      AppText(
                        text: 'Select paper width for all KOT printers',
                        style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final newSize = _kotPaperSize == '80' ? '58' : '80';
                    setState(() => _kotPaperSize = newSize);
                    await SecureStorage.storeKotPaperSize(newSize);
                    _showSnackBar('KOT paper size set to ${newSize}mm', isSuccess: true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AppText(
                      text: '${_kotPaperSize}mm',
                      style: appTextStyle(13, FontWeight.w700, Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Bluetooth toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _kotBluetoothEnabled
                  ? Colors.blue.shade50
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _kotBluetoothEnabled
                    ? Colors.blue.shade200
                    : Colors.grey.shade200,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _kotBluetoothEnabled
                        ? Colors.blue.shade100
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.bluetooth,
                    size: 18,
                    color: _kotBluetoothEnabled
                        ? Colors.blue.shade700
                        : Colors.grey.shade500,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'Include Bluetooth Printer',
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      AppText(
                        text: 'Also print KOT to connected Bluetooth printer',
                        style: appTextStyle(
                          11,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _kotBluetoothEnabled,
                  activeThumbColor: AppColors.primaryBlueColor,
                  activeTrackColor: AppColors.primaryBlueColor.withValues(alpha: 0.4),
                  onChanged: (value) async {
                    setState(() => _kotBluetoothEnabled = value);
                    await SecureStorage.storeKotBluetoothEnabled(value);
                    _showSnackBar(
                      value
                          ? 'Bluetooth printer included for KOT'
                          : 'Bluetooth printer excluded from KOT',
                      isSuccess: true,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrinterTypeBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: AppText(
        text: label,
        style: appTextStyle(10, FontWeight.w600, color),
      ),
    );
  }

  Widget _buildApiKotPrinterCard(KotPrinterListResponseModel printer, double width) {
    // Parse IP and port from address (e.g. "192.45.1.45:9100")
    final addressParts = (printer.address ?? '').split(':');
    final ip = addressParts.isNotEmpty ? addressParts[0] : '';
    final port = addressParts.length > 1 ? addressParts[1] : '9100';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.print,
              color: Colors.orange.shade700,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        text: printer.name ?? 'Unnamed Printer',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ),
                    // Connection status badge
                    if (printer.id != null) ...[
                      if (_checkingPrinters.contains(printer.id))
                        const SizedBox(
                          width: 14, height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (_printerConnectionStatus.containsKey(printer.id))
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _printerConnectionStatus[printer.id] == true
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: AppText(
                            text: _printerConnectionStatus[printer.id] == true
                                ? 'Connected'
                                : 'Disconnected',
                            style: appTextStyle(
                              10, FontWeight.w600,
                              _printerConnectionStatus[printer.id] == true
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                AppText(
                  text: printer.address ?? '',
                  style: appTextStyle(
                    12,
                    FontWeight.w400,
                    AppColors.mediumGrey,
                  ),
                ),
                if (printer.paperSize != null) ...[
                  const SizedBox(height: 2),
                  AppText(
                    text: 'Paper: ${printer.paperSize}',
                    style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (printer.isDefault == true)
                      _buildPrinterTypeBadge('Default', Colors.blue),
                    if (printer.isKot == true)
                      _buildPrinterTypeBadge('KOT', Colors.orange),
                    if (printer.isPrintAll == true)
                      _buildPrinterTypeBadge('Print All', Colors.purple),
                    if (printer.isCash == true)
                      _buildPrinterTypeBadge('Cash', Colors.teal),
                  ],
                ),
                if (printer.assignedCategories != null &&
                    printer.assignedCategories!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: printer.assignedCategories!.map((cat) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: AppText(
                          text: cat.categoryName ?? '',
                          style: appTextStyle(10, FontWeight.w500, AppColors.primaryBlueColor),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Test connection
          GestureDetector(
            onTap: printer.id != null && !_checkingPrinters.contains(printer.id)
                ? () => _checkSinglePrinterConnection(printer.id!, ip, port)
                : null,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.network_check,
                color: Colors.green.shade700,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Edit
          GestureDetector(
            onTap: () => _showAddKotPrinterDialog(editPrinter: printer),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.edit,
                color: AppColors.primaryBlueColor,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Delete
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  title: AppText(
                    text: 'Remove Printer',
                    style: appTextStyle(
                      16,
                      FontWeight.w600,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  content: Text(
                    'Are you sure you want to remove "${printer.name}"?',
                    style: appTextStyle(
                      14,
                      FontWeight.w400,
                      AppColors.primaryTextColor,
                      null,
                      null,
                      TextOverflow.visible,
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: AppText(
                        text: 'Cancel',
                        style: appTextStyle(
                          14,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        if (printer.id != null) {
                          final kotController = context.read<KotController>();
                          final success = await kotController.deleteKotPrinter(
                            context: context,
                            printerId: printer.id!,
                          );
                          if (success && _selectedKotBranchId != null && mounted) {
                            await kotController.fetchKotPrinters(
                              context: context,
                              branchId: _selectedKotBranchId!,
                            );
                          }
                        }
                      },
                      child: AppText(
                        text: 'Remove',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.delete_outline,
                color: Colors.red.shade700,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickConnectSection(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryBlueColor.withOpacity(0.1),
            AppColors.primaryBlueColor.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryBlueColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.history,
                color: AppColors.primaryBlueColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              AppText(
                text: 'Previously Connected',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.print,
                    color: AppColors.primaryBlueColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: _savedPrinterName ?? 'Saved Printer',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AppText(
                        text: _savedPrinterAddress ?? '',
                        style: appTextStyle(
                          12,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: _isQuickConnecting ? null : _quickConnectSavedPrinter,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _isQuickConnecting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bluetooth_connected,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              AppText(
                                text: 'Connect',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w600,
                                  Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Retail IP Printer Section ────────────────────────────────────────

  Widget _buildRetailIpPrinterSection(double width, double height) {
    final hasIpPrinter = _retailIpPrinterIp != null && _retailIpPrinterIp!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.wifi, color: Colors.purple.shade700, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: 'IP / Network Printer',
                        style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      AppText(
                        text: 'Print via WiFi/LAN',
                        style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                      ),
                    ],
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showRetailIpPrinterDialog(isEdit: hasIpPrinter),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(hasIpPrinter ? Icons.edit : Icons.add, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      AppText(
                        text: hasIpPrinter ? 'Edit' : 'Add',
                        style: appTextStyle(12, FontWeight.w600, Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasIpPrinter)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(Icons.print_disabled, size: 40, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  AppText(
                    text: 'No IP printer configured',
                    style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                  ),
                  const SizedBox(height: 4),
                  AppText(
                    text: 'Add an IP/network printer to print receipts over WiFi',
                    style: appTextStyle(11, FontWeight.w400, AppColors.hintTextColor),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.print, color: Colors.purple.shade700, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: _retailIpPrinterName ?? 'IP Printer',
                                style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                              ),
                            ),
                            // Connection status badge
                            if (_isCheckingRetailIp)
                              const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else if (_retailIpConnectionStatus != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _retailIpConnectionStatus!
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.red.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _retailIpConnectionStatus!
                                        ? Colors.green.withOpacity(0.3)
                                        : Colors.red.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _retailIpConnectionStatus! ? Icons.check_circle : Icons.error,
                                      size: 12,
                                      color: _retailIpConnectionStatus! ? Colors.green : Colors.red,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _retailIpConnectionStatus! ? 'Online' : 'Offline',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: _retailIpConnectionStatus! ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          text: '${_retailIpPrinterIp}:${_retailIpPrinterPort ?? "9100"}',
                          style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Test connection
                  GestureDetector(
                    onTap: _isCheckingRetailIp ? null : _checkRetailIpConnection,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.network_check, color: Colors.green.shade700, size: 18),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Remove
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          title: AppText(text: 'Remove IP Printer', style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor)),
                          content: Text(
                            'Are you sure you want to remove "${_retailIpPrinterName ?? "IP Printer"}"?',
                            style: appTextStyle(14, FontWeight.w400, AppColors.primaryTextColor, null, null, TextOverflow.visible),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: AppText(text: 'Cancel', style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey)),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _removeRetailIpPrinter();
                              },
                              child: AppText(text: 'Remove', style: appTextStyle(14, FontWeight.w600, Colors.white)),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.delete_outline, color: Colors.red.shade700, size: 18),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(double width) {
    final isConnected = _printService.isConnected;
    final statusColor = isConnected ? Colors.green : Colors.grey;

    // Get connected KOT printers
    final connectedPrinters = <MapEntry<int, String>>[];
    final bool isBluetoothConnectedInKot = _isKotModule && _kotBluetoothEnabled && isConnected;
    if (_isKotModule) {
      final kotController = context.read<KotController>();
      for (final p in kotController.kotPrinterList) {
        if (p.id != null && _printerConnectionStatus[p.id] == true) {
          connectedPrinters.add(MapEntry(p.id!, p.name ?? 'Printer'));
        }
      }
    }
    final hasConnectedKotPrinters = connectedPrinters.isNotEmpty || isBluetoothConnectedInKot;
    final totalConnected = connectedPrinters.length + (isBluetoothConnectedInKot ? 1 : 0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isKotModule) ...[
            // Bluetooth / IP printer status (non-KOT module)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isConnected || _retailIpConnectionStatus == true)
                        ? Colors.green.withValues(alpha: 0.1)
                        : statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.print,
                    color: (isConnected || _retailIpConnectionStatus == true) ? Colors.green : statusColor,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: isConnected
                            ? _selectedDevice?.name ?? 'Bluetooth Connected'
                            : (_retailIpConnectionStatus == true
                                ? _retailIpPrinterName ?? 'IP Printer'
                                : 'No Printer Connected'),
                        style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                              color: isConnected
                                  ? Colors.green
                                  : (_retailIpConnectionStatus == true ? Colors.green : Colors.grey),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          AppText(
                            text: isConnected
                                ? 'Bluetooth ${_printerStatus.displayName}'
                                : (_retailIpConnectionStatus == true
                                    ? 'IP Printer Online'
                                    : _printerStatus.displayName),
                            style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isConnected)
                  IconButton(
                    onPressed: _disconnectDevice,
                    icon: const Icon(Icons.link_off, color: Colors.red),
                    tooltip: 'Disconnect',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primaryBlueColor.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: AppColors.primaryBlueColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Configure either Bluetooth or IP printer. If both are set up, Bluetooth is used when connected, otherwise IP.',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: AppColors.primaryBlueColor),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // KOT module: show connected network printers
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hasConnectedKotPrinters
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.print,
                    color: hasConnectedKotPrinters ? Colors.green : Colors.grey,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: _checkingPrinters.isNotEmpty
                            ? 'Checking printers...'
                            : hasConnectedKotPrinters
                                ? '$totalConnected Printer${totalConnected > 1 ? 's' : ''} Connected'
                                : 'No Printers Connected',
                        style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                              color: hasConnectedKotPrinters ? Colors.green : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          AppText(
                            text: _checkingPrinters.isNotEmpty
                                ? 'Verifying connections...'
                                : hasConnectedKotPrinters
                                    ? (isBluetoothConnectedInKot && connectedPrinters.isEmpty
                                        ? 'Bluetooth'
                                        : isBluetoothConnectedInKot
                                            ? 'Network & Bluetooth'
                                            : 'Network')
                                    : 'Disconnected',
                            style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Disconnect button when connected, refresh when not
                if (hasConnectedKotPrinters)
                  IconButton(
                    onPressed: _disconnectDevice,
                    icon: const Icon(Icons.link_off, color: Colors.red),
                    tooltip: 'Disconnect',
                  )
                else
                  IconButton(
                    onPressed: _checkingPrinters.isEmpty ? _checkAllPrinterConnections : null,
                    icon: Icon(
                      Icons.refresh,
                      color: _checkingPrinters.isEmpty
                          ? AppColors.primaryBlueColor
                          : Colors.grey,
                    ),
                    tooltip: 'Refresh Status',
                  ),
              ],
            ),
            if (hasConnectedKotPrinters) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (isBluetoothConnectedInKot)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bluetooth_connected, color: Colors.blue.shade700, size: 14),
                          const SizedBox(width: 6),
                          AppText(
                            text: _selectedDevice?.name ?? 'Bluetooth Connected',
                            style: appTextStyle(12, FontWeight.w500, Colors.blue.shade700),
                          ),
                        ],
                      ),
                    ),
                  ...connectedPrinters.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle, color: Colors.green.shade700, size: 14),
                          const SizedBox(width: 6),
                          AppText(
                            text: entry.value,
                            style: appTextStyle(12, FontWeight.w500, Colors.green.shade700),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildScanSection(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: 'Scan for Printers',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 12),

          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    color: Colors.red.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppText(
                      text: _errorMessage!,
                      style: appTextStyle(
                        13,
                        FontWeight.w400,
                        Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _isScanning ? _stopScan : _startScan,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _isScanning
                          ? Colors.red.shade400
                          : AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isScanning)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          else
                            const Icon(
                              Icons.bluetooth_searching,
                              color: Colors.white,
                              size: 20,
                            ),
                          const SizedBox(width: 8),
                          AppText(
                            text: _isScanning ? 'Stop Scanning' : 'Start Scan',
                            style: appTextStyle(
                              15,
                              FontWeight.w600,
                              Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoveredPrinters(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: 'Discovered Printers',
                style: appTextStyle(
                  16,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              if (_devices.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _showAllDevices = !_showAllDevices),
                  child: AppText(
                    text: _showAllDevices ? 'Show printers only' : 'Show all (${_devices.length})',
                    style: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          Builder(
            builder: (context) {
              final visibleDevices = _showAllDevices
                  ? _devices
                  : _devices.where((d) => _isLikelyPrinter(d.name)).toList();
              final hiddenCount = _devices.length - visibleDevices.length;

              if (_devices.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.bluetooth_disabled, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        AppText(
                          text: 'No printers found',
                          style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
                        ),
                        AppText(
                          text: 'Tap "Start Scan" to search',
                          style: appTextStyle(12, FontWeight.w400, AppColors.hintTextColor),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (visibleDevices.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.print_disabled, size: 36, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        AppText(
                          text: 'No printers detected',
                          style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () => setState(() => _showAllDevices = true),
                          child: AppText(
                            text: 'Show all $hiddenCount Bluetooth devices',
                            style: appTextStyle(12, FontWeight.w500, AppColors.primaryBlueColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visibleDevices.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final device = visibleDevices[index];
                      final isSelected = _selectedDevice?.address == device.address;
                      final isThisConnecting = _isConnecting && isSelected;
                      final isLikelyPrinter = _isLikelyPrinter(device.name);

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryBlueColor.withOpacity(0.1)
                                : isLikelyPrinter
                                    ? Colors.green.shade50
                                    : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            isLikelyPrinter ? Icons.print : Icons.bluetooth,
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : isLikelyPrinter
                                    ? Colors.green
                                    : AppColors.mediumGrey,
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: AppText(
                                text: device.name ?? 'Unknown Device',
                                style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                              ),
                            ),
                            if (isLikelyPrinter)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  text: 'Printer',
                                  style: appTextStyle(10, FontWeight.w500, Colors.green.shade700),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  text: 'Other',
                                  style: appTextStyle(10, FontWeight.w500, Colors.orange.shade700),
                                ),
                              ),
                          ],
                        ),
                        subtitle: AppText(
                          text: device.address ?? '',
                          style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                        ),
                        trailing: isThisConnecting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : isSelected && _printService.isConnected
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : Icon(Icons.bluetooth, color: AppColors.primaryBlueColor),
                        onTap: _isConnecting ? null : () => _connectDevice(device),
                      );
                    },
                  ),
                  if (!_showAllDevices && hiddenCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: GestureDetector(
                        onTap: () => setState(() => _showAllDevices = true),
                        child: Center(
                          child: AppText(
                            text: '$hiddenCount other Bluetooth device${hiddenCount == 1 ? '' : 's'} hidden — tap to show all',
                            style: appTextStyle(12, FontWeight.w500, AppColors.primaryBlueColor),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: 'Printer Settings',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 16),

          // Paper Size
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: 'Paper Size',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
              DropdownButton<PrinterPaperSize>(
                value: _paperSize,
                underline: const SizedBox(),
                items: PrinterPaperSize.values.map((size) {
                  return DropdownMenuItem(value: size, child: Text(size.value));
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _paperSize = value);
                  }
                },
              ),
            ],
          ),

          const Divider(height: 24),

          // Auto Cut
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: 'Auto Cut Paper',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
              Switch(
                value: _autoCut,
                activeColor: AppColors.primaryBlueColor,
                onChanged: (value) {
                  setState(() => _autoCut = value);
                },
              ),
            ],
          ),

          const Divider(height: 24),

          // Print Density
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    text: 'Print Density',
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  AppText(
                    text: '$_printDensity',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Slider(
                value: _printDensity.toDouble(),
                min: 1,
                max: 8,
                divisions: 7,
                activeColor: AppColors.primaryBlueColor,
                onChanged: (value) {
                  setState(() => _printDensity = value.toInt());
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    text: 'Light',
                    style: appTextStyle(
                      11,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),
                  AppText(
                    text: 'Dark',
                    style: appTextStyle(
                      11,
                      FontWeight.w400,
                      AppColors.mediumGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection(double width, double height) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: 'Test Printer',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _printTestPage,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.print, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    AppText(
                      text: 'Print Test Page',
                      style: appTextStyle(15, FontWeight.w600, Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
