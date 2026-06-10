import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/services/receipt_generator_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Widget to preview thermal receipt before printing
class ReceiptPreviewWidget extends StatelessWidget {
  final ReceiptData receiptData;
  final ReceiptTemplateModel template;
  final bool showBorder;
  final double? maxWidth;

  const ReceiptPreviewWidget({
    super.key,
    required this.receiptData,
    required this.template,
    this.showBorder = true,
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    
    // Calculate preview width based on paper size
    final previewWidth = maxWidth ??
        (template.paperSize == ReceiptPaperSize.mm58
            ? width * 0.65
            : width * 0.8);

    // Generate receipt lines
    final generator = ReceiptGeneratorService(
      template: template,
      data: receiptData,
    );
    final lines = generator.generate();

    return Container(
      width: previewWidth,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: showBorder
            ? Border.all(color: Colors.grey.shade300, width: 1)
            : null,
        boxShadow: showBorder
            ? [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Paper header decoration
          Container(
            height: 8,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.grey.shade200,
                  Colors.white,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          
          // Receipt content
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            color: const Color(0xFFFFFFF8), // Slightly off-white like receipt paper
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: lines.map((line) => _buildLine(line)).toList(),
            ),
          ),
          
          // Paper footer decoration (torn edge effect)
          CustomPaint(
            painter: TornEdgePainter(),
            child: const SizedBox(height: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(String line) {
    if (line.isEmpty) {
      return const SizedBox(height: 8);
    }

    // Check for divider lines
    if (_isDividerLine(line)) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          line,
          style: const TextStyle(
            fontFamily: 'Courier',
            fontSize: 10,
            color: Colors.black54,
            letterSpacing: 0,
          ),
        ),
      );
    }

    // Check for header/bold text (centered text with asterisks)
    if (line.contains('***') || line.contains('---')) {
      return Text(
        line,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Courier',
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      );
    }

    return Text(
      line,
      style: const TextStyle(
        fontFamily: 'Courier',
        fontSize: 10,
        color: Colors.black87,
        height: 1.3,
      ),
    );
  }

  bool _isDividerLine(String line) {
    if (line.isEmpty) return false;
    final firstChar = line[0];
    return (firstChar == '-' || firstChar == '=') &&
        line.replaceAll(firstChar, '').isEmpty;
  }
}

/// Custom painter for torn paper edge effect
class TornEdgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFFFF8)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, 0);

    // Create zigzag pattern
    const zigzagWidth = 8.0;
    const zigzagHeight = 6.0;
    var x = 0.0;

    while (x < size.width) {
      path.lineTo(x + zigzagWidth / 2, zigzagHeight);
      path.lineTo(x + zigzagWidth, 0);
      x += zigzagWidth;
    }

    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bottom sheet for receipt preview with print option
class ReceiptPreviewBottomSheet extends StatelessWidget {
  final ReceiptData receiptData;
  final ReceiptTemplateModel template;
  final VoidCallback? onPrint;
  final VoidCallback? onChangeTemplate;

  const ReceiptPreviewBottomSheet({
    super.key,
    required this.receiptData,
    required this.template,
    this.onPrint,
    this.onChangeTemplate,
  });

  static Future<void> show({
    required BuildContext context,
    required ReceiptData receiptData,
    required ReceiptTemplateModel template,
    VoidCallback? onPrint,
    VoidCallback? onChangeTemplate,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReceiptPreviewBottomSheet(
        receiptData: receiptData,
        template: template,
        onPrint: onPrint,
        onChangeTemplate: onChangeTemplate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Container(
      height: height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Receipt Preview',
                  style: appTextStyle(18, FontWeight.w600, AppColors.primaryTextColor),
                ),
                Row(
                  children: [
                    // Template info
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: AppText(
                        text: template.name,
                        style: appTextStyle(12, FontWeight.w500, AppColors.primaryBlueColor),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Receipt Preview
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ReceiptPreviewWidget(
                  receiptData: receiptData,
                  template: template,
                ),
              ),
            ),
          ),

          // Action buttons
          Container(
            padding: EdgeInsets.all(width * 0.04),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Change Template button
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      onChangeTemplate?.call();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.primaryBlueColor),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: AppText(
                          text: 'Change Template',
                          style: appTextStyle(14, FontWeight.w600, AppColors.primaryBlueColor),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Print button
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      onPrint?.call();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlueColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.print, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            AppText(
                              text: 'Print Receipt',
                              style: appTextStyle(15, FontWeight.w600, Colors.white),
                            ),
                          ],
                        ),
                      ),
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
}
