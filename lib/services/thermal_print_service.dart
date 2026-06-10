import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'package:barcode/barcode.dart' as bc;
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:qr/qr.dart' as qr;
import '../model/receipt_template/receipt_template.dart';
import '../utils/secure_storage.dart';

/// Bluetooth device model for compatibility
class BluetoothDeviceInfo {
  final String? name;
  final String? address;

  BluetoothDeviceInfo({this.name, this.address});

  factory BluetoothDeviceInfo.fromBluetooth(BluetoothInfo info) {
    return BluetoothDeviceInfo(name: info.name, address: info.macAdress);
  }
}

/// Preview model for thermal receipt rendering
class ThermalReceiptPreview {
  final String bodyText;
  final String grandTotalText; // Separate for larger display
  final String footerText;
  final ReceiptPaperSize paperSize;
  final bool showLogo;
  final String? logoPath;
  final bool showBarcode;
  final String? barcodeData;
  final bool showQrCode;
  final String? qrCodeData;

  ThermalReceiptPreview({
    required this.bodyText,
    required this.grandTotalText,
    required this.footerText,
    required this.paperSize,
    required this.showLogo,
    this.logoPath,
    required this.showBarcode,
    this.barcodeData,
    required this.showQrCode,
    this.qrCodeData,
  });
}

/// Service for managing thermal printer connections and printing
class ThermalPrintService {
  static final ThermalPrintService _instance = ThermalPrintService._internal();
  factory ThermalPrintService() => _instance;
  ThermalPrintService._internal();

  BluetoothDeviceInfo? _connectedDevice;
  PrinterStatus _status = PrinterStatus.disconnected;
  bool _isConnected = false;

  final List<BluetoothDeviceInfo> _discoveredDevices = [];

  // Callbacks
  Function(PrinterStatus)? onStatusChanged;
  Function(List<BluetoothDeviceInfo>)? onDevicesFound;

  /// Get current printer status
  PrinterStatus get status => _status;

  /// Get connected device
  BluetoothDeviceInfo? get connectedDevice => _connectedDevice;

  /// Get discovered devices
  List<BluetoothDeviceInfo> get discoveredDevices => _discoveredDevices;

  /// Check if connected
  bool get isConnected => _isConnected;

  /// Initialize the service
  Future<void> init() async {
    // Check initial connection state
    _isConnected = await PrintBluetoothThermal.connectionStatus;
    if (_isConnected) {
      _updateStatus(PrinterStatus.connected);
    }
  }

  /// Check if Bluetooth is available
  Future<bool> isBluetoothAvailable() async {
    return await PrintBluetoothThermal.bluetoothEnabled;
  }

  /// Check if Bluetooth is enabled
  Future<bool> isBluetoothOn() async {
    return await PrintBluetoothThermal.bluetoothEnabled;
  }

  /// Start scanning for Bluetooth devices (paired devices)
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    log('ThermalPrintService: Starting Bluetooth scan...');
    _discoveredDevices.clear();

    try {
      // Get paired Bluetooth devices
      final List<BluetoothInfo> devices =
          await PrintBluetoothThermal.pairedBluetooths;

      _discoveredDevices.clear();
      for (var device in devices) {
        _discoveredDevices.add(BluetoothDeviceInfo.fromBluetooth(device));
      }

      onDevicesFound?.call(_discoveredDevices);
      log('ThermalPrintService: Found ${devices.length} paired devices');
    } catch (e) {
      log('ThermalPrintService: Scan error - $e');
    }
  }

  /// Stop scanning (not needed for print_bluetooth_thermal as it gets paired devices)
  Future<void> stopScan() async {
    log('ThermalPrintService: Stopping scan');
    // No active scan to stop with print_bluetooth_thermal
  }

  /// Connect to a device
  Future<PrintResult> connect(BluetoothDeviceInfo device) async {
    try {
      log('ThermalPrintService: Connecting to ${device.name}...');
      _updateStatus(PrinterStatus.unknown);

      if (device.address == null) {
        return PrintResult.error('Device address is null');
      }

      // Connect to the printer
      final bool connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.address!,
      );

      if (connected) {
        _isConnected = true;
        _connectedDevice = device;
        _updateStatus(PrinterStatus.connected);
        log('ThermalPrintService: Connected to ${device.name}');
        return PrintResult.success('Connected to ${device.name}');
      } else {
        _updateStatus(PrinterStatus.error);
        return PrintResult.error(
          'Connection failed. Please ensure the printer is paired and turned on.',
        );
      }
    } catch (e) {
      log('ThermalPrintService: Connection failed - $e');
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Failed to connect: $e');
    }
  }

  /// Disconnect from current device
  Future<void> disconnect() async {
    log('ThermalPrintService: Disconnecting...');
    await PrintBluetoothThermal.disconnect;
    _connectedDevice = null;
    _isConnected = false;
    _updateStatus(PrinterStatus.disconnected);
  }

  /// Print receipt using template
  Future<PrintResult> printReceipt({
    required ReceiptData receiptData,
    required ReceiptTemplateModel template,
  }) async {
    if (!_isConnected) {
      return PrintResult.error('No printer connected');
    }

    try {
      _updateStatus(PrinterStatus.printing);

      // Generate ESC/POS commands
      final commands = await _generateEscPosCommands(receiptData, template);

      final bool result = await PrintBluetoothThermal.writeBytes(commands);

      _updateStatus(PrinterStatus.connected);
      if (result) {
        log('ThermalPrintService: Print successful');
        return PrintResult.success('Receipt printed successfully');
      } else {
        return PrintResult.error('Print failed');
      }
    } catch (e) {
      log('ThermalPrintService: Print error - $e');
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Print error: $e');
    }
  }

  /// Print KOT via Bluetooth (uses the same KOT ESC/POS format)
  Future<PrintResult> printKotBluetooth(
    Map<String, dynamic> kotData, {
    bool is80mm = true,
  }) async {
    if (!_isConnected) {
      return PrintResult.error('No Bluetooth printer connected');
    }
    try {
      _updateStatus(PrinterStatus.printing);
      final commands = _generateKotEscPosCommands(kotData, is80mm: is80mm);
      final bool result = await PrintBluetoothThermal.writeBytes(commands);
      _updateStatus(PrinterStatus.connected);
      if (result) {
        log('ThermalPrintService: KOT Bluetooth print successful');
        return PrintResult.success('KOT printed via Bluetooth');
      } else {
        return PrintResult.error('KOT Bluetooth print failed');
      }
    } catch (e) {
      log('ThermalPrintService: KOT Bluetooth print error - $e');
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('KOT Bluetooth print error: $e');
    }
  }

 /// Print receipt to a network/IP thermal printer via TCP socket
