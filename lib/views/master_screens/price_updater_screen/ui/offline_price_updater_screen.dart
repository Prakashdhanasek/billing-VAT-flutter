import 'dart:async';

import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/price_updater_screen/controller/offline_price_updater_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OfflinePriceUpdaterScreen extends StatefulWidget {
  const OfflinePriceUpdaterScreen({super.key});

  @override
  State<OfflinePriceUpdaterScreen> createState() =>
      _OfflinePriceUpdaterScreenState();
}

class _OfflinePriceUpdaterScreenState
    extends State<OfflinePriceUpdaterScreen> {
  final ScrollController _categoryScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  OfflinePriceUpdaterController? _priceController;

  // ── Rate controller registry ──────────────────────────────────────
  final Map<String, TextEditingController> _rateControllers = {};
  final Map<String, double> _originalRates = {};
  int _changedCount = 0;

  // Key helpers  (item-only: 'i_id', variant: 'v_id')
  String _itemKey(int itemId) => 'i_$itemId';
  String _variantKey(int variantId) => 'v_$variantId';

  TextEditingController _getCtrl(String key, double original) {
    if (!_rateControllers.containsKey(key)) {
      final ctrl = TextEditingController(text: _fmt(original));
      _originalRates[key] = original;
      ctrl.addListener(_recountChanged);
      _rateControllers[key] = ctrl;
    }
    return _rateControllers[key]!;
  }

  void _recountChanged() {
    int count = 0;
    for (final key in _rateControllers.keys) {
      final entered = double.tryParse(_rateControllers[key]!.text);
      if (entered != null && entered != (_originalRates[key] ?? 0.0)) count++;
    }
    if (count != _changedCount) setState(() => _changedCount = count);
  }

  void _disposeRateControllers() {
    for (final ctrl in _rateControllers.values) {
      ctrl.dispose();
    }
    _rateControllers.clear();
    _originalRates.clear();
    _changedCount = 0;
  }

  void _resetRateControllers() {
    _disposeRateControllers();
    if (mounted) setState(() {});
  }

  String _fmt(double r) =>
      r % 1 == 0 ? r.toInt().toString() : r.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final controller =
          Provider.of<OfflinePriceUpdaterController>(context, listen: false);
      _priceController = controller;
      controller.resetData();
      await controller.loadCategories();
      if (!mounted) return;
      _resetRateControllers();
      await controller.loadItems();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _categoryScrollController.dispose();
    _disposeRateControllers();
    _priceController?.resetData(notify: false);
    super.dispose();
  }

  // ── Update pressed ────────────────────────────────────────────────
  Future<void> _onUpdatePressed() async {
    final controller =
        Provider.of<OfflinePriceUpdaterController>(context, listen: false);

    final List<Map<String, dynamic>> payload = [];

    for (final row in controller.items) {
      String key;
      if (row.variant != null) {
        key = _variantKey(row.variant!.id);
      } else {
        key = _itemKey(row.item.id);
      }
      final ctrl = _rateControllers[key];
      if (ctrl == null) continue;
      final newRate = double.tryParse(ctrl.text);
      if (newRate == null) continue;
      if (newRate == (_originalRates[key] ?? 0.0)) continue;

      if (row.variant != null) {
        payload.add({
          'itemId': row.item.id,
          'variantId': row.variant!.id,
          'saleRate': newRate,
        });
      } else {
        payload.add({
          'itemId': row.item.id,
          'variantId': null,
          'saleRate': newRate,
        });
      }
    }

    if (payload.isEmpty) {
      NotifySnackBar.show('No changes to update');
      return;
    }

    final success = await controller.updateSaleRates(payload);
    if (!mounted) return;
    if (success) {
      NotifySnackBar.show('Prices updated successfully', SnackBarType.Success);
      _resetRateControllers();
      await controller.loadItems();
    } else {
      NotifySnackBar.show('Update failed. Please try again.', SnackBarType.Fail);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OfflinePriceUpdaterController>(
      builder: (context, controller, _) {
        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: CustomAppBar(title: 'Price Updater'),
          bottomNavigationBar: _buildUpdateButton(controller),
          body: Column(
            children: [
              _buildCategoryRow(controller),
              _buildSearchField(controller),
              Expanded(child: _buildItemList(controller)),
            ],
          ),
        );
      },
    );
  }

  // ── Bottom Update button ──────────────────────────────────────────
  Widget _buildUpdateButton(OfflinePriceUpdaterController controller) {
    final hasChanges = _changedCount > 0;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed:
                (hasChanges && !controller.isUpdating) ? _onUpdatePressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              disabledBackgroundColor: Colors.grey.shade300,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: controller.isUpdating
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : Text(
                    hasChanges ? 'Update ($_changedCount)' : 'Update',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  // ── Category row ──────────────────────────────────────────────────
  Widget _buildCategoryRow(OfflinePriceUpdaterController controller) {
    if (controller.isCategoriesLoading) {
      return Container(
        height: 48,
        color: Colors.white,
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            offset: const Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: ListView.builder(
        controller: _categoryScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: controller.categories.where((c) => c.categoryCode != 'ALL').length + 1, // +1 for "All"
        itemBuilder: (context, index) {
          final filteredCategories =
              controller.categories.where((c) => c.categoryCode != 'ALL').toList();
          final isAll = index == 0;
          final isSelected = controller.selectedCategoryIndex == index;
          final label = isAll
              ? 'All'
              : (filteredCategories[index - 1].categoryName);
          final categoryId =
              isAll ? null : filteredCategories[index - 1].id;

          return Center(
            child: GestureDetector(
              onTap: () {
                _resetRateControllers();
                controller.selectCategory(
                  index: index,
                  categoryId: categoryId,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryBlueColor
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Search field ──────────────────────────────────────────────────
  Widget _buildSearchField(OfflinePriceUpdaterController controller) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: TextField(
        controller: _searchController,
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          hintText: 'Search items...',
          hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          prefixIcon:
              Icon(Icons.search, color: Colors.grey.shade400, size: 20),
          suffixIcon: controller.searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _debounce?.cancel();
                    _resetRateControllers();
                    controller.searchItems('');
                  },
                  child: Icon(Icons.close,
                      color: Colors.grey.shade400, size: 18),
                )
              : null,
          filled: true,
          fillColor: Colors.grey.shade100,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: const BorderSide(
                color: AppColors.primaryBlueColor, width: 1.5),
          ),
        ),
        onChanged: (value) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), () {
            if (!mounted) return;
            _resetRateControllers();
            controller.searchItems(value);
          });
        },
      ),
    );
  }

  // ── Item list ─────────────────────────────────────────────────────
  Widget _buildItemList(OfflinePriceUpdaterController controller) {
    if (controller.isItemsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text('No items found',
                style:
                    appTextStyle(14, FontWeight.w500, Colors.grey.shade500)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _resetRateControllers();
        await controller.loadCategories();
        await controller.loadItems();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _groupItems(controller.items).length,
        itemBuilder: (context, index) {
          final group = _groupItems(controller.items)[index];
          final hasVariants =
              group.length > 1 || group.first.variant != null;
          return hasVariants
              ? _buildVariantCard(group)
              : _buildSimpleCard(group.first);
        },
      ),
    );
  }

  /// Groups flat [OfflinePriceItem] list by item id.
  List<List<OfflinePriceItem>> _groupItems(List<OfflinePriceItem> items) {
    final map = <int, List<OfflinePriceItem>>{};
    for (final row in items) {
      map.putIfAbsent(row.item.id, () => []).add(row);
    }
    return map.values.toList();
  }

  // ── Simple card (no variants) ─────────────────────────────────────
  Widget _buildSimpleCard(OfflinePriceItem row) {
    final key = _itemKey(row.item.id);
    final ctrl = _getCtrl(key, row.currentSalesRate);
    final name = row.item.itemName;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _buildAvatar(name, salesInclusive: row.item.salesInclusive),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('₹${_fmt(row.currentSalesRate)}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade500)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildRateInput(ctrl),
          ],
        ),
      ),
    );
  }

  // ── Variant card (ExpansionTile) ──────────────────────────────────
  Widget _buildVariantCard(List<OfflinePriceItem> group) {
    final name = group.first.item.itemName;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      clipBehavior: Clip.hardEdge,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: EdgeInsets.zero,
          leading:
              _buildAvatar(name, salesInclusive: group.first.item.salesInclusive),
          title: Row(
            children: [
              Expanded(
                child: Text(name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.shade600,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text('Var',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ],
          ),
          children: [
            Divider(height: 1, color: Colors.grey.shade100),
            ...group.map((row) => _buildVariantRow(row)),
          ],
        ),
      ),
    );
  }

  // ── Variant row ───────────────────────────────────────────────────
  Widget _buildVariantRow(OfflinePriceItem row) {
    final key = row.variant != null
        ? _variantKey(row.variant!.id)
        : _itemKey(row.item.id);
    final ctrl = _getCtrl(key, row.currentSalesRate);
    final variantLabel =
        row.variant?.name.isNotEmpty == true ? row.variant!.name : row.item.itemName;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 56),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(variantLabel,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                const SizedBox(height: 3),
                Text('₹${_fmt(row.currentSalesRate)}',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _buildRateInput(ctrl),
        ],
      ),
    );
  }

  // ── Avatar ────────────────────────────────────────────────────────
  Widget _buildAvatar(String name, {required bool salesInclusive}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primaryBlueColor,
                AppColors.primaryBlueColor.withOpacity(0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'N',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: salesInclusive ? AppColors.green : AppColors.lightRed,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              salesInclusive ? 'INC' : 'EXC',
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Rate input ────────────────────────────────────────────────────
  Widget _buildRateInput(TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'New Sale Rate',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 90,
          height: 36,
          child: TextField(
            controller: ctrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryBlueColor,
            ),
            decoration: InputDecoration(
              prefixText: '₹',
              prefixStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryBlueColor,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              filled: true,
              fillColor: AppColors.primaryBlueColor.withOpacity(0.07),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                    color: AppColors.primaryBlueColor, width: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
