import 'dart:convert';

import 'package:accounting_flutter/model/response_model/online_catalog_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/ui/edit_catalog_item_screen.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class CatalogItemDetailSheet extends StatefulWidget {
  final List<OnlineCatalogItem> items;
  final int initialIndex;
  final int? branchId;

  const CatalogItemDetailSheet({
    super.key,
    required this.items,
    required this.initialIndex,
    this.branchId,
  });

  @override
  State<CatalogItemDetailSheet> createState() => _CatalogItemDetailSheetState();
}

class _CatalogItemDetailSheetState extends State<CatalogItemDetailSheet> {
  late int _currentItemIndex;
  int _selectedVariantIndex = -1;
  late PageController _pageController;
  late PageController _itemPageController;
  int _currentImageIndex = 0;
  bool _isFullScreen = false;
  final ScrollController _scrollController = ScrollController();
  Map<String, String> _imageHeaders = {};

  OnlineCatalogItem get _currentItem => widget.items[_currentItemIndex];

  @override
  void initState() {
    super.initState();
    _currentItemIndex = widget.initialIndex;
    _pageController = PageController();
    _itemPageController = PageController(initialPage: widget.initialIndex);
    _scrollController.addListener(_onScroll);
    _initVariantSelection();
    _loadAuthHeaders();
  }

  Future<void> _loadAuthHeaders() async {
    final token = await SecureStorage.getAccessToken();
    if (token != null && mounted) {
      setState(() {
        _imageHeaders = {'Authorization': 'Bearer $token'};
      });
    }
  }

  void _initVariantSelection() {
    if (_currentItem.variants != null && _currentItem.variants!.isNotEmpty) {
      _selectedVariantIndex = 0;
    } else {
      _selectedVariantIndex = -1;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _itemPageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.offset > 20 && !_isFullScreen) {
      setState(() => _isFullScreen = true);
    }
  }

  void _shareItem() {
    final item = _currentItem;
    final buffer = StringBuffer();

    buffer.writeln(item.onlineName ?? item.itemName ?? '');
    if (item.shortDescription != null && item.shortDescription!.isNotEmpty) {
      buffer.writeln(item.shortDescription!);
    }
    buffer.writeln();

    if (item.variants != null && item.variants!.isNotEmpty) {
      buffer.writeln('Variants:');
      for (final v in item.variants!) {
        final name = v.variantName ?? v.unitLabel ?? '';
        final price = v.onlinePrice?.toStringAsFixed(0) ?? '0';
        final mrp = v.onlineMrp?.toStringAsFixed(0) ?? '';
        if (mrp.isNotEmpty && v.onlineMrp != null && v.onlineMrp! > (v.onlinePrice ?? 0)) {
          buffer.writeln('  $name - ₹$price (MRP: ₹$mrp)');
        } else {
          buffer.writeln('  $name - ₹$price');
        }
      }
      buffer.writeln();
    } else {
      final price = item.onlinePrice?.toStringAsFixed(0) ?? '0';
      final mrp = item.onlineMrp?.toStringAsFixed(0) ?? '';
      buffer.write('Price: ₹$price');
      if (mrp.isNotEmpty && item.onlineMrp != null && item.onlineMrp! > (item.onlinePrice ?? 0)) {
        buffer.write(' (MRP: ₹$mrp)');
      }
      buffer.writeln();
      buffer.writeln();
    }

    if (item.description != null && item.description!.isNotEmpty) {
      buffer.writeln('Description:');
      buffer.writeln(item.description!);
      buffer.writeln();
    }

    if (item.highlights != null && item.highlights!.isNotEmpty) {
      buffer.writeln('Highlights:');
      for (final h in item.highlights!) {
        buffer.writeln('  ${h.key ?? ''}: ${h.value ?? ''}');
      }
    }

    Share.share(buffer.toString().trim());
  }

  double get _effectivePrice {
    if (_selectedVariantIndex >= 0 &&
        _currentItem.variants != null &&
        _selectedVariantIndex < _currentItem.variants!.length) {
      return _currentItem.variants![_selectedVariantIndex].onlinePrice ?? 0;
    }
    return _currentItem.onlinePrice ?? 0;
  }

  double get _effectiveMrp {
    if (_selectedVariantIndex >= 0 &&
        _currentItem.variants != null &&
        _selectedVariantIndex < _currentItem.variants!.length) {
      return _currentItem.variants![_selectedVariantIndex].onlineMrp ?? 0;
    }
    return _currentItem.onlineMrp ?? 0;
  }

