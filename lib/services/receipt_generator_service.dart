import '../model/receipt_template/receipt_template.dart';

/// Service to generate formatted receipt text for thermal printing
/// Uses ESC/POS compatible formatting
class ReceiptGeneratorService {
  final ReceiptTemplateModel template;
  final ReceiptData data;
  
  late final int _lineWidth;
  
  ReceiptGeneratorService({
    required this.template,
    required this.data,
  }) {
    _lineWidth = template.paperSize.maxCharsPerLine;
  }

  /// Generate complete receipt as formatted text lines
  List<String> generate() {
    final lines = <String>[];
    
    // Header Section
    lines.addAll(_generateHeader());
    lines.add(_dividerLine('='));
    
    // Items Section
    lines.addAll(_generateItems());
    lines.add(_dividerLine('-'));
    
    // Totals Section
    lines.addAll(_generateTotals());
    
    // Footer Section
    lines.add(_dividerLine('='));
    lines.addAll(_generateFooter());
    
    // Feed lines for paper cut
    for (int i = 0; i < 3; i++) {
      lines.add('');
    }
    
    return lines;
  }

  /// Generate header section
  List<String> _generateHeader() {
    final lines = <String>[];
    final header = template.header;
    
    // Store Name (centered, bold)
    if (header.showStoreName && data.storeName != null) {
      lines.add(_centerText(data.storeName!.toUpperCase()));
    }
    
    // Store Address
    if (header.showStoreAddress && data.storeAddress != null) {
      // Split long address into multiple lines
      final addressLines = _wrapText(data.storeAddress!, _lineWidth);
      for (final line in addressLines) {
        lines.add(_centerText(line));
      }
    }
    
    // Store Phone
    if (header.showStorePhone && data.storePhone != null) {
      lines.add(_centerText('Tel: ${data.storePhone}'));
    }
    
    // GST Number
    if (header.showGstNumber && data.gstNumber != null) {
      lines.add(_centerText('GSTIN: ${data.gstNumber}'));
    }
    
    lines.add('');
    lines.add(_centerText('--- TAX INVOICE ---'));
    lines.add('');
    
    // Invoice Details
    if (header.showInvoiceNumber) {
      lines.add(_leftRightText('Bill No:', data.invoiceNumber));
    }
    
    if (header.showDateTime) {
      lines.add(_leftRightText('Date:', data.formattedDate));
    }
    
    if (header.showCustomerName) {
      lines.add(_leftRightText('Customer:', data.customerDisplayName));
    }
    
    if (header.showCashierName && data.cashierName != null) {
      lines.add(_leftRightText('Cashier:', data.cashierName!));
    }
    
    lines.add('');
    
    return lines;
  }

  /// Generate items section
  List<String> _generateItems() {
    final lines = <String>[];
    final itemConfig = template.itemConfig;
    
    // Items header
    if (template.paperSize == ReceiptPaperSize.mm80) {
      // 80mm - can fit more columns
      lines.add(_itemHeaderLine80mm());
      lines.add(_dividerLine('-'));
    } else {
      // 58mm - simplified header
      lines.add(_itemHeaderLine58mm());
      lines.add(_dividerLine('-'));
    }
    
    // Item rows
    for (final item in data.items) {
      lines.addAll(_formatItem(item, itemConfig));
    }
    
    return lines;
  }