Future<PrintResult> printReceiptToIP({
  required String ip,
  required int port,
  required ReceiptData receiptData,
  required ReceiptTemplateModel template,
}) async {
  try {
    log('ThermalPrintService: Connecting to IP printer at $ip:$port...');

    final socket = await Socket.connect(
      ip,
      port,
      timeout: const Duration(seconds: 10),
    );

    log('ThermalPrintService: Connected to $ip:$port');

    final commands = await _generateEscPosCommands(receiptData, template);
    log('ThermalPrintService: Generated ${commands.length} bytes');

    socket.add(commands);
    await socket.flush();

    await socket.close();
    socket.destroy();
    log('ThermalPrintService: Print sent successfully to $ip:$port');

    return PrintResult.success('Successfully printed to $ip:$port');

  } on SocketException catch (e) {
    final msg = 'Socket error: ${e.message}';
    log('ThermalPrintService: $msg');
    return PrintResult.error(msg);

  } on TimeoutException {
    final msg = 'Timeout - $ip:$port not responding';
    log('ThermalPrintService: $msg');
    return PrintResult.error(msg);

  } catch (e) {
    final msg = 'Print error: $e';
    log('ThermalPrintService: $msg');
    return PrintResult.error(msg);
  }
}

  /// Smart print: tries Bluetooth first, falls back to saved IP printer for retail
  Future<PrintResult> printReceiptSmart({
    required ReceiptData receiptData,
    required ReceiptTemplateModel template,
  }) async {
    // Try Bluetooth first
    if (_isConnected) {
      return printReceipt(receiptData: receiptData, template: template);
    }

    // Fallback to saved IP printer
    final ipConfig = await SecureStorage.getRetailIpPrinter();
    if (ipConfig != null) {
      final ip = ipConfig['ip']!;
      final port = int.tryParse(ipConfig['port'] ?? '9100') ?? 9100;
      log('ThermalPrintService: No Bluetooth, trying IP printer $ip:$port');
      return printReceiptToIP(
        ip: ip,
        port: port,
        receiptData: receiptData,
        template: template,
      );
    }

    return PrintResult.error('No printer connected. Configure Bluetooth or IP printer.');
  }

  /// Check if any printer is available (Bluetooth connected or IP configured)
  Future<bool> hasAnyPrinterAvailable() async {
    if (_isConnected) return true;
    final ipConfig = await SecureStorage.getRetailIpPrinter();
    return ipConfig != null;
  }

  /// Generate ESC/POS commands for receipt
  Future<List<int>> _generateEscPosCommands(
    ReceiptData data,
    ReceiptTemplateModel template,
  ) async {
    final List<int> bytes = [];
    final header = template.header;
    final footer = template.footer;
    final itemConfig = template.itemConfig;
    final is80mm = template.paperSize == ReceiptPaperSize.mm80;
    final lineWidth = is80mm ? 48 : 32;
    final divider = '=' * lineWidth;
    final lightDivider = '-' * lineWidth;

    // Initialize printer
    bytes.addAll([0x1B, 0x40]); // ESC @ - Initialize printer

    // ============ HEADER ============

    // Print Logo first (if enabled and available)
    if (template.showLogo &&
        data.logoPath != null &&
        data.logoPath!.isNotEmpty) {
      log('ThermalPrintService: showLogo=${template.showLogo}, logoPath=${data.logoPath}');
      final logoBytes = await _generateLogoBytes(data.logoPath!, is80mm);
      if (logoBytes.isNotEmpty) {
        log('ThermalPrintService: Logo bytes generated: ${logoBytes.length}');
        bytes.addAll(logoBytes);
        // Add small spacing after logo
        bytes.addAll(_newLine());
      } else {
        log('ThermalPrintService: Logo bytes empty, skipping logo');
      }
    } else {
      log('ThermalPrintService: Logo skipped - showLogo=${template.showLogo}, logoPath=${data.logoPath}');
    }

    // Set default line spacing for text
    bytes.addAll([0x1B, 0x32]); // ESC 2 - Default line spacing

    // Store Name (centered, bold, large)
    if (header.showStoreName && data.storeName != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(_doubleSize());
      bytes.addAll(_textToBytes(data.storeName!.toUpperCase()));
      bytes.addAll(_newLine());
      bytes.addAll(_normalSize());
      bytes.addAll(_boldOff());
    }

    // GST Number (after store name)
    if (header.showGstNumber && data.gstNumber != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes('GSTIN: ${data.gstNumber}'));
      bytes.addAll(_newLine());
    }

    // Store Address
    if (header.showStoreAddress && data.storeAddress != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(data.storeAddress!));
      bytes.addAll(_newLine());
    }

    // Store Phone
    if (header.showStorePhone && data.storePhone != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes('Tel: ${data.storePhone}'));
      bytes.addAll(_newLine());
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // TAX INVOICE
    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('TAX INVOICE'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // Invoice Details (formatted with label on left, value on right)
    bytes.addAll(_leftText());
    if (header.showInvoiceNumber) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine('Bill No:', data.invoiceNumber, lineWidth),
        ),
      );
      bytes.addAll(_newLine());
    }

    if (header.showDateTime) {
      bytes.addAll(
        _textToBytes(_formatTotalLine('Date:', data.formattedDate, lineWidth)),
      );
      bytes.addAll(_newLine());
    }

    if (header.showCustomerName) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine('Customer:', data.customerDisplayName, lineWidth),
        ),
      );
      bytes.addAll(_newLine());
    }

    if (header.showCashierName && data.cashierName != null) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine('Cashier:', data.cashierName!, lineWidth),
        ),
      );
      bytes.addAll(_newLine());
    }

    if (data.orderType != null && data.orderType!.isNotEmpty) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine('Order Type:', data.orderType!, lineWidth),
        ),
      );
      bytes.addAll(_newLine());
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    // ============ ITEMS ============

    bytes.addAll(_leftText());
    bytes.addAll(_boldOn());
    final showHsn = itemConfig.showHsn;
    final showMrp = itemConfig.showMrp;
    final showRate = itemConfig.showRate;
    final showAmt = itemConfig.showAmount;

    // Items Header based on paper size
    if (is80mm) {
      bytes.addAll(
        _textToBytes(_buildItemHeader80(showHsn, showMrp, showRate, showAmt)),
      );
    } else {
      bytes.addAll(
        _textToBytes(_buildItemHeader58(showHsn, showMrp, showRate, showAmt)),
      );
    }
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());

    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // Item Rows
    bytes.addAll(_leftText());
    for (final item in data.items) {
      final maxLen = itemConfig.maxItemNameLength;
      final name = itemConfig.abbreviateItemName && item.name.length > maxLen
          ? '${item.name.substring(0, maxLen - 2)}..'
          : item.name;

      // Column-wise single line format with HSN on second line if enabled
      List<String> itemLines;
      if (is80mm) {
        itemLines = _buildItemRow80(
          itemName: name,
          hsn: item.hsnCode,
          qty: '${item.quantity}',
          mrp: item.mrp.toStringAsFixed(0),
          rate: item.rate.toStringAsFixed(0),
          amt: item.amount.toStringAsFixed(0),
          showHsn: showHsn,
          showMrp: showMrp,
          showRate: showRate,
          showAmt: showAmt,
        );
      } else {
        itemLines = _buildItemRow58(
          itemName: name,
          hsn: item.hsnCode,
          qty: '${item.quantity}',
          mrp: item.mrp.toStringAsFixed(0),
          rate: item.rate.toStringAsFixed(0),
          amt: item.amount.toStringAsFixed(0),
          showHsn: showHsn,
          showMrp: showMrp,
          showRate: showRate,
          showAmt: showAmt,
        );
      }

      // Add all lines for this item
      for (final line in itemLines) {
        bytes.addAll(_textToBytes(line));
        bytes.addAll(_newLine());
      }

      // Print serial numbers below the item (if available)
      if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
        for (int i = 0; i < item.serialNumbers!.length; i++) {
          bytes.addAll(_textToBytes('  S/N ${i + 1}: ${item.serialNumbers![i]}'));
          bytes.addAll(_newLine());
        }
      }
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // ============ TOTALS ============
    bytes.addAll(_leftText());

    // Items count
    if (footer.showTotalItems) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine(
            'Total Items:',
            '${data.totalItemsCount}',
            lineWidth,
          ),
        ),
      );
      bytes.addAll(_newLine());
    }

    // Quantity count
    if (footer.showTotalQuantity) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine('Total Qty:', '${data.totalQuantity}', lineWidth),
        ),
      );
      bytes.addAll(_newLine());
    }

    // Gross Total (subtotal + discount)
    final grossTotal = data.subtotal + data.discountAmount;
    bytes.addAll(
      _textToBytes(
        _formatTotalLine(
          'Gross Total:',
          'Rs.${grossTotal.toStringAsFixed(2)}',
          lineWidth,
        ),
      ),
    );
    bytes.addAll(_newLine());

    // Total Value (Subtotal)
    if (footer.showSubtotal) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine(
            'Total Value:',
            'Rs.${data.subtotal.toStringAsFixed(2)}',
            lineWidth,
          ),
        ),
      );
      bytes.addAll(_newLine());
    }

    // Item Discount
    bytes.addAll(
      _textToBytes(
        _formatTotalLine(
          'Item Discount:',
          '-Rs.${data.discountAmount.toStringAsFixed(2)}',
          lineWidth,
        ),
      ),
    );
    bytes.addAll(_newLine());

    // Invoice Discount
    if (data.hasInvoiceDiscount) {
      bytes.addAll(
        _textToBytes(
          _formatTotalLine(
            'Invoice Disc (${data.invoiceDiscountPercent.toStringAsFixed(1)}%):',
            '-Rs.${data.invoiceDiscountAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        ),
      );
      bytes.addAll(_newLine());
    }

    // Tax breakdown
    if (template.showTaxBreakdown) {
      // Tax Amount
      bytes.addAll(
        _textToBytes(
          _formatTotalLine(
            'Tax Amount:',
            'Rs.${data.taxAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        ),
      );
      bytes.addAll(_newLine());

      // Show CGST and SGST only when taxType is GST
      if (data.taxType?.toUpperCase() == 'GST') {
        // CGST
        bytes.addAll(
          _textToBytes(
            _formatTotalLine(
              'CGST:',
              'Rs.${data.cgstAmount.toStringAsFixed(2)}',
              lineWidth,
            ),
          ),
        );
        bytes.addAll(_newLine());

        // SGST
        bytes.addAll(
          _textToBytes(
            _formatTotalLine(
              'SGST:',
              'Rs.${data.sgstAmount.toStringAsFixed(2)}',
              lineWidth,
            ),
          ),
        );
        bytes.addAll(_newLine());
      }

      // Show IGST only when taxType is IGST
      if (data.taxType?.toUpperCase() == 'IGST') {
        bytes.addAll(
          _textToBytes(
            _formatTotalLine(
              'IGST:',
              'Rs.${data.igstAmount.toStringAsFixed(2)}',
              lineWidth,
            ),
          ),
        );
        bytes.addAll(_newLine());
      }
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    // Grand Total - bold only (no size increase to prevent wrapping)
    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(
      _textToBytes('GRAND TOTAL: Rs.${data.total.toStringAsFixed(2)}'),
    );
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());

    // Amount in Words
    if (template.showAmountInWords) {
      bytes.addAll(_leftText());
      bytes.addAll(_textToBytes('Amt: ${_numberToWords(data.total)}'));
      bytes.addAll(_newLine());
    }

    // Savings
    if (template.showSavings && data.hasSavings) {
      bytes.addAll(_newLine());
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(
        _textToBytes(
          '*** You Saved Rs.${data.totalSavings.toStringAsFixed(2)}! ***',
        ),
      );
      bytes.addAll(_newLine());
      bytes.addAll(_boldOff());
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // Payment Method
    bytes.addAll(_leftText());
    if (footer.showPaymentMethod) {
      bytes.addAll(_textToBytes('Payment: ${data.paymentMethod}'));
      bytes.addAll(_newLine());

      // Split payment details
      if (data.paymentMethod == 'Split Payment' && data.splitPayments != null) {
        for (final payment in data.splitPayments!) {
          bytes.addAll(
            _textToBytes(
              '  ${payment.method}: Rs.${payment.amount.toStringAsFixed(2)}',
            ),
          );
          bytes.addAll(_newLine());
        }
      }

      // Cash received and balance (for cash payments)
      if (template.showCashReceived && data.amountReceived != null && data.amountReceived! > 0) {
        bytes.addAll(
          _textToBytes(
            _formatTotalLine(
              'Cash Received:',
              'Rs.${data.amountReceived!.toStringAsFixed(2)}',
              lineWidth,
            ),
          ),
        );
        bytes.addAll(_newLine());
      }
      if (template.showBalanceGiven && data.changeAmount != null && data.changeAmount! > 0) {
        bytes.addAll(
          _textToBytes(
            _formatTotalLine(
              'Balance Given:',
              'Rs.${data.changeAmount!.toStringAsFixed(2)}',
              lineWidth,
            ),
          ),
        );
        bytes.addAll(_newLine());
      }
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    // Barcode - as image (more compatible)
    if (template.showBarcode &&
        data.barcodeData != null &&
        data.barcodeData!.isNotEmpty) {
      bytes.addAll(_newLine());
      final barcodeImageBytes = _generateBarcodeImage(
        data.barcodeData!,
        is80mm,
      );
      if (barcodeImageBytes.isNotEmpty) {
        bytes.addAll(barcodeImageBytes);
        bytes.addAll(_newLine());
      }
    }

    // QR Code - as image (more compatible)
    if (template.showQrCode &&
        data.qrCodeData != null &&
        data.qrCodeData!.isNotEmpty) {
      bytes.addAll(_newLine());
      final qrImageBytes = _generateQrCodeImage(data.qrCodeData!, is80mm);
      if (qrImageBytes.isNotEmpty) {
        bytes.addAll(qrImageBytes);
        bytes.addAll(_newLine());
        bytes.addAll(_centerText());
        bytes.addAll(_textToBytes('Scan for UPI Payment'));
        bytes.addAll(_newLine());
      }
    }

    // ============ FOOTER ============

    // Return Policy - only show if text is not empty
    if (footer.showReturnPolicy &&
        footer.returnPolicyText != null &&
        footer.returnPolicyText!.trim().isNotEmpty) {
      bytes.addAll(_newLine());
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes('RETURN POLICY:'));
      bytes.addAll(_boldOff());
      bytes.addAll(_newLine());
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(footer.returnPolicyText!.trim()));
      bytes.addAll(_newLine());
    }

    // Thank you message - only show if text is not empty
    if (footer.showThankYouMessage &&
        footer.thankYouMessage != null &&
        footer.thankYouMessage!.trim().isNotEmpty) {
      bytes.addAll(_newLine());
      final msgLines = footer.thankYouMessage!.trim().split('\n');
      for (final msg in msgLines) {
        if (msg.trim().isNotEmpty) {
          bytes.addAll(_centerText());
          bytes.addAll(_textToBytes(msg.trim()));
          bytes.addAll(_newLine());
        }
      }
    }

    // Custom message - only show if text is not empty
    if (footer.customMessage != null &&
        footer.customMessage!.trim().isNotEmpty) {
      bytes.addAll(_newLine());
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(footer.customMessage!.trim()));
      bytes.addAll(_newLine());
    }

    // Feed and cut - simplified to avoid printer stuck
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    // Partial cut (safer for most printers)
    bytes.addAll([0x1D, 0x56, 0x01]);

    return bytes;
  }

  /// Generate preview text that mirrors thermal output
  ThermalReceiptPreview generatePreview({
    required ReceiptData receiptData,
    required ReceiptTemplateModel template,
  }) {
    final List<String> bodyLines = [];
    final List<String> footerLines = [];
    final header = template.header;
    final footer = template.footer;
    final itemConfig = template.itemConfig;
    final is80mm = template.paperSize == ReceiptPaperSize.mm80;
    final lineWidth = is80mm ? 48 : 32;
    final divider = '=' * lineWidth;
    final lightDivider = '-' * lineWidth;

    // ============ HEADER ============

    // Store Name (centered, bold, large)
    if (header.showStoreName && receiptData.storeName != null) {
      bodyLines.add(
        _centerLine(receiptData.storeName!.toUpperCase(), lineWidth),
      );
    }

    // GST Number (after store name)
    if (header.showGstNumber && receiptData.gstNumber != null) {
      bodyLines.add(_centerLine('GSTIN: ${receiptData.gstNumber}', lineWidth));
    }

    // Store Address
    if (header.showStoreAddress && receiptData.storeAddress != null) {
      bodyLines.add(_centerLine(receiptData.storeAddress!, lineWidth));
    }

    // Store Phone
    if (header.showStorePhone && receiptData.storePhone != null) {
      bodyLines.add(_centerLine('Tel: ${receiptData.storePhone}', lineWidth));
    }

    // Divider
    bodyLines.add(lightDivider);

    // TAX INVOICE
    bodyLines.add(_centerLine('TAX INVOICE', lineWidth));

    // Divider
    bodyLines.add(lightDivider);

    // Invoice Details
    if (header.showInvoiceNumber) {
      bodyLines.add(
        _formatTotalLine('Bill No:', receiptData.invoiceNumber, lineWidth),
      );
    }

    if (header.showDateTime) {
      bodyLines.add(
        _formatTotalLine('Date:', receiptData.formattedDate, lineWidth),
      );
    }

    if (header.showCustomerName) {
      bodyLines.add(
        _formatTotalLine(
          'Customer:',
          receiptData.customerDisplayName,
          lineWidth,
        ),
      );
    }

    if (header.showCashierName && receiptData.cashierName != null) {
      bodyLines.add(
        _formatTotalLine('Cashier:', receiptData.cashierName!, lineWidth),
      );
    }

    if (receiptData.orderType != null && receiptData.orderType!.isNotEmpty) {
      bodyLines.add(
        _formatTotalLine('Order Type:', receiptData.orderType!, lineWidth),
      );
    }

    // Divider
    bodyLines.add(divider);

    // ============ ITEMS ============

    final showHsn = itemConfig.showHsn;
    final showMrp = itemConfig.showMrp;
    final showRate = itemConfig.showRate;
    final showAmt = itemConfig.showAmount;

    // Items Header based on paper size
    if (is80mm) {
      bodyLines.add(_buildItemHeader80(showHsn, showMrp, showRate, showAmt));
    } else {
      bodyLines.add(_buildItemHeader58(showHsn, showMrp, showRate, showAmt));
    }
    bodyLines.add(lightDivider);

    // Item Rows
    for (final item in receiptData.items) {
      final maxLen = itemConfig.maxItemNameLength;
      final name = itemConfig.abbreviateItemName && item.name.length > maxLen
          ? '${item.name.substring(0, maxLen - 2)}..'
          : item.name;

      List<String> itemLines;
      if (is80mm) {
        itemLines = _buildItemRow80(
          itemName: name,
          hsn: item.hsnCode,
          qty: '${item.quantity}',
          mrp: item.mrp.toStringAsFixed(0),
          rate: item.rate.toStringAsFixed(0),
          amt: item.amount.toStringAsFixed(0),
          showHsn: showHsn,
          showMrp: showMrp,
          showRate: showRate,
          showAmt: showAmt,
        );
      } else {
        itemLines = _buildItemRow58(
          itemName: name,
          hsn: item.hsnCode,
          qty: '${item.quantity}',
          mrp: item.mrp.toStringAsFixed(0),
          rate: item.rate.toStringAsFixed(0),
          amt: item.amount.toStringAsFixed(0),
          showHsn: showHsn,
          showMrp: showMrp,
          showRate: showRate,
          showAmt: showAmt,
        );
      }

      // Add all lines for this item
      bodyLines.addAll(itemLines);

      // Add serial numbers below the item (if available)
      if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
        for (int i = 0; i < item.serialNumbers!.length; i++) {
          bodyLines.add('  S/N ${i + 1}: ${item.serialNumbers![i]}');
        }
      }
    }

    // Divider
    bodyLines.add(lightDivider);

    // ============ TOTALS ============

    // Items count
    if (footer.showTotalItems) {
      bodyLines.add(
        _formatTotalLine(
          'Total Items:',
          '${receiptData.totalItemsCount}',
          lineWidth,
        ),
      );
    }

    // Quantity count
    if (footer.showTotalQuantity) {
      bodyLines.add(
        _formatTotalLine(
          'Total Qty:',
          '${receiptData.totalQuantity}',
          lineWidth,
        ),
      );
    }

    // MRP Total
    if (template.showMrp && receiptData.totalMrp > 0) {
      bodyLines.add(
        _formatTotalLine(
          'Total MRP:',
          'Rs.${receiptData.totalMrp.toStringAsFixed(2)}',
          lineWidth,
        ),
      );
    }

    // Subtotal
    if (footer.showSubtotal) {
      bodyLines.add(
        _formatTotalLine(
          'Subtotal:',
          'Rs.${receiptData.subtotal.toStringAsFixed(2)}',
          lineWidth,
        ),
      );
    }

    // Item Discount
    if (receiptData.hasDiscount) {
      bodyLines.add(
        _formatTotalLine(
          'Item Discount:',
          '-Rs.${receiptData.discountAmount.toStringAsFixed(2)}',
          lineWidth,
        ),
      );
    }

    // Invoice Discount
    if (receiptData.hasInvoiceDiscount) {
      bodyLines.add(
        _formatTotalLine(
          'Invoice Disc (${receiptData.invoiceDiscountPercent.toStringAsFixed(1)}%):',
          '-Rs.${receiptData.invoiceDiscountAmount.toStringAsFixed(2)}',
          lineWidth,
        ),
      );
    }

    // Tax breakdown
    if (template.showTaxBreakdown) {
      if (receiptData.taxType == 'GST') {
        bodyLines.add(
          _formatTotalLine(
            'CGST:',
            'Rs.${receiptData.cgstAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
        bodyLines.add(
          _formatTotalLine(
            'SGST:',
            'Rs.${receiptData.sgstAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
      } else if (receiptData.taxType == 'IGST') {
        bodyLines.add(
          _formatTotalLine(
            'IGST:',
            'Rs.${receiptData.igstAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
      } else {
        bodyLines.add(
          _formatTotalLine(
            'Tax:',
            'Rs.${receiptData.taxAmount.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
      }
    }

    // Divider
    bodyLines.add(divider);

    // Grand Total - stored separately for larger display
    final grandTotal =
        'GRAND TOTAL: Rs.${receiptData.total.toStringAsFixed(2)}';

    // Amount in Words
    if (template.showAmountInWords) {
      bodyLines.add('Amt: ${_numberToWords(receiptData.total)}');
    }

    // Savings (added after grand total in body for now, will be shown after grand total widget)
    final savingsLines = <String>[];
    if (template.showSavings && receiptData.hasSavings) {
      savingsLines.add('');
      savingsLines.add(
        _centerLine(
          '*** You Saved Rs.${receiptData.totalSavings.toStringAsFixed(2)}! ***',
          lineWidth,
        ),
      );
    }

    // Divider
    bodyLines.add(lightDivider);

    // Payment Method
    if (footer.showPaymentMethod) {
      bodyLines.add('Payment: ${receiptData.paymentMethod}');

      // Split payment details
      if (receiptData.paymentMethod == 'Split Payment' &&
          receiptData.splitPayments != null) {
        for (final payment in receiptData.splitPayments!) {
          bodyLines.add(
            '  ${payment.method}: Rs.${payment.amount.toStringAsFixed(2)}',
          );
        }
      }

      // Cash received and balance (for cash payments)
      if (template.showCashReceived &&
          receiptData.amountReceived != null &&
          receiptData.amountReceived! > 0) {
        bodyLines.add(
          _formatTotalLine(
            'Cash Received:',
            'Rs.${receiptData.amountReceived!.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
      }
      if (template.showBalanceGiven &&
          receiptData.changeAmount != null && receiptData.changeAmount! > 0) {
        bodyLines.add(
          _formatTotalLine(
            'Balance Given:',
            'Rs.${receiptData.changeAmount!.toStringAsFixed(2)}',
            lineWidth,
          ),
        );
      }
    }

    // Divider
    bodyLines.add(divider);

    // ============ FOOTER ============

    // Return Policy - only show if text is not empty
    if (footer.showReturnPolicy &&
        footer.returnPolicyText != null &&
        footer.returnPolicyText!.trim().isNotEmpty) {
      footerLines.add('');
      footerLines.add(_centerLine('RETURN POLICY:', lineWidth));
      footerLines.add(_centerLine(footer.returnPolicyText!.trim(), lineWidth));
    }

    // Thank you message - only show if text is not empty
    if (footer.showThankYouMessage &&
        footer.thankYouMessage != null &&
        footer.thankYouMessage!.trim().isNotEmpty) {
      footerLines.add('');
      final msgLines = footer.thankYouMessage!.trim().split('\n');
      for (final msg in msgLines) {
        if (msg.trim().isNotEmpty) {
          footerLines.add(_centerLine(msg.trim(), lineWidth));
        }
      }
    }

    // Custom message - only show if text is not empty
    if (footer.customMessage != null &&
        footer.customMessage!.trim().isNotEmpty) {
      footerLines.add('');
      footerLines.add(_centerLine(footer.customMessage!.trim(), lineWidth));
    }

    // Feed lines for paper cut
    footerLines.add('');
    footerLines.add('');
    footerLines.add('');

    return ThermalReceiptPreview(
      bodyText: bodyLines.join('\n'),
      grandTotalText:
          grandTotal +
          (savingsLines.isNotEmpty ? '\n${savingsLines.join('\n')}' : ''),
      footerText: footerLines.join('\n'),
      paperSize: template.paperSize,
      showLogo:
          template.showLogo &&
          receiptData.logoPath != null &&
          receiptData.logoPath!.isNotEmpty,
      logoPath: receiptData.logoPath,
      showBarcode:
          template.showBarcode &&
          receiptData.barcodeData != null &&
          receiptData.barcodeData!.isNotEmpty,
      barcodeData: receiptData.barcodeData,
      showQrCode:
          template.showQrCode &&
          receiptData.qrCodeData != null &&
          receiptData.qrCodeData!.isNotEmpty,
      qrCodeData: receiptData.qrCodeData,
    );
  }

  // ESC/POS Helper methods
  List<int> _textToBytes(String text) => text.codeUnits;
  List<int> _newLine() => [0x0A]; // LF
  List<int> _centerText() => [0x1B, 0x61, 0x01]; // ESC a 1
  List<int> _leftText() => [0x1B, 0x61, 0x00]; // ESC a 0
  List<int> _boldOn() => [0x1B, 0x45, 0x01]; // ESC E 1
  List<int> _boldOff() => [0x1B, 0x45, 0x00]; // ESC E 0
  List<int> _doubleSize() => [0x1D, 0x21, 0x11]; // GS ! 0x11
  List<int> _normalSize() => [0x1D, 0x21, 0x00]; // GS ! 0
  List<int> _feedLines(int n) => [0x1B, 0x64, n]; // ESC d n
  List<int> _cutPaper() => [0x1D, 0x56, 0x00]; // GS V 0

  /// Format a 4-column line for 80mm paper (48 chars)
  String _padLine80(String col1, String col2, String col3, String col4) {
    const col1Width = 24; // ITEM
    const col2Width = 6; // QTY
    const col3Width = 8; // RATE
    const col4Width = 10; // AMT

    final c1 = col1.length > col1Width
        ? '${col1.substring(0, col1Width - 2)}..'
        : col1.padRight(col1Width);
    final c2 = col2.padLeft(col2Width);
    final c3 = col3.padLeft(col3Width);
    final c4 = col4.padLeft(col4Width);

    return '$c1$c2$c3$c4';
  }

  /// Format a 3-column line for 58mm paper (32 chars)
  String _padLine58(String col1, String col2, String col3) {
    const col1Width = 18; // ITEM
    const col2Width = 5; // QTY
    const col3Width = 9; // AMT

    final c1 = col1.length > col1Width
        ? '${col1.substring(0, col1Width - 2)}..'
        : col1.padRight(col1Width);
    final c2 = col2.padLeft(col2Width);
    final c3 = col3.padLeft(col3Width);

    return '$c1$c2$c3';
  }

  String _buildItemHeader80(
    bool showHsn,
    bool showMrp,
    bool showRate,
    bool showAmt,
  ) {
    // HSN is shown below item name, not as column header
    const totalWidth = 48;
    const qtyWidth = 4;
    const mrpWidth = 6;
    const rateWidth = 6;
    const amtWidth = 8;

    final used =
        qtyWidth +
        (showMrp ? mrpWidth : 0) +
        (showRate ? rateWidth : 0) +
        (showAmt ? amtWidth : 0);
    final itemWidth = totalWidth - used;

    final buffer = StringBuffer();
    buffer.write('ITEM'.padRight(itemWidth));
    buffer.write('QTY'.padLeft(qtyWidth));
    if (showMrp) buffer.write('MRP'.padLeft(mrpWidth));
    if (showRate) buffer.write('RATE'.padLeft(rateWidth));
    if (showAmt) buffer.write('AMT'.padLeft(amtWidth));

    return buffer.toString();
  }

  String _buildItemHeader58(
    bool showHsn,
    bool showMrp,
    bool showRate,
    bool showAmt,
  ) {
    // HSN is shown below item name, not as column header
    const totalWidth = 32;
    const qtyWidth = 4;
    const mrpWidth = 6;
    const rateWidth = 6;
    const amtWidth = 8;

    final used =
        qtyWidth +
        (showMrp ? mrpWidth : 0) +
        (showRate ? rateWidth : 0) +
        (showAmt ? amtWidth : 0);
    final itemWidth = totalWidth - used;

    final buffer = StringBuffer();
    buffer.write('ITEM'.padRight(itemWidth));
    buffer.write('QTY'.padLeft(qtyWidth));
    if (showMrp) buffer.write('MRP'.padLeft(mrpWidth));
    if (showRate) buffer.write('RATE'.padLeft(rateWidth));
    if (showAmt) buffer.write('AMT'.padLeft(amtWidth));

    return buffer.toString();
  }

  /// Build item row for 80mm paper
  /// Returns a list of lines - item name on first line(s), then data line, then HSN if enabled
  List<String> _buildItemRow80({
    required String itemName,
    String? hsn,
    required String qty,
    required String mrp,
    required String rate,
    required String amt,
    required bool showHsn,
    required bool showMrp,
    required bool showRate,
    required bool showAmt,
  }) {
    const totalWidth = 48;
    const qtyWidth = 4;
    const mrpWidth = 6;
    const rateWidth = 6;
    const amtWidth = 8;

    final used =
        qtyWidth +
        (showMrp ? mrpWidth : 0) +
        (showRate ? rateWidth : 0) +
        (showAmt ? amtWidth : 0);
    final itemWidth = totalWidth - used;

    final lines = <String>[];

    // Wrap item name into fixed-width lines (max 2 lines)
    var nameLines = _wrapText(itemName, itemWidth);

    // Limit to 2 lines - if more, truncate second line with ellipsis
    if (nameLines.length > 2) {
      final secondLine = nameLines[1];
      final truncated = secondLine.length > itemWidth - 3
          ? '${secondLine.substring(0, itemWidth - 3)}...'
          : '$secondLine...';
      nameLines = [nameLines[0], truncated];
    }

    if (nameLines.length == 1) {
      // Single line - show item + values on same line
      final buffer = StringBuffer();
      buffer.write(nameLines[0].padRight(itemWidth));
      buffer.write(qty.padLeft(qtyWidth));
      if (showMrp) buffer.write(mrp.padLeft(mrpWidth));
      if (showRate) buffer.write(rate.padLeft(rateWidth));
      if (showAmt) buffer.write(amt.padLeft(amtWidth));
      lines.add(buffer.toString());
    } else {
      // 2 lines - first line is name only, second line has remaining name + values
      lines.add(nameLines[0]);
      // Second name line + values
      final buffer = StringBuffer();
      buffer.write(nameLines[1].padRight(itemWidth));
      buffer.write(qty.padLeft(qtyWidth));
      if (showMrp) buffer.write(mrp.padLeft(mrpWidth));
      if (showRate) buffer.write(rate.padLeft(rateWidth));
      if (showAmt) buffer.write(amt.padLeft(amtWidth));
      lines.add(buffer.toString());
    }

    // Add HSN on next line if enabled and has value
    if (showHsn && hsn != null && hsn.isNotEmpty) {
      lines.add('  HSN: $hsn');
    }

    return lines;
  }

  /// Build item row for 58mm paper
  /// Returns a list of lines - item name on first line(s), then data line, then HSN if enabled
  List<String> _buildItemRow58({
    required String itemName,
    String? hsn,
    required String qty,
    required String mrp,
    required String rate,
    required String amt,
    required bool showHsn,
    required bool showMrp,
    required bool showRate,
    required bool showAmt,
  }) {
    const totalWidth = 32;
    const qtyWidth = 4;
    const mrpWidth = 6;
    const rateWidth = 6;
    const amtWidth = 8;

    final used =
        qtyWidth +
        (showMrp ? mrpWidth : 0) +
        (showRate ? rateWidth : 0) +
        (showAmt ? amtWidth : 0);
    final itemWidth = totalWidth - used;

    final lines = <String>[];

    // Wrap item name into fixed-width lines (max 2 lines)
    var nameLines = _wrapText(itemName, itemWidth);

    // Limit to 2 lines - if more, truncate second line with ellipsis
    if (nameLines.length > 2) {
      final secondLine = nameLines[1];
      final truncated = secondLine.length > itemWidth - 3
          ? '${secondLine.substring(0, itemWidth - 3)}...'
          : '$secondLine...';
      nameLines = [nameLines[0], truncated];
    }

    if (nameLines.length == 1) {
      // Single line - show item + values on same line
      final buffer = StringBuffer();
      buffer.write(nameLines[0].padRight(itemWidth));
      buffer.write(qty.padLeft(qtyWidth));
      if (showMrp) buffer.write(mrp.padLeft(mrpWidth));
      if (showRate) buffer.write(rate.padLeft(rateWidth));
      if (showAmt) buffer.write(amt.padLeft(amtWidth));
      lines.add(buffer.toString());
    } else {
      // 2 lines - first line is name only, second line has remaining name + values
      lines.add(nameLines[0]);
      // Second name line + values
      final buffer = StringBuffer();
      buffer.write(nameLines[1].padRight(itemWidth));
      buffer.write(qty.padLeft(qtyWidth));
      if (showMrp) buffer.write(mrp.padLeft(mrpWidth));
      if (showRate) buffer.write(rate.padLeft(rateWidth));
      if (showAmt) buffer.write(amt.padLeft(amtWidth));
      lines.add(buffer.toString());
    }

    // Add HSN on next line if enabled and has value
    if (showHsn && hsn != null && hsn.isNotEmpty) {
      lines.add('  HSN: $hsn');
    }

    return lines;
  }

  /// Pad column value - right-align numbers, truncate if needed
  String _padColumn(String value, int width) {
    if (value.isEmpty) return ''.padLeft(width);
    final trimmed = value.length > width ? value.substring(0, width) : value;
    return trimmed.padLeft(width);
  }

  String _padLeftOrEmpty(String value, int width, bool isHeader) {
    if (value.isEmpty) return ''.padLeft(width);
    final trimmed = value.length > width ? value.substring(0, width) : value;
    return isHeader ? trimmed.padLeft(width) : trimmed.padLeft(width);
  }

  /// Format label: value line
  String _formatTotalLine(String label, String value, int width) {
    final remaining = width - label.length;
    return '$label${value.padLeft(remaining)}';
  }

  /// Center text within width (for preview)
  String _centerLine(String text, int width) {
    if (text.length >= width) return text.substring(0, width);
    final padding = ((width - text.length) / 2).floor();
    return '${' ' * padding}$text';
  }

  /// Wrap text into multiple lines with fixed width
  /// Splits by words when possible, otherwise by character
  List<String> _wrapText(String text, int maxWidth) {
    if (text.length <= maxWidth) {
      return [text];
    }

    final lines = <String>[];
    final words = text.split(' ');
    var currentLine = StringBuffer();

    for (final word in words) {
      if (currentLine.isEmpty) {
        // First word on line
        if (word.length <= maxWidth) {
          currentLine.write(word);
        } else {
          // Word is longer than maxWidth, split by character
          var remaining = word;
          while (remaining.length > maxWidth) {
            lines.add(remaining.substring(0, maxWidth));
            remaining = remaining.substring(maxWidth);
          }
          if (remaining.isNotEmpty) {
            currentLine.write(remaining);
          }
        }
      } else {
        // Check if adding this word exceeds maxWidth
        if (currentLine.length + 1 + word.length <= maxWidth) {
          currentLine.write(' ');
          currentLine.write(word);
        } else {
          // Start new line
          lines.add(currentLine.toString());
          currentLine = StringBuffer();
          if (word.length <= maxWidth) {
            currentLine.write(word);
          } else {
            // Word is longer than maxWidth, split by character
            var remaining = word;
            while (remaining.length > maxWidth) {
              lines.add(remaining.substring(0, maxWidth));
              remaining = remaining.substring(maxWidth);
            }
            if (remaining.isNotEmpty) {
              currentLine.write(remaining);
            }
          }
        }
      }
    }

    // Add remaining text
    if (currentLine.isNotEmpty) {
      lines.add(currentLine.toString());
    }

    return lines.isEmpty ? [text] : lines;
  }

  /// Print test page
  Future<PrintResult> printTestPage() async {
    if (!_isConnected) {
      return PrintResult.error('No printer connected');
    }

    try {
      _updateStatus(PrinterStatus.printing);

      final List<int> bytes = [];

      // Initialize
      bytes.addAll([0x1B, 0x40]);

      // Title
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(_doubleSize());
      bytes.addAll(_textToBytes('PRINTER TEST'));
      bytes.addAll(_newLine());
      bytes.addAll(_normalSize());
      bytes.addAll(_boldOff());

      // Divider
      bytes.addAll(_textToBytes('================================'));
      bytes.addAll(_newLine());

      // Info
      bytes.addAll(_leftText());
      bytes.addAll(
        _textToBytes('Printer: ${_connectedDevice?.name ?? "Unknown"}'),
      );
      bytes.addAll(_newLine());
      bytes.addAll(
        _textToBytes('Date: ${DateTime.now().toString().substring(0, 19)}'),
      );
      bytes.addAll(_newLine());

      // Divider
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes('================================'));
      bytes.addAll(_newLine());

      // Message
      bytes.addAll(_textToBytes('If you can read this,'));
      bytes.addAll(_newLine());
      bytes.addAll(_textToBytes('your printer is working!'));
      bytes.addAll(_newLine());
      bytes.addAll(_newLine());
      bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes('BILLEX POS'));
      bytes.addAll(_newLine());
      bytes.addAll(_boldOff());

      // Feed and cut
      bytes.addAll(_feedLines(3));
      bytes.addAll(_cutPaper());

      final bool result = await PrintBluetoothThermal.writeBytes(bytes);

      _updateStatus(PrinterStatus.connected);
      if (result) {
        return PrintResult.success('Test page printed');
      } else {
        return PrintResult.error('Test print failed');
      }
    } catch (e) {
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Test print error: $e');
    }
  }

  void _updateStatus(PrinterStatus newStatus) {
    _status = newStatus;
    onStatusChanged?.call(newStatus);
  }

  /// Generate logo bytes for thermal printer
  /// Converts image to ESC/POS bitmap format
  Future<List<int>> _generateLogoBytes(String logoPath, bool is80mm) async {
    try {
      log('ThermalPrintService: Loading logo from: $logoPath');
      Uint8List? imageBytes;

      // Check if it's a URL or local path
      if (logoPath.startsWith('http://') || logoPath.startsWith('https://')) {
        // Download image from URL
        log('ThermalPrintService: Downloading logo from URL...');
        try {
          final uri = Uri.parse(logoPath);
          final response = await http.get(uri).timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              log('ThermalPrintService: Logo download timeout');
              throw TimeoutException('Logo download timeout');
            },
          );
          log('ThermalPrintService: HTTP response status: ${response.statusCode}');
          if (response.statusCode == 200) {
            imageBytes = response.bodyBytes;
            log('ThermalPrintService: Downloaded ${imageBytes.length} bytes');
          } else {
            log('ThermalPrintService: Failed to download logo - HTTP ${response.statusCode}');
          }
        } catch (e) {
          log('ThermalPrintService: HTTP error downloading logo: $e');
        }

        // Fallback: try loading from CachedNetworkImage disk cache (offline support)
        if (imageBytes == null || imageBytes.isEmpty) {
          try {
            log('ThermalPrintService: Trying cached logo...');
            final fileInfo = await DefaultCacheManager().getFileFromCache(logoPath);
            if (fileInfo != null) {
              imageBytes = await fileInfo.file.readAsBytes();
              log('ThermalPrintService: Loaded ${imageBytes.length} bytes from cache');
            }
          } catch (e) {
            log('ThermalPrintService: Cache fallback error: $e');
          }
        }
      } else if (logoPath.startsWith('assets/')) {
        // Load from assets
        log('ThermalPrintService: Loading logo from assets...');
        try {
          final ByteData data = await rootBundle.load(logoPath);
          imageBytes = data.buffer.asUint8List();
          log('ThermalPrintService: Loaded ${imageBytes.length} bytes from assets');
        } catch (e) {
          log('ThermalPrintService: Error loading from assets: $e');
        }
      } else {
        // Load from file path
        log('ThermalPrintService: Loading logo from file...');
        final file = File(logoPath);
        if (await file.exists()) {
          imageBytes = await file.readAsBytes();
          log('ThermalPrintService: Loaded ${imageBytes.length} bytes from file');
        } else {
          log('ThermalPrintService: File does not exist: $logoPath');
        }
      }

      if (imageBytes == null || imageBytes.isEmpty) {
        log('ThermalPrintService: Could not load logo from $logoPath');
        return [];
      }

      // Decode image
      log('ThermalPrintService: Decoding image (${imageBytes.length} bytes)...');
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        log('ThermalPrintService: Could not decode logo image - unsupported format or corrupted');
        return [];
      }
      log('ThermalPrintService: Image decoded: ${image.width}x${image.height}');

      // Resize image for thermal printer (max width based on paper size)
      final maxWidth = is80mm ? 384 : 256; // 80mm = 384 dots, 58mm = 256 dots
      final logoHeight = 80; // Fixed height for logo

      img.Image resizedImage;
      if (image.width > maxWidth || image.height > logoHeight) {
        // Calculate new dimensions maintaining aspect ratio
        double scale = (maxWidth / image.width).clamp(0.0, 1.0);
        if (image.height * scale > logoHeight) {
          scale = logoHeight / image.height;
        }
        final newWidth = (image.width * scale).round();
        final newHeight = (image.height * scale).round();
        log('ThermalPrintService: Resizing to ${newWidth}x${newHeight}');
        resizedImage = img.copyResize(
          image,
          width: newWidth,
          height: newHeight,
        );
      } else {
        resizedImage = image;
      }

      // Convert to grayscale
      final grayscaleImage = img.grayscale(resizedImage);
      log('ThermalPrintService: Converting to ESC/POS bitmap...');

      // Convert image to ESC/POS bitmap format
      return _imageToEscPosBitmap(grayscaleImage, is80mm);
    } catch (e, stackTrace) {
      log('ThermalPrintService: Logo generation error - $e');
      log('ThermalPrintService: Stack trace - $stackTrace');
      return [];
    }
  }

  /// Convert image to ESC/POS bitmap format
  List<int> _imageToEscPosBitmap(img.Image image, bool is80mm) {
    final List<int> bytes = [];

    // Center alignment
    bytes.addAll(_centerText());

    final width = image.width;
    final height = image.height;

    // Calculate bytes per line (width must be divisible by 8)
    final bytesPerLine = (width + 7) ~/ 8;

    // GS v 0 - Print raster bit image
    // Format: GS v 0 m xL xH yL yH d1...dk
    bytes.add(0x1D); // GS
    bytes.add(0x76); // v
    bytes.add(0x30); // 0
    bytes.add(0x00); // m = 0 (normal mode)
    bytes.add(bytesPerLine & 0xFF); // xL
    bytes.add((bytesPerLine >> 8) & 0xFF); // xH
    bytes.add(height & 0xFF); // yL
    bytes.add((height >> 8) & 0xFF); // yH

    // Convert pixels to bitmap data
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < bytesPerLine * 8; x += 8) {
        int byte = 0;
        for (int bit = 0; bit < 8; bit++) {
          final px = x + bit;
          if (px < width) {
            final pixel = image.getPixel(px, y);
            // Get luminance (grayscale value)
            final luminance = img.getLuminance(pixel);
            // Threshold: if dark enough, set bit (printer prints black for 1)
            if (luminance < 128) {
              byte |= (0x80 >> bit);
            }
          }
        }
        bytes.add(byte);
      }
    }

    return bytes;
  }

  /// Generate barcode as image bytes for thermal printer
  /// Uses direct binary encoding from barcode package
  List<int> _generateBarcodeImage(String data, bool is80mm) {
    try {
      log('ThermalPrintService: Generating barcode for data: $data');

      // Calculate dimensions
      final barcodeHeight = 60;
      final barcodeWidth = is80mm ? 300.0 : 200.0;

      // Create CODE128 barcode
      final barcode = bc.Barcode.code128();

      // Get the barcode elements
      final elements = barcode.make(
        data,
        width: barcodeWidth,
        height: barcodeHeight.toDouble(),
        drawText: false,
      );

      // Filter only bar elements (not text)
      final bars = elements.whereType<bc.BarcodeBar>().toList();
      log('ThermalPrintService: Barcode has ${bars.length} bar elements');

      if (bars.isEmpty) {
        log('ThermalPrintService: Barcode encoding returned no bars');
        return [];
      }

      // Calculate image dimensions from the barcode elements
      final imageWidth = barcodeWidth.round();
      final imageHeight = barcodeHeight;

      log(
        'ThermalPrintService: Barcode dimensions: ${imageWidth}x$imageHeight',
      );

      // Create image with white background
      final image = img.Image(width: imageWidth, height: imageHeight);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));

      // Draw the barcode bars
      for (final bar in bars) {
        if (bar.black) {
          final startX = bar.left.round();
          final barWidth = bar.width.round();
          final startY = bar.top.round();
          final barHeight = bar.height.round();

          for (int x = startX; x < startX + barWidth && x < imageWidth; x++) {
            for (
              int y = startY;
              y < startY + barHeight && y < imageHeight;
              y++
            ) {
              if (x >= 0 && y >= 0) {
                image.setPixel(x, y, img.ColorRgb8(0, 0, 0));
              }
            }
          }
        }
      }

      log('ThermalPrintService: Barcode image created, converting to bitmap');

      // Convert to printer bitmap format
      final bytes = _imageToEscPosBitmap(image, is80mm);
      log('ThermalPrintService: Barcode bitmap bytes: ${bytes.length}');
      return bytes;
    } catch (e) {
      log('ThermalPrintService: Barcode image generation error - $e');
      return [];
    }
  }

  /// Generate QR code as image bytes for thermal printer
  /// Uses qr package directly for reliable QR generation
  List<int> _generateQrCodeImage(String data, bool is80mm) {
    try {
      log('ThermalPrintService: Generating QR code for data: $data');

      // QR code size
      final moduleSize = is80mm ? 4 : 3; // Size of each QR module in pixels

      // Create QR code using qr package
      final qrCode = qr.QrCode.fromData(
        data: data,
        errorCorrectLevel: qr.QrErrorCorrectLevel.M,
      );

      // Get QR image for checking dark modules
      final qrImage = qr.QrImage(qrCode);
      final moduleCount = qrCode.moduleCount;

      log('ThermalPrintService: QR code created, moduleCount: $moduleCount');

      // Calculate image size with quiet zone
      final quietZone = moduleSize * 2; // 2 modules quiet zone
      final imageSize = (moduleCount * moduleSize) + (quietZone * 2);

      // Create image with white background
      final image = img.Image(width: imageSize, height: imageSize);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));

      // Draw QR code modules
      for (int y = 0; y < moduleCount; y++) {
        for (int x = 0; x < moduleCount; x++) {
          if (qrImage.isDark(y, x)) {
            // Draw a black module
            final startX = quietZone + (x * moduleSize);
            final startY = quietZone + (y * moduleSize);

            for (int py = startY; py < startY + moduleSize; py++) {
              for (int px = startX; px < startX + moduleSize; px++) {
                if (px < imageSize && py < imageSize) {
                  image.setPixel(px, py, img.ColorRgb8(0, 0, 0));
                }
              }
            }
          }
        }
      }

      log(
        'ThermalPrintService: QR code image created ${imageSize}x$imageSize, converting to bitmap',
      );

      // Convert to printer bitmap format
      final bytes = _imageToEscPosBitmap(image, is80mm);
      log('ThermalPrintService: QR bitmap bytes: ${bytes.length}');
      return bytes;
    } catch (e) {
      log('ThermalPrintService: QR code image generation error - $e');
      return [];
    }
  }

  // ============================================================
  // DAY END REPORT PRINTING
  // ============================================================

  /// Print Day End Report via thermal printer
  Future<PrintResult> printDayEndReport({
    required DayEndReportPrintData reportData,
    bool is80mm = true,
  }) async {
    if (!_isConnected) {
      return PrintResult.error('No printer connected');
    }

    try {
      _updateStatus(PrinterStatus.printing);

      final commands = _generateDayEndReportEscPos(reportData, is80mm);
      final bool result = await PrintBluetoothThermal.writeBytes(commands);

      _updateStatus(PrinterStatus.connected);
      if (result) {
        log('ThermalPrintService: Day End Report printed successfully');
        return PrintResult.success('Report printed successfully');
      } else {
        return PrintResult.error('Print failed');
      }
    } catch (e) {
      log('ThermalPrintService: Day End Report print error - $e');
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Print error: $e');
    }
  }

  /// Generate ESC/POS commands for Day End Report
  List<int> _generateDayEndReportEscPos(DayEndReportPrintData data, bool is80mm) {
    final List<int> bytes = [];
    final lineWidth = is80mm ? 48 : 32;
    final divider = '=' * lineWidth;
    final lightDivider = '-' * lineWidth;

    // Initialize printer
    bytes.addAll([0x1B, 0x40]);

    // Set default line spacing
    bytes.addAll([0x1B, 0x32]);

    // Store Name (centered, bold, large)
    if (data.storeName != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(_doubleSize());
      bytes.addAll(_textToBytes(data.storeName!.toUpperCase()));
      bytes.addAll(_newLine());
      bytes.addAll(_normalSize());
      bytes.addAll(_boldOff());
    }

    // Store Address
    if (data.storeAddress != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(data.storeAddress!));
      bytes.addAll(_newLine());
    }

    // Store Phone
    if (data.storePhone != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes('Tel: ${data.storePhone}'));
      bytes.addAll(_newLine());
    }

    // Store Email
    if (data.storeEmail != null) {
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(data.storeEmail!));
      bytes.addAll(_newLine());
    }

    // GSTIN
    if (data.storeGstin != null && data.storeGstin!.isNotEmpty) {
      bytes.addAll(_centerText());
      bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes('GSTIN: ${data.storeGstin}'));
      bytes.addAll(_newLine());
      bytes.addAll(_boldOff());
    }

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // Title: DAY END REPORT
    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(_doubleSize());
    bytes.addAll(_textToBytes('DAY END REPORT'));
    bytes.addAll(_newLine());
    bytes.addAll(_normalSize());
    bytes.addAll(_boldOff());

    // Divider
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(lightDivider));
    bytes.addAll(_newLine());

    // Report Date & Status
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(_formatTotalLine('Date:', data.reportDate, lineWidth)));
    bytes.addAll(_newLine());
    bytes.addAll(_textToBytes(_formatTotalLine('Status:', data.isClosed ? 'CLOSED' : 'OPEN', lineWidth)));
    bytes.addAll(_newLine());
    if (data.branchName != null) {
      bytes.addAll(_textToBytes(_formatTotalLine('Branch:', data.branchName!, lineWidth)));
      bytes.addAll(_newLine());
    }

    // ============ SALES SUMMARY ============
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes(_centerLine('SALES SUMMARY', lineWidth)));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    bytes.addAll(_leftText());
    for (final row in data.salesRows) {
      if (row.isBold) bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes(_formatTotalLine(row.label, row.value, lineWidth)));
      bytes.addAll(_newLine());
      if (row.isBold) bytes.addAll(_boldOff());
    }

    // ============ CASH FLOW SUMMARY ============
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes(_centerLine('CASH FLOW SUMMARY', lineWidth)));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    bytes.addAll(_leftText());
    for (final section in data.cashFlowSections) {
      // Section header
      bytes.addAll(_centerText());
      bytes.addAll(_textToBytes(lightDivider));
      bytes.addAll(_newLine());
      bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes(_centerLine(section.title.toUpperCase(), lineWidth)));
      bytes.addAll(_newLine());
      bytes.addAll(_boldOff());
      bytes.addAll(_textToBytes(lightDivider));
      bytes.addAll(_newLine());
      bytes.addAll(_leftText());

      for (final row in section.rows) {
        if (row.isBold) bytes.addAll(_boldOn());
        bytes.addAll(_textToBytes(_formatTotalLine(row.label, row.value, lineWidth)));
        bytes.addAll(_newLine());
        if (row.isBold) bytes.addAll(_boldOff());
      }
    }

    // ============ NET CASH ON HAND ============
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_doubleSize());
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(_formatTotalLine('NET CASH', data.netCashOnHand, lineWidth ~/ 2)));
    bytes.addAll(_newLine());
    bytes.addAll(_normalSize());
    bytes.addAll(_boldOff());
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes(divider));
    bytes.addAll(_newLine());

    // Print timestamp
    bytes.addAll(_newLine());
    bytes.addAll(_centerText());
    bytes.addAll(_textToBytes('Printed: ${data.printTimestamp}'));
    bytes.addAll(_newLine());

    // Feed and cut
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll([0x1D, 0x56, 0x01]); // Partial cut

    return bytes;
  }

  /// Generate preview for Day End Report
  ThermalReceiptPreview generateDayEndReportPreview({
    required DayEndReportPrintData reportData,
    bool is80mm = true,
  }) {
    final List<String> bodyLines = [];
    final lineWidth = is80mm ? 48 : 32;
    final divider = '=' * lineWidth;
    final lightDivider = '-' * lineWidth;

    // Store Name
    if (reportData.storeName != null) {
      bodyLines.add(_centerLine(reportData.storeName!.toUpperCase(), lineWidth));
    }
    if (reportData.storeAddress != null) {
      bodyLines.add(_centerLine(reportData.storeAddress!, lineWidth));
    }
    if (reportData.storePhone != null) {
      bodyLines.add(_centerLine('Tel: ${reportData.storePhone}', lineWidth));
    }
    if (reportData.storeEmail != null) {
      bodyLines.add(_centerLine(reportData.storeEmail!, lineWidth));
    }
    if (reportData.storeGstin != null && reportData.storeGstin!.isNotEmpty) {
      bodyLines.add(_centerLine('GSTIN: ${reportData.storeGstin}', lineWidth));
    }

    bodyLines.add(lightDivider);
    bodyLines.add(_centerLine('DAY END REPORT', lineWidth));
    bodyLines.add(lightDivider);

    // Report info
    bodyLines.add(_formatTotalLine('Date:', reportData.reportDate, lineWidth));
    bodyLines.add(_formatTotalLine('Status:', reportData.isClosed ? 'CLOSED' : 'OPEN', lineWidth));
    if (reportData.branchName != null) {
      bodyLines.add(_formatTotalLine('Branch:', reportData.branchName!, lineWidth));
    }

    // Sales Summary
    bodyLines.add(divider);
    bodyLines.add(_centerLine('SALES SUMMARY', lineWidth));
    bodyLines.add(divider);
    for (final row in reportData.salesRows) {
      bodyLines.add(_formatTotalLine(row.label, row.value, lineWidth));
    }

    // Cash Flow Summary
    bodyLines.add(divider);
    bodyLines.add(_centerLine('CASH FLOW SUMMARY', lineWidth));
    bodyLines.add(divider);

    for (final section in reportData.cashFlowSections) {
      bodyLines.add(lightDivider);
      bodyLines.add(_centerLine(section.title.toUpperCase(), lineWidth));
      bodyLines.add(lightDivider);
      for (final row in section.rows) {
        bodyLines.add(_formatTotalLine(row.label, row.value, lineWidth));
      }
    }

    bodyLines.add(divider);

    final grandTotal = _formatTotalLine('NET CASH ON HAND:', reportData.netCashOnHand, lineWidth);

    final footerLines = <String>[];
    footerLines.add('');
    footerLines.add(_centerLine('Printed: ${reportData.printTimestamp}', lineWidth));
    footerLines.add('');
    footerLines.add('');

    return ThermalReceiptPreview(
      bodyText: bodyLines.join('\n'),
      grandTotalText: grandTotal,
      footerText: footerLines.join('\n'),
      paperSize: is80mm ? ReceiptPaperSize.mm80 : ReceiptPaperSize.mm58,
      showLogo: false,
      showBarcode: false,
      showQrCode: false,
    );
  }

  /// Dispose resources
  void dispose() {
    disconnect();
  }

  // ==================== KOT PRINT ====================

  Future<PrintResult> printKotToIP({
    required String ip,
    required int port,
    required Map<String, dynamic> kotData,
    bool is80mm = true,
  }) async {
    try {
      log('ThermalPrintService: Connecting to KOT printer at $ip:$port...');
      final socket = await Socket.connect(
        ip,
        port,
        timeout: const Duration(seconds: 10),
      );
      log('ThermalPrintService: Connected to $ip:$port for KOT');
      final commands = _generateKotEscPosCommands(kotData, is80mm: is80mm);
      log('ThermalPrintService: Generated ${commands.length} bytes for KOT');
      socket.add(commands);
      await socket.flush();
      await socket.close();
      socket.destroy();
      log('ThermalPrintService: KOT print sent successfully to $ip:$port');
      return PrintResult.success('Successfully printed KOT to $ip:$port');
    } on SocketException catch (e) {
      final msg = 'Socket error: ${e.message}';
      log('ThermalPrintService: $msg');
      return PrintResult.error(msg);
    } on TimeoutException {
      final msg = 'Timeout - $ip:$port not responding';
      log('ThermalPrintService: $msg');
      return PrintResult.error(msg);
    } catch (e) {
      final msg = 'KOT print error: $e';
      log('ThermalPrintService: $msg');
      return PrintResult.error(msg);
    }
  }

  List<int> _generateKotEscPosCommands(
    Map<String, dynamic> kotData, {
    bool is80mm = true,
  }) {
    final List<int> bytes = [];

    // ── Parse ──────────────────────────────────────────────────
    final kotNo        = kotData['kotNo']        as String? ?? 'N/A';
    final customerName = kotData['customerName'] as String? ?? 'Walk-in';
    final waiterName   = (kotData['waiterName']  as String?)
                      ?? (kotData['cashierName'] as String?)
                      ?? '-';
    final tableRaw = kotData['tableNo'];
    final tableNameVal = kotData['tableName'] as String?;
    final tableNo  = tableNameVal != null
        ? tableNameVal
        : (tableRaw is List
            ? (tableRaw as List).join(', ')
            : (tableRaw as String? ?? '-'));
    final itemsList = kotData['items'] as List<dynamic>? ?? [];
    final kotNote = kotData['kotNote'] as String? ?? '';
    final orderTypeName = kotData['orderTypeName'] as String? ?? '';

    DateTime kotDate;
    try {
      kotDate = DateTime.parse(
        kotData['createdAt'] as String? ?? DateTime.now().toIso8601String(),
      );
    } catch (_) {
      kotDate = DateTime.now();
    }
    final dd   = kotDate.day.toString().padLeft(2, '0');
    final mm   = kotDate.month.toString().padLeft(2, '0');
    final yyyy = kotDate.year.toString();

    // Use current time for printing
    final now  = DateTime.now();
    final hh   = now.hour.toString().padLeft(2, '0');
    final min  = now.minute.toString().padLeft(2, '0');

    // ── Layout ─────────────────────────────────────────────────
    // 58mm = 32 chars | 80mm = 48 chars
    final lw   = is80mm ? 48 : 32;
    final eq   = '=' * lw;
    final dash = '-' * lw;

    // Item columns: No(4) + Name(nameCol) + QTY(3) — total = lw
    const noCol  = 4;
    const qtyCol = 3;
    final nameCol = lw - noCol - qtyCol; // 25 for 58mm, 41 for 80mm

    // ── Init ───────────────────────────────────────────────────
    bytes.addAll([0x1B, 0x40]); // ESC @ reset
    bytes.addAll([0x1B, 0x32]); // ESC 2 default spacing

    // ══ Title ══════════════════════════════════════════════════
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('*** KOT ***'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());

    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // ── KOT Batch (from first item) ──────────────────────────
    String kotBatchHeader = '';
    if (itemsList.isNotEmpty) {
      final firstItem = itemsList[0] as Map<String, dynamic>;
      kotBatchHeader = (firstItem['kotbatch'] ?? firstItem['kotBatch']) as String? ?? '';
    }

    // ── Info block ─────────────────────────────────────────────
    bytes.addAll(_textToBytes('KOT No  : $kotNo'));
    bytes.addAll(_newLine());
    if (kotBatchHeader.isNotEmpty) {
      bytes.addAll(_textToBytes('Batch   : $kotBatchHeader'));
      bytes.addAll(_newLine());
    }
    bytes.addAll(_textToBytes('Date    : $dd/$mm/$yyyy  Time: $hh:$min'));
    bytes.addAll(_newLine());
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());
    bytes.addAll(_textToBytes('Customer: $customerName'));
    bytes.addAll(_newLine());

    // Order Type
    if (orderTypeName.isNotEmpty) {
      bytes.addAll(_textToBytes('Type    : $orderTypeName'));
      bytes.addAll(_newLine());
    }

    // Waiter + Table — same line if fits, else separate lines
    final waiterPart = 'Waiter  : $waiterName';
    final tablePart  = '  Table: $tableNo';
    if (waiterPart.length + tablePart.length <= lw) {
      bytes.addAll(_textToBytes('$waiterPart$tablePart'));
    } else {
      bytes.addAll(_textToBytes(waiterPart));
      bytes.addAll(_newLine());
      bytes.addAll(_textToBytes('Table   : $tableNo'));
    }
    bytes.addAll(_newLine());

    // ── Items header ───────────────────────────────────────────
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('No. ${'Item Name'.padRight(nameCol)}QTY'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());

    // ── Item rows ──────────────────────────────────────────────
    double totalQty = 0;
    for (int i = 0; i < itemsList.length; i++) {
      final item     = itemsList[i] as Map<String, dynamic>;
      final rawName  = item['itemName']    as String? ?? 'Unknown';
      final variant  = item['variantName'] as String?;
      final fullName = (variant != null && variant.isNotEmpty)
          ? '$rawName ($variant)'
          : rawName;
      final qty    = (item['quantity'] as num?)?.toDouble() ?? 1.0;
      totalQty += qty;
      final qtyStr = qty % 1 == 0
          ? qty.toInt().toString()
          : qty.toStringAsFixed(1);

      final noStr     = '${i + 1}.'.padRight(noCol);
      final truncName = fullName.length > nameCol
          ? '${fullName.substring(0, nameCol - 2)}..'
          : fullName.padRight(nameCol);
      final qtyPad    = qtyStr.padLeft(qtyCol);

      bytes.addAll(_textToBytes('$noStr$truncName$qtyPad'));
      bytes.addAll(_newLine());

      // Item note
      final itemNote = item['note'] as String? ?? '';
      if (itemNote.isNotEmpty) {
        final noteText = '    >> $itemNote';
        final truncNote = noteText.length > lw
            ? '${noteText.substring(0, lw - 2)}..'
            : noteText;
        bytes.addAll(_textToBytes(truncNote));
        bytes.addAll(_newLine());
      }
    }

    // ── KOT Note ───────────────────────────────────────────────
    if (kotNote.isNotEmpty) {
      bytes.addAll(_textToBytes(dash));
      bytes.addAll(_newLine());
      bytes.addAll(_boldOn());
      bytes.addAll(_textToBytes('Note:'));
      bytes.addAll(_boldOff());
      bytes.addAll(_newLine());
      // Wrap note text to line width
      String remaining = kotNote;
      while (remaining.isNotEmpty) {
        if (remaining.length <= lw) {
          bytes.addAll(_textToBytes(remaining));
          bytes.addAll(_newLine());
          remaining = '';
        } else {
          bytes.addAll(_textToBytes(remaining.substring(0, lw)));
          bytes.addAll(_newLine());
          remaining = remaining.substring(lw);
        }
      }
    }

    // ── Totals ─────────────────────────────────────────────────
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());

    final tqStr = totalQty % 1 == 0
        ? totalQty.toInt().toString()
        : totalQty.toStringAsFixed(1);
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('Total Qty : $tqStr'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());

    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // ── Feed + cut ─────────────────────────────────────────────
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll([0x1D, 0x56, 0x42, 0x03]); // partial cut with 3-dot feed

    return bytes;
  }

  // ==================== KOT ITEM CANCEL PRINT ====================

  /// Print a cancellation slip for a single KOT item cancel
  Future<PrintResult> printKotItemCancelToIP({
    required String ip,
    required int port,
    required Map<String, dynamic> cancelData,
    bool is80mm = true,
  }) async {
    try {
      log('ThermalPrintService: Connecting to printer at $ip:$port for KOT item cancel...');
      final socket = await Socket.connect(ip, port, timeout: const Duration(seconds: 10));
      final commands = _generateKotItemCancelCommands(cancelData, is80mm: is80mm);
      socket.add(commands);
      await socket.flush();
      await socket.close();
      socket.destroy();
      log('ThermalPrintService: KOT item cancel print sent to $ip:$port');
      return PrintResult.success('Cancel slip printed to $ip:$port');
    } on SocketException catch (e) {
      return PrintResult.error('Socket error: ${e.message}');
    } on TimeoutException {
      return PrintResult.error('Timeout - $ip:$port not responding');
    } catch (e) {
      return PrintResult.error('Print error: $e');
    }
  }

  Future<PrintResult> printKotItemCancelBluetooth(
    Map<String, dynamic> cancelData, {
    bool is80mm = true,
  }) async {
    if (!_isConnected) return PrintResult.error('No Bluetooth printer connected');
    try {
      _updateStatus(PrinterStatus.printing);
      final commands = _generateKotItemCancelCommands(cancelData, is80mm: is80mm);
      final bool result = await PrintBluetoothThermal.writeBytes(commands);
      _updateStatus(PrinterStatus.connected);
      if (result) return PrintResult.success('Cancel slip printed via Bluetooth');
      return PrintResult.error('Bluetooth print failed');
    } catch (e) {
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Bluetooth print error: $e');
    }
  }

  /// ESC/POS commands for item cancel slip
  /// cancelData keys: kotNo, kotBatch, itemName, variantName, totalQty, cancelQty, remainingQty, reason
  List<int> _generateKotItemCancelCommands(
    Map<String, dynamic> cancelData, {
    bool is80mm = true,
  }) {
    final List<int> bytes = [];
    final lw = is80mm ? 48 : 32;
    final eq = '=' * lw;
    final dash = '-' * lw;

    final kotNo = cancelData['kotNo'] as String? ?? 'N/A';
    final kotBatch = cancelData['kotBatch'] as String? ?? '-';
    final itemName = cancelData['itemName'] as String? ?? 'Unknown';
    final variantName = cancelData['variantName'] as String?;
    final totalQty = cancelData['totalQty'] ?? 0;
    final cancelQty = cancelData['cancelQty'] ?? 0;
    final remainingQty = cancelData['remainingQty'] ?? 0;
    final reason = cancelData['reason'] as String? ?? '-';

    final displayName = (variantName != null && variantName.isNotEmpty)
        ? '$itemName ($variantName)'
        : itemName;

    // Init
    bytes.addAll([0x1B, 0x40]);
    bytes.addAll([0x1B, 0x32]);

    // Title
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());
    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('*** ITEM CANCELLED ***'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // Info
    bytes.addAll(_textToBytes('KOT No    : $kotNo'));
    bytes.addAll(_newLine());
    bytes.addAll(_textToBytes('KOT Batch : $kotBatch'));
    bytes.addAll(_newLine());

    // Current date/time
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    bytes.addAll(_textToBytes('Date      : $dateStr  Time: $timeStr'));
    bytes.addAll(_newLine());

    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());

    // Item name
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('Item : $displayName'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_newLine());

    // Quantities
    bytes.addAll(_textToBytes('Total Qty     : $totalQty'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('Cancel Qty    : $cancelQty'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes('Remaining Qty : $remainingQty'));
    bytes.addAll(_newLine());
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());

    // Reason
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('Reason:'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes(reason));
    bytes.addAll(_newLine());

    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // Feed + cut
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll([0x1D, 0x56, 0x42, 0x03]);

    return bytes;
  }

  // ==================== KOT DELETE PRINT ====================

  /// Print a cancellation slip when an entire KOT is deleted
  Future<PrintResult> printKotDeleteToIP({
    required String ip,
    required int port,
    required Map<String, dynamic> deleteData,
    bool is80mm = true,
  }) async {
    try {
      log('ThermalPrintService: Connecting to printer at $ip:$port for KOT delete...');
      final socket = await Socket.connect(ip, port, timeout: const Duration(seconds: 10));
      final commands = _generateKotDeleteCommands(deleteData, is80mm: is80mm);
      socket.add(commands);
      await socket.flush();
      await socket.close();
      socket.destroy();
      log('ThermalPrintService: KOT delete print sent to $ip:$port');
      return PrintResult.success('KOT delete slip printed to $ip:$port');
    } on SocketException catch (e) {
      return PrintResult.error('Socket error: ${e.message}');
    } on TimeoutException {
      return PrintResult.error('Timeout - $ip:$port not responding');
    } catch (e) {
      return PrintResult.error('Print error: $e');
    }
  }

  Future<PrintResult> printKotDeleteBluetooth(
    Map<String, dynamic> deleteData, {
    bool is80mm = true,
  }) async {
    if (!_isConnected) return PrintResult.error('No Bluetooth printer connected');
    try {
      _updateStatus(PrinterStatus.printing);
      final commands = _generateKotDeleteCommands(deleteData, is80mm: is80mm);
      final bool result = await PrintBluetoothThermal.writeBytes(commands);
      _updateStatus(PrinterStatus.connected);
      if (result) return PrintResult.success('KOT delete slip printed via Bluetooth');
      return PrintResult.error('Bluetooth print failed');
    } catch (e) {
      _updateStatus(PrinterStatus.error);
      return PrintResult.error('Bluetooth print error: $e');
    }
  }

  /// ESC/POS commands for KOT delete slip
  /// deleteData keys: kotNo, items (List of {itemName, variantName, quantity, kotBatch, status})
  List<int> _generateKotDeleteCommands(
    Map<String, dynamic> deleteData, {
    bool is80mm = true,
  }) {
    final List<int> bytes = [];
    final lw = is80mm ? 48 : 32;
    final eq = '=' * lw;
    final dash = '-' * lw;

    final kotNo = deleteData['kotNo'] as String? ?? 'N/A';
    final itemsList = deleteData['items'] as List<dynamic>? ?? [];

    // Column widths: Name | Qty | Status
    const qtyCol = 5;
    const statusCol = 10;
    final nameCol = lw - qtyCol - statusCol;

    // Init
    bytes.addAll([0x1B, 0x40]);
    bytes.addAll([0x1B, 0x32]);

    // Title
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());
    bytes.addAll(_centerText());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes('*** KOT CANCELLED ***'));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_leftText());
    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // KOT No
    bytes.addAll(_textToBytes('KOT No : $kotNo'));
    bytes.addAll(_newLine());

    // Current date/time
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    bytes.addAll(_textToBytes('Date   : $dateStr  Time: $timeStr'));
    bytes.addAll(_newLine());

    // Items header
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOn());
    bytes.addAll(_textToBytes(
      '${'Item Name'.padRight(nameCol)}${'Qty'.padLeft(qtyCol)}${'Status'.padLeft(statusCol)}',
    ));
    bytes.addAll(_newLine());
    bytes.addAll(_boldOff());
    bytes.addAll(_textToBytes(dash));
    bytes.addAll(_newLine());

    // Item rows
    for (final item in itemsList) {
      final map = item as Map<String, dynamic>;
      final rawName = map['itemName'] as String? ?? 'Unknown';
      final variant = map['variantName'] as String?;
      final kotBatch = map['kotBatch'] as String?;
      final fullName = (variant != null && variant.isNotEmpty)
          ? '$rawName ($variant)'
          : rawName;
      final qty = (map['quantity'] as num?)?.toDouble() ?? 0;
      final qtyStr = qty % 1 == 0 ? qty.toInt().toString() : qty.toStringAsFixed(1);
      const status = 'Cancelled';

      final truncName = fullName.length > nameCol
          ? '${fullName.substring(0, nameCol - 2)}..'
          : fullName.padRight(nameCol);

      bytes.addAll(_textToBytes(
        '$truncName${qtyStr.padLeft(qtyCol)}${status.padLeft(statusCol)}',
      ));
      bytes.addAll(_newLine());

      if (kotBatch != null && kotBatch.isNotEmpty) {
        bytes.addAll(_textToBytes('  Batch: $kotBatch'));
        bytes.addAll(_newLine());
      }
    }

    bytes.addAll(_textToBytes(eq));
    bytes.addAll(_newLine());

    // Feed + cut
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll(_newLine());
    bytes.addAll([0x1D, 0x56, 0x42, 0x03]);

    return bytes;
  }

  /// Converts a numeric amount to Indian English words.
  /// e.g. 1234.50 → "One Thousand Two Hundred Thirty Four Rupees and Fifty Paise Only"
  String _numberToWords(double amount) {
    const ones = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight',
      'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen',
      'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen',
    ];
    const tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy',
      'Eighty', 'Ninety',
    ];

    String twoDigits(int n) {
      if (n < 20) return ones[n];
      final t = tens[n ~/ 10];
      final o = ones[n % 10];
      return o.isEmpty ? t : '$t $o';
    }

    String threeDigits(int n) {
      if (n == 0) return '';
      final h = n ~/ 100;
      final remainder = n % 100;
      final hStr = h > 0 ? '${ones[h]} Hundred' : '';
      final rStr = twoDigits(remainder);
      if (hStr.isNotEmpty && rStr.isNotEmpty) return '$hStr $rStr';
      return hStr.isNotEmpty ? hStr : rStr;
    }

    // Indian numbering: Crore, Lakh, Thousand, Hundred
    String intToWords(int n) {
      if (n == 0) return 'Zero';
      final crore = n ~/ 10000000;
      final lakh = (n % 10000000) ~/ 100000;
      final thousand = (n % 100000) ~/ 1000;
      final remainder = n % 1000;

      final parts = <String>[];
      if (crore > 0) parts.add('${twoDigits(crore)} Crore');
      if (lakh > 0) parts.add('${twoDigits(lakh)} Lakh');
      if (thousand > 0) parts.add('${twoDigits(thousand)} Thousand');
      if (remainder > 0) parts.add(threeDigits(remainder));
      return parts.join(' ');
    }

    final isNegative = amount < 0;
    amount = amount.abs();
    // Round to 2 decimal places first to avoid floating point issues
    amount = double.parse(amount.toStringAsFixed(2));
    final rupees = amount.truncate();
    final paise = ((amount - rupees) * 100).round().clamp(0, 99);

    final buf = StringBuffer();
    if (isNegative) buf.write('Minus ');
    buf.write('${intToWords(rupees)} Rupees');
    if (paise > 0) {
      buf.write(' and ${twoDigits(paise)} Paise');
    }
    buf.write(' Only');
    return buf.toString();
  }
}

/// Data model for Day End Report printing
class DayEndReportPrintData {
  final String? storeName;
  final String? storeAddress;
  final String? storePhone;
  final String? storeEmail;
  final String? storeGstin;
  final String reportDate;
  final bool isClosed;
  final String? branchName;
  final List<ReportPrintRow> salesRows;
  final List<ReportPrintSection> cashFlowSections;
  final String netCashOnHand;
  final String printTimestamp;

  DayEndReportPrintData({
    this.storeName,
    this.storeAddress,
    this.storePhone,
    this.storeEmail,
    this.storeGstin,
    required this.reportDate,
    required this.isClosed,
    this.branchName,
    required this.salesRows,
    required this.cashFlowSections,
    required this.netCashOnHand,
    required this.printTimestamp,
  });
}

/// A single label-value row in the report
class ReportPrintRow {
  final String label;
  final String value;
  final bool isBold;

  ReportPrintRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });
}

/// A section of the cash flow summary
class ReportPrintSection {
  final String title;
  final List<ReportPrintRow> rows;

  ReportPrintSection({
    required this.title,
    required this.rows,
  });
}