  String get _effectiveUnitLabel {
    if (_selectedVariantIndex >= 0 &&
        _currentItem.variants != null &&
        _selectedVariantIndex < _currentItem.variants!.length) {
      return _currentItem.variants![_selectedVariantIndex].unitLabel ?? '';
    }
    return _currentItem.unitLabel ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () {
          if (!_isFullScreen) Navigator.pop(context);
        },
        child: Align(
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            height: _isFullScreen
                ? MediaQuery.of(context).size.height
                : MediaQuery.of(context).size.height * 0.75,
            margin: _isFullScreen
                ? EdgeInsets.zero
                : const EdgeInsets.only(left: 12, right: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_isFullScreen ? 0 : 16),
            ),
            clipBehavior: Clip.antiAlias,
            child: GestureDetector(
              onTap: () {}, // prevent dismiss when tapping content
              child: PageView.builder(
                controller: _itemPageController,
                itemCount: widget.items.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentItemIndex = index;
                    _currentImageIndex = 0;
                    _pageController = PageController();
                    _initVariantSelection();
                  });
                },
                itemBuilder: (context, index) {
                  return NotificationListener<OverscrollNotification>(
                    onNotification: (notification) {
                      if (_isFullScreen &&
                          notification.overscroll < 0 &&
                          _scrollController.offset <= 0) {
                        setState(() => _isFullScreen = false);
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      controller: _currentItemIndex == index ? _scrollController : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildImageSection(),
                          _buildDetailsCard(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    final images = _currentItem.images ?? [];
    return Stack(
      children: [
        // Image
        Container(
          color: const Color(0xFFF5F5F5),
          child: SizedBox(
            height: 250,
            width: double.infinity,
            child: images.isEmpty
                ? Center(
                    child: Icon(Icons.image_outlined,
                        size: 80, color: AppColors.hintTextColor),
                  )
                : PageView.builder(
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) {
                      setState(() => _currentImageIndex = index);
                    },
                    itemBuilder: (context, index) {
                      return _buildDetailImage(images[index].imageUrl ?? '');
                    },
                  ),
          ),
        ),
        // Close button (overlaid)
        Positioned(
          top: _isFullScreen ? MediaQuery.of(context).padding.top + 8 : 12,
          left: 12,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.keyboard_arrow_down, size: 24),
            ),
          ),
        ),
        // Edit button (overlaid)
        if (widget.branchId != null)
          Positioned(
            top: _isFullScreen ? MediaQuery.of(context).padding.top + 8 : 12,
            right: 56,
            child: GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditCatalogItemScreen(
                      item: _currentItem,
                      branchId: widget.branchId!,
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.edit_outlined, size: 20),
              ),
            ),
          ),
        // Share button (overlaid)
        Positioned(
          top: _isFullScreen ? MediaQuery.of(context).padding.top + 8 : 12,
          right: 12,
          child: GestureDetector(
            onTap: _shareItem,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(Icons.share_outlined, size: 20),
            ),
          ),
        ),
        // Bottom gradient
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.white.withOpacity(0.8),
                  Colors.white,
                ],
              ),
            ),
          ),
        ),
        // Page indicators
        if (images.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(images.length, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentImageIndex == index ? 8 : 6,
                  height: _currentImageIndex == index ? 8 : 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentImageIndex == index
                        ? AppColors.primaryBlueColor
                        : AppColors.hintTextColor.withOpacity(0.5),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildDetailImage(String imageUrl) {
    if (imageUrl.startsWith('data:image')) {
      try {
        final base64Str = imageUrl.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(bytes, width: double.infinity, height: double.infinity, fit: BoxFit.cover);
      } catch (_) {
        return Center(
          child: Icon(Icons.image_not_supported,
              size: 60, color: AppColors.hintTextColor),
        );
      }
    }
    final fullUrl = imageUrl.startsWith('http')
        ? imageUrl
        : '${ApiEndpoint.baseUrl}$imageUrl';
    return Image.network(
      fullUrl,
      headers: _imageHeaders,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Center(
        child: Icon(Icons.image_not_supported,
            size: 60, color: AppColors.hintTextColor),
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _currentItem.onlineName ?? _currentItem.itemName ?? '',
            style: appTextStyle(20, FontWeight.w700, AppColors.primaryTextColor),
          ),
          if (_currentItem.shortDescription != null &&
              _currentItem.shortDescription!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _currentItem.shortDescription!,
              style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
            ),
          ],
          if (_effectiveUnitLabel.isNotEmpty && (_currentItem.variants == null || _currentItem.variants!.isEmpty)) ...[
            const SizedBox(height: 10),
            Text(
              'Quantity: $_effectiveUnitLabel',
              style: appTextStyle(13, FontWeight.w400, AppColors.darkGrey),
            ),
          ],
          if (_currentItem.variants != null && _currentItem.variants!.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildVariantsSection(),
            const SizedBox(height: 16),
          ] else
            const SizedBox(height: 16),
          _buildPriceAddSection(),
          const SizedBox(height: 20),
          if (_currentItem.description != null &&
              _currentItem.description!.isNotEmpty) ...[
            Text(
              'Description',
              style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
            ),
            const SizedBox(height: 6),
            Text(
              _currentItem.description!,
              style: appTextStyle(13, FontWeight.w400, AppColors.darkGrey, null, null, TextOverflow.visible),
            ),
            const SizedBox(height: 16),
          ],
          if (_currentItem.highlights != null &&
              _currentItem.highlights!.isNotEmpty)
            _buildHighlightsSection(),
        ],
      ),
    );
  }

  Widget _buildVariantsSection() {
    final variants = _currentItem.variants!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: variants.asMap().entries.map((entry) {
          final index = entry.key;
          final variant = entry.value;
          final isSelected = _selectedVariantIndex == index;
          final variantHasDiscount = variant.onlineMrp != null &&
              variant.onlinePrice != null &&
              variant.onlineMrp! > variant.onlinePrice!;

          return GestureDetector(
            onTap: () => setState(() => _selectedVariantIndex = index),
            child: Container(
              width: 140,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryBlueColor
                      : AppColors.borderColor,
                  width: isSelected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (variantHasDiscount)
                    Text(
                      '${((variant.onlineMrp! - variant.onlinePrice!) / variant.onlineMrp! * 100).toStringAsFixed(0)}% OFF',
                      style: appTextStyle(12, FontWeight.w600, AppColors.green),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '₹${variant.onlinePrice?.toStringAsFixed(0) ?? '0'}',
                        style: appTextStyle(
                            14, FontWeight.w700, AppColors.primaryTextColor),
                      ),
                      if (variantHasDiscount) ...[
                        const SizedBox(width: 4),
                        Text(
                          '₹${variant.onlineMrp!.toStringAsFixed(0)}',
                          style: appTextStyle(
                            11,
                            FontWeight.w400,
                            AppColors.mediumGrey,
                            null,
                            TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (variant.unitLabel != null && variant.unitLabel!.isNotEmpty)
                    Text(
                      variant.unitLabel!,
                      style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPriceAddSection() {
    final price = _effectivePrice;
    final mrp = _effectiveMrp;
    final hasDiscount = mrp > price && mrp > 0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderColor, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hasDiscount)
                  Text(
                    '${((mrp - price) / mrp * 100).toStringAsFixed(0)}% OFF',
                    style: appTextStyle(14, FontWeight.w700, AppColors.green),
                  ),
                Row(
                  children: [
                    Text(
                      '₹${price.toStringAsFixed(0)}',
                      style: appTextStyle(
                          22, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                    if (hasDiscount) ...[
                      const SizedBox(width: 6),
                      Text(
                        '₹${mrp.toStringAsFixed(0)}',
                        style: appTextStyle(
                          14,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          null,
                          TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),
                if (_effectiveUnitLabel.isNotEmpty && (_currentItem.variants == null || _currentItem.variants!.isEmpty))
                  Text(
                    _effectiveUnitLabel,
                    style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightsSection() {
    final highlights = _currentItem.highlights!
        .where((h) =>
            (h.key != null && h.key!.isNotEmpty) ||
            (h.value != null && h.value!.isNotEmpty))
        .toList();
    if (highlights.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Highlights',
          style: appTextStyle(15, FontWeight.w600, AppColors.primaryTextColor),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.borderColor),
            borderRadius: BorderRadius.circular(8),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: highlights.asMap().entries.map((entry) {
              final h = entry.value;
              final isLast = entry.key == highlights.length - 1;
              return Container(
                decoration: BoxDecoration(
                  border: isLast
                      ? null
                      : Border(
                          bottom: BorderSide(color: AppColors.borderColor),
                        ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Key column (grey background)
                      Container(
                        width: 120,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        color: AppColors.fieldColor,
                        child: Text(
                          h.key ?? '',
                          style: appTextStyle(
                              12, FontWeight.w600, AppColors.primaryTextColor),
                        ),
                      ),
                      // Vertical divider
                      Container(
                        width: 1,
                        color: AppColors.borderColor,
                      ),
                      // Value column
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          child: Text(
                            h.value ?? '',
                            style: appTextStyle(
                                12, FontWeight.w400, AppColors.darkGrey),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