  /// Generate totals section
  List<String> _generateTotals() {
    final lines = <String>[];
    final footer = template.footer;
    
    // Items count
    if (footer.showTotalItems) {
      lines.add(_leftRightText(
        'Total Items:',
        data.totalItemsCount.toString(),
      ));
    }
    
    // Quantity count
    if (footer.showTotalQuantity) {
      lines.add(_leftRightText(
        'Total Qty:',
        data.totalQuantity.toString(),
      ));
    }
    
    lines.add('');
    
    // MRP Total
    if (template.showMrp && data.totalMrp > 0) {
      lines.add(_leftRightText(
        'Total MRP:',
        _formatCurrency(data.totalMrp),
      ));
    }
    
    // Subtotal
    if (footer.showSubtotal) {
      lines.add(_leftRightText(
        'Subtotal:',
        _formatCurrency(data.subtotal),
      ));
    }
    
    // Discount
    if (data.hasDiscount) {
      final discountText = data.discountPercent > 0
          ? 'Discount (${data.discountPercent.toStringAsFixed(0)}%):'
          : 'Discount:';
      lines.add(_leftRightText(
        discountText,
        '-${_formatCurrency(data.discountAmount)}',
      ));
    }
    
    // Tax breakdown
    if (template.showTaxBreakdown) {
      if (data.taxType == 'GST') {
        lines.add(_leftRightText('CGST:', _formatCurrency(data.cgstAmount)));
        lines.add(_leftRightText('SGST:', _formatCurrency(data.sgstAmount)));
      } else if (data.taxType == 'IGST') {
        lines.add(_leftRightText('IGST:', _formatCurrency(data.igstAmount)));
      } else {
        lines.add(_leftRightText('Tax:', _formatCurrency(data.taxAmount)));
      }
    }
    
    lines.add(_dividerLine('-'));
    
    // Grand Total
    lines.add(_leftRightText(
      'GRAND TOTAL:',
      _formatCurrency(data.total),
      bold: true,
    ));
    
    // Savings
    if (template.showSavings && data.hasSavings) {
      lines.add('');
      lines.add(_centerText('*** You Saved ${_formatCurrency(data.totalSavings)}! ***'));
    }
    
    lines.add('');
    
    // Payment Method
    if (footer.showPaymentMethod) {
      lines.add(_leftRightText('Payment:', data.paymentMethod));
      
      // Split payment details
      if (data.paymentMethod == 'Split Payment' && data.splitPayments != null) {
        for (final payment in data.splitPayments!) {
          lines.add(_leftRightText('  ${payment.method}:', _formatCurrency(payment.amount)));
        }
      }
    }
    
    // Amount received and change
    if (data.amountReceived != null && data.amountReceived! > 0) {
      lines.add(_leftRightText('Received:', _formatCurrency(data.amountReceived!)));
      if (data.changeAmount != null && data.changeAmount! > 0) {
        lines.add(_leftRightText('Change:', _formatCurrency(data.changeAmount!)));
      }
    }
    
    return lines;
  }

  /// Generate footer section
  List<String> _generateFooter() {
    final lines = <String>[];
    final footer = template.footer;
    
    // Thank you message
    if (footer.showThankYouMessage && footer.thankYouMessage != null) {
      lines.add('');
      final msgLines = footer.thankYouMessage!.split('\n');
      for (final line in msgLines) {
        lines.add(_centerText(line));
      }
    }
    
    // Custom message
    if (footer.customMessage != null) {
      lines.add('');
      lines.add(_centerText(footer.customMessage!));
    }
    
    // Return policy
    if (footer.showReturnPolicy) {
      lines.add('');
      lines.add(_centerText('Exchange within 7 days with bill'));
    }
    
    // Terms
    if (footer.showTermsConditions) {
      lines.add(_centerText('*Terms & Conditions Apply'));
    }
    
    return lines;
  }

  // ============ Formatting Helpers ============

  /// Format item based on display style
  List<String> _formatItem(ReceiptItemData item, ReceiptItemConfig config) {
    final lines = <String>[];
    
    switch (config.displayStyle) {
      case ItemDisplayStyle.singleLine:
        lines.add(_formatItemSingleLine(item, config));
        break;
      case ItemDisplayStyle.twoLine:
        lines.addAll(_formatItemTwoLine(item, config));
        break;
      case ItemDisplayStyle.compact:
        lines.add(_formatItemCompact(item, config));
        break;
    }

    // Add item note if present
    if (item.note != null && item.note!.trim().isNotEmpty) {
      lines.add('  Note: ${item.note!.trim()}');
    }

    // Add serial numbers if present
    if (item.serialNumbers != null && item.serialNumbers!.isNotEmpty) {
      for (int i = 0; i < item.serialNumbers!.length; i++) {
        lines.add('  S/N ${i + 1}: ${item.serialNumbers![i]}');
      }
    }

    return lines;
  }

