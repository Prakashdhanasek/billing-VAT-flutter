import 'dart:io';
import 'dart:ui';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class MenuItemCard extends StatelessWidget {
  final String imageUrl;
  final String itemName;
  final double price;
  final double quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback? onQuantityTap;
  final VoidCallback? onTap;
  final bool hasVariants;
  // Pre-computed sizes from parent to avoid MediaQuery in every card
  final bool isSmallScreen;
  final bool isTablet;
  final bool isTabletLandscape;

  const MenuItemCard({
    super.key,
    required this.imageUrl,
    required this.itemName,
    required this.price,
    this.quantity = 1.0,
    required this.onIncrement,
    required this.onDecrement,
    this.onQuantityTap,
    this.onTap,
    this.hasVariants = false,
    this.isSmallScreen = false,
    this.isTablet = false,
    this.isTabletLandscape = false,
  });

  @override
  Widget build(BuildContext context) {
    // Use pre-computed sizes — no MediaQuery per card
    final double iconSize = isTablet ? 40 : (isSmallScreen ? 30 : 36);
    final double buttonSize = isTablet ? 30 : (isSmallScreen ? 22 : 26);
    final double fontSize = isTablet ? 12 : (isSmallScreen ? 10 : 11);
    final double priceFontSize = isTablet ? 13 : (isSmallScreen ? 11 : 12);
    const double padding = 6;

    if (isTabletLandscape) {
      return _buildTabletLandscapeCard(iconSize, fontSize, priceFontSize);
    }

    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: Padding(
          padding: const EdgeInsets.all(padding),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Image with variant badge — takes available space
              Expanded(
                child: Tooltip(
                  message: itemName,
                  triggerMode: TooltipTriggerMode.longPress,
                  preferBelow: false,
                  child: GestureDetector(
                    onTap: onTap,
                    child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: imageUrl.isNotEmpty
                            ? _isLocalFile(imageUrl)
                                ? Image.file(
                                    File(imageUrl),
                                    width: double.infinity,
                                    height: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[100],
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          Icons.image_outlined,
                                          size: iconSize,
                                          color: Colors.grey[400],
                                        ),
                                      ),
                                    ),
                                  )
                                : CachedNetworkImage(
                                imageUrl: imageUrl,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                memCacheWidth: 200, // Resize in memory for less RAM usage
                                fadeInDuration: const Duration(milliseconds: 150),
                                fadeOutDuration: const Duration(milliseconds: 150),
                                placeholder: (context, url) => Container(
                                  color: Colors.grey[100],
                                  child: Center(
                                    child: Icon(
                                      Icons.image_outlined,
                                      size: iconSize,
                                      color: Colors.grey[300],
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.image_outlined,
                                      size: iconSize,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ),
                              )
                            : Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    size: iconSize,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ),
                      ),
                      // Variant badge
                      if (hasVariants)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'VAR',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                ),
              ),

              const SizedBox(height: 4),

              // Item Name (tappable to increment)
              GestureDetector(
                onTap: onTap,
                child: Text(
                  itemName,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 2),

              // Price - hide for variant items (they have variant-specific prices)
              GestureDetector(
                onTap: onTap,
                child: hasVariants
                    ? Text(
                        'Variants',
                        style: TextStyle(
                          fontSize: priceFontSize,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange,
                        ),
                      )
                    : Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: priceFontSize,
                          fontWeight: FontWeight.w700,
                          color: Colors.blue,
                        ),
                      ),
              ),

              const SizedBox(height: 4),

              // Add Button or Quantity Selector
              quantity == 0
                  ? GestureDetector(
                      onTap: onIncrement,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Add',
                          maxLines: 1,
                          overflow: TextOverflow.visible,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        // Minus Button
                        GestureDetector(
                          onTap: onDecrement,
                          child: Container(
                            height: isTablet ? 26 : 20,
                            width: isTablet ? 26 : 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: const Icon(
                              Icons.remove,
                              color: Colors.blue,
                              size: 12,
                            ),
                          ),
                        ),

                        // Quantity Display (Tappable)
                        Expanded(
                          child: GestureDetector(
                            onTap: onQuantityTap,
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                quantity % 1 == 0
                                    ? quantity.toInt().toString()
                                    : quantity.toStringAsFixed(2),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Plus Button
                        GestureDetector(
                          onTap: onIncrement,
                          child: Container(
                            height: isTablet ? 26 : 20,
                            width: isTablet ? 26 : 20,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: const Icon(
                              Icons.add,
                              color: Colors.blue,
                              size: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tablet landscape card: image fills the card with name/price overlaid at the bottom
  Widget _buildTabletLandscapeCard(
      double iconSize, double fontSize, double priceFontSize) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Image area with name/price overlay
          Expanded(
            child: Tooltip(
              message: itemName,
              triggerMode: TooltipTriggerMode.longPress,
              preferBelow: false,
              child: GestureDetector(
                onTap: onTap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildImage(iconSize),

                  // Variant badge
                  if (hasVariants)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'VAR',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                  // Glacier glass label with name + price
                  Positioned(
                    left: 4,
                    right: 4,
                    bottom: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.6),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                itemName,
                                style: TextStyle(
                                  fontSize: fontSize,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              hasVariants
                                  ? Text(
                                      'Variants',
                                      style: TextStyle(
                                        fontSize: priceFontSize - 1,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.deepOrange,
                                      ),
                                    )
                                  : Text(
                                      '₹${price.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: priceFontSize,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.blue.shade700,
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
              ),
            ),
          ),

          // Bottom strip: Add button or quantity controls
          quantity == 0
              ? GestureDetector(
                  onTap: onIncrement,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    color: Colors.blue,
                    child: Text(
                      'Add',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  color: Colors.blue.shade50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: onDecrement,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border:
                                Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Icon(Icons.remove,
                              size: 14, color: Colors.blue),
                        ),
                      ),
                      GestureDetector(
                        onTap: onQuantityTap,
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            quantity % 1 == 0
                                ? quantity.toInt().toString()
                                : quantity.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onIncrement,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border:
                                Border.all(color: Colors.grey.shade300),
                          ),
                          child: const Icon(Icons.add,
                              size: 14, color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildImage(double iconSize) {
    if (imageUrl.isNotEmpty) {
      if (_isLocalFile(imageUrl)) {
        return Image.file(
          File(imageUrl),
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _placeholderIcon(iconSize),
        );
      }
      return CachedNetworkImage(
        imageUrl: imageUrl,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        memCacheWidth: 200,
        fadeInDuration: const Duration(milliseconds: 150),
        fadeOutDuration: const Duration(milliseconds: 150),
        placeholder: (context, url) => _placeholderIcon(iconSize),
        errorWidget: (context, url, error) => _placeholderIcon(iconSize),
      );
    }
    return _placeholderIcon(iconSize);
  }

  Widget _placeholderIcon(double iconSize) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.grey[100],
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: iconSize,
          color: Colors.grey[400],
        ),
      ),
    );
  }

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') && !path.startsWith('https://') && !path.startsWith('/'));
  }
}
