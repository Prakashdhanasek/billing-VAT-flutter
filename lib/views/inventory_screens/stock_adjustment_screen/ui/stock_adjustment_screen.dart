import 'dart:async';

import 'package:accounting_flutter/model/request_model/master_request_model/categories_items_response_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/inventory_screens/stock_adjustment_screen/controller/stock_adjustment_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class StockAdjustmentScreen extends StatefulWidget {
  const StockAdjustmentScreen({super.key});

  @override
  State<StockAdjustmentScreen> createState() => _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends State<StockAdjustmentScreen> {
  final ScrollController _itemScrollController = ScrollController();
  final ScrollController _categoryScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  StockAdjustmentController? _adjustController;

  // ── Stock qty controller registry ─────────────────────────────────
  final Map<String, TextEditingController> _stockControllers = {};
  final Map<String, double> _originalStocks = {};
  int _changedCount = 0;

  String _itemKey(int itemId) => 'i_$itemId';
  String _variantKey(int variantId) => 'v_$variantId';
  String _baseVariantKey(int itemId) => 'i_${itemId}_v0';

  TextEditingController _getCtrl(String key, double original) {
    if (!_stockControllers.containsKey(key)) {
      final ctrl = TextEditingController(text: '');
      _originalStocks[key] = original;
      ctrl.addListener(_recountChanged);
      _stockControllers[key] = ctrl;
    }
    return _stockControllers[key]!;
  }

  void _recountChanged() {
    int count = 0;
    for (final key in _stockControllers.keys) {
      final text = _stockControllers[key]!.text.trim();
      if (text.isNotEmpty && double.tryParse(text) != null) {
        count++;
      }
    }
    if (count != _changedCount) {
      setState(() => _changedCount = count);
    }
  }

  void _disposeStockControllers() {
    for (final ctrl in _stockControllers.values) {
      ctrl.dispose();
    }
    _stockControllers.clear();
    _originalStocks.clear();
    _changedCount = 0;
  }

  void _resetStockControllers() {
    _disposeStockControllers();
    if (mounted) setState(() {});
  }

  String _fmtStock(double s) =>
      s % 1 == 0 ? s.toInt().toString() : s.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    _itemScrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final controller =
          Provider.of<StockAdjustmentController>(context, listen: false);
      _adjustController = controller;
      final branchController =
          Provider.of<BranchController>(context, listen: false);

      controller.resetData();

      await branchController.getBranches(context: context);
      if (!mounted) return;

      if (branchController.branches.isNotEmpty) {
        controller.setSelectedBranchId(branchController.branches.first.id);
      }

      await controller.fetchCategories(context: context);
      if (!mounted) return;
      _resetStockControllers();
      await controller.fetchItems(context: context, categoryId: 0);
    });
  }

  void _onScroll() {
    if (_itemScrollController.position.pixels >=
        _itemScrollController.position.maxScrollExtent - 200) {
      final controller =
          Provider.of<StockAdjustmentController>(context, listen: false);
      if (controller.hasNextPage && !controller.isItemsLoading) {
        controller.fetchItems(
          context: context,
          categoryId: controller.selectedCategoryId,
          loadMore: true,
        );
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _itemScrollController.removeListener(_onScroll);
    _itemScrollController.dispose();
    _categoryScrollController.dispose();
    _disposeStockControllers();
    _adjustController?.resetData(notify: false);
    super.dispose();
  }

  // ── Update API call ───────────────────────────────────────────────
  Future<void> _onUpdatePressed() async {
    final controller =
        Provider.of<StockAdjustmentController>(context, listen: false);
    final items = controller.items;

    final List<Map<String, dynamic>> payload = [];

    for (final item in items) {
      final hasVariants = item.variantType == 2 &&
          item.variants != null &&
          item.variants!.isNotEmpty;

      if (hasVariants) {
        for (final v in item.variants!) {
          final key =
              v.id == 0 ? _baseVariantKey(item.id!) : _variantKey(v.id!);
          final ctrl = _stockControllers[key];
          if (ctrl == null) continue;
          final text = ctrl.text.trim();
          if (text.isEmpty) continue;
          final newStock = double.tryParse(text);
          if (newStock == null) continue;
          payload.add({
            'itemId': v.id == 0 ? item.id : null,
            'variantId': v.id == 0 ? null : v.id,
            'newQuantity': newStock,
          });

        }
      } else {
        final key = _itemKey(item.id!);
        final ctrl = _stockControllers[key];
        if (ctrl == null) continue;
        final text = ctrl.text.trim();
        if (text.isEmpty) continue;
        final newStock = double.tryParse(text);
        if (newStock == null) continue;
        payload.add({
          'itemId': item.id,
          'variantId': null,
          'newQuantity': newStock,
        });
      }
    }

    if (payload.isEmpty) {
      NotifySnackBar.show('No changes to update');
      return;
    }

    final success = await controller.updateStock(
      context: context,
      items: payload,
    );

    if (!mounted) return;
    if (success) {
      NotifySnackBar.show('Stock updated successfully', SnackBarType.Success);
      _resetStockControllers();
      await controller.fetchItems(
        context: context,
        categoryId: controller.selectedCategoryId,
      );
    } else {
      NotifySnackBar.show('Update failed. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<StockAdjustmentController, BranchController>(
      builder: (context, controller, branchController, _) {
        final categories = controller.categories;
        final items = controller.items;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: CustomAppBar(
            title: 'Stock Adjustment',
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: controller.selectedBranchId,
                    isDense: true,
                    hint: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.store_rounded,
                            size: 16, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          'Branch',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    icon: Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.grey.shade600, size: 18),
                    selectedItemBuilder: (_) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.store_rounded,
                                size: 16, color: AppColors.primaryBlueColor),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: branchController.branches.map((branch) {
                      return DropdownMenuItem<int>(
                        value: branch.id,
                        child: Text(
                          branch.branchName ?? 'Branch',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      controller.setSelectedBranchId(value);
                      _resetStockControllers();
                      controller.fetchCategories(context: context).then((_) {
                        if (!mounted) return;
                        controller.fetchItems(context: context, categoryId: 0);
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildUpdateButton(controller),
          body: Column(
            children: [
              _buildCategoryRow(context, controller, categories),
              _buildSearchField(context, controller),
              Expanded(child: _buildItemList(context, controller, items)),
            ],
          ),
        );
      },
    );
  }

  // ── Update bottom button ──────────────────────────────────────────
  Widget _buildUpdateButton(StockAdjustmentController controller) {
    final hasChanges = _changedCount > 0;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: (hasChanges && !controller.isUpdating)
                ? _onUpdatePressed
                : null,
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
                    hasChanges
                        ? 'Update Stock ($_changedCount)'
                        : 'Update Stock',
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

  Widget _buildSearchField(
    BuildContext context,
    StockAdjustmentController controller,
  ) {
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
                    _resetStockControllers();
                    controller.searchItems(context: context, query: '');
                  },
                  child:
                      Icon(Icons.close, color: Colors.grey.shade400, size: 18),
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
            _resetStockControllers();
            controller.searchItems(context: context, query: value);
          });
        },
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    StockAdjustmentController controller,
    List categories,
  ) {
    if (controller.isCategoriesLoading) {
      return Container(
        height: 48,
        color: Colors.white,
        child: const Center(
          child: SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final filteredCategories =
        categories.where((c) => c.categoryCode != 'ALL').toList();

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
        itemCount: filteredCategories.length + 1,
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final isSelected = controller.selectedCategoryIndex == index;
          final label = isAll
              ? 'All'
              : (filteredCategories[index - 1].categoryName ?? 'Category');
          final categoryId =
              isAll ? 0 : (filteredCategories[index - 1].id ?? 0);

          return Center(
            child: GestureDetector(
              onTap: () {
                _resetStockControllers();
                controller.selectCategory(
                  index: index,
                  categoryId: categoryId,
                  context: context,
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

  Widget _buildItemList(
    BuildContext context,
    StockAdjustmentController controller,
    List items,
  ) {
    if (controller.isItemsLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (items.isEmpty && !controller.isItemsLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No items found',
              style: appTextStyle(14, FontWeight.w500, Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _resetStockControllers();
        await controller.fetchCategories(context: context);
        await controller.fetchItems(
          context: context,
          categoryId: controller.selectedCategoryId,
        );
      },
      child: ListView.builder(
        controller: _itemScrollController,
        padding: const EdgeInsets.all(12),
        itemCount: items.length + (controller.hasNextPage ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _buildItemCard(items[index] as Items);
        },
      ),
    );
  }

  Widget _buildItemCard(Items item) {
    final name = item.itemName ?? 'Item';
    final hasVariants = item.variantType == 2 &&
        item.variants != null &&
        item.variants!.isNotEmpty;
    return hasVariants
        ? _buildVariantCard(item, name)
        : _buildSimpleCard(item, name);
  }

  // ── Simple card ───────────────────────────────────────────────────
  Widget _buildSimpleCard(Items item, String name) {
    final currentStock = item.stock ?? 0.0;
    final key = _itemKey(item.id!);
    final ctrl = _getCtrl(key, currentStock);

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
            _buildAvatar(name, salesInclusive: item.salesInclusive),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stock : ${_fmtStock(currentStock)}',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildStockInput(ctrl),
          ],
        ),
      ),
    );
  }

  // ── Stock qty input ───────────────────────────────────────────────
  Widget _buildStockInput(TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          'New Stock Qty',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500),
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
                color: AppColors.primaryBlueColor),
            decoration: InputDecoration(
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

  // ── Variant card (yellow badge + expansion) ───────────────────────
  Widget _buildVariantCard(Items item, String name) {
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
          leading: _buildAvatar(name, salesInclusive: item.salesInclusive),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.shade600,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Var',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
              ),
            ],
          ),
          children: [
            Divider(height: 1, color: Colors.grey.shade100),
            ...item.variants!.map((v) => _buildVariantRow(v, item.id!)),
          ],
        ),
      ),
    );
  }

  // ── Variant row ───────────────────────────────────────────────────
  Widget _buildVariantRow(ItemVariant variant, int itemId) {
    final key =
        variant.id == 0 ? _baseVariantKey(itemId) : _variantKey(variant.id!);
    final currentStock = variant.stock ?? 0.0;
    final ctrl = _getCtrl(key, currentStock);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 56),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  variant.name ?? '',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87),
                ),
                const SizedBox(height: 3),
                Text(
                  'Stock : ${_fmtStock(currentStock)}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _buildStockInput(ctrl),
        ],
      ),
    );
  }

  // ── Avatar (gradient + INC/EXC badge) ────────────────────────────
  Widget _buildAvatar(String name, {bool? salesInclusive}) {
    final isInclusive = salesInclusive ?? true;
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
              name.isNotEmpty ? name[0].toUpperCase() : 'I',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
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
              color: isInclusive ? AppColors.green : AppColors.lightRed,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              isInclusive ? 'INC' : 'EXC',
              style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