  /// Single line format: Name    Qty x Rate    Amount
  String _formatItemSingleLine(ReceiptItemData item, ReceiptItemConfig config) {
    final name = config.abbreviateItemName
        ? item.truncatedName(config.maxItemNameLength)
        : item.name;
    
    final qtyRate = '${item.quantity}x${item.rate.toStringAsFixed(0)}';
    final amount = item.amount.toStringAsFixed(2);
    
    // Calculate spacing
    final nameWidth = config.maxItemNameLength;
    final qtyWidth = 10;
    final amountWidth = _lineWidth - nameWidth - qtyWidth;
    
    return '${name.padRight(nameWidth)}${qtyRate.padRight(qtyWidth)}${amount.padLeft(amountWidth)}';
  }

  /// Two line format
  List<String> _formatItemTwoLine(ReceiptItemData item, ReceiptItemConfig config) {
    final lines = <String>[];
    
    // Line 1: Item name
    final name = config.abbreviateItemName
        ? item.truncatedName(_lineWidth - 2)
        : item.name;
    lines.add(name);
    
    // Line 2: Qty x Rate = Amount
    String line2 = '  ${item.quantity} x ${_formatCurrency(item.rate)}';
    if (item.hasDiscount && config.showDiscount) {
      line2 += ' -${item.discountPercent.toStringAsFixed(0)}%';
    }
    final amount = _formatCurrency(item.amount);
    final padding = _lineWidth - line2.length - amount.length;
    line2 += ' ' * (padding > 0 ? padding : 1) + amount;
    
    lines.add(line2);
    
    return lines;
  }

  /// Compact format for 58mm
  String _formatItemCompact(ReceiptItemData item, ReceiptItemConfig config) {
    final name = item.truncatedName(16);
    final qty = item.quantity.toString();
    final amount = item.amount.toStringAsFixed(0);
    
    return '$name $qty ${amount.padLeft(8)}';
  }

  /// Header line for 80mm
  String _itemHeaderLine80mm() {
    const name = 'ITEM';
    const qty = 'QTY';
    const rate = 'RATE';
    const amount = 'AMOUNT';
    
    return '${name.padRight(24)}${qty.padRight(6)}${rate.padRight(10)}${amount.padLeft(8)}';
  }

  /// Header line for 58mm
  String _itemHeaderLine58mm() {
    return 'ITEM              QTY   AMT';
  }

  /// Create divider line
  String _dividerLine(String char) {
    return char * _lineWidth;
  }

  /// Center text
  String _centerText(String text) {
    if (text.length >= _lineWidth) return text.substring(0, _lineWidth);
    final padding = (_lineWidth - text.length) ~/ 2;
    return ' ' * padding + text;
  }

  /// Left-right aligned text
  String _leftRightText(String left, String right, {bool bold = false}) {
    final totalLen = left.length + right.length;
    if (totalLen >= _lineWidth) {
      // Truncate left side
      final maxLeft = _lineWidth - right.length - 1;
      return '${left.substring(0, maxLeft)} $right';
    }
    final padding = _lineWidth - totalLen;
    return '$left${' ' * padding}$right';
  }

  /// Format currency
  String _formatCurrency(double amount) {
    return 'Rs.${amount.toStringAsFixed(2)}';
  }

  /// Wrap long text into multiple lines
  List<String> _wrapText(String text, int maxWidth) {
    final words = text.split(' ');
    final lines = <String>[];
    var currentLine = '';
    
    for (final word in words) {
      if (currentLine.isEmpty) {
        currentLine = word;
      } else if (currentLine.length + word.length + 1 <= maxWidth) {
        currentLine += ' $word';
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }
    
    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }
    
    return lines;
  }
}
