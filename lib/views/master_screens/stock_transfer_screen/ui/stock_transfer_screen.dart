import 'dart:async';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_transfer_history_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/stock_transfer_item_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/stock_transfer_screen/controller/stock_transfer_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

Future<void> _showQtyInputDialog(
  BuildContext context,
  num currentQty,
  num maxStock,
  void Function(num) onConfirm,
) async {
  final result = await showDialog<num>(
    context: context,
    builder: (_) => _QtyInputDialog(currentQty: currentQty, maxStock: maxStock),
  );
  if (result != null) onConfirm(result);
}

class _QtyInputDialog extends StatefulWidget {
  final num currentQty;
  final num maxStock;
  const _QtyInputDialog({required this.currentQty, required this.maxStock});

  @override
  State<_QtyInputDialog> createState() => _QtyInputDialogState();
}

class _QtyInputDialogState extends State<_QtyInputDialog> {
  late final TextEditingController _ctrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: '${widget.currentQty}');
    _ctrl.selection =
        TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
    _ctrl.addListener(_onChanged);
  }

  void _onChanged() {
    final v = num.tryParse(_ctrl.text);
    final hasError = v != null && v > widget.maxStock;
    final newError = hasError
        ? 'Cannot exceed available stock of ${widget.maxStock}'
        : null;
    if (newError != _errorText) {
      setState(() => _errorText = newError);
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final v = num.tryParse(_ctrl.text);
    if (v == null || v <= 0) return;
    if (v > widget.maxStock) {
      setState(() => _errorText =
          'Cannot exceed available stock of ${widget.maxStock}');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title:  Text(
        'Enter Quantity',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.primaryTextColor,
        ),
      ),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
        ],
        decoration: InputDecoration(
          hintText: 'Enter quantity',
          helperText: hasError ? null : 'Available stock: ${widget.maxStock}',
          helperStyle:
              const TextStyle(color: AppColors.primaryBlueColor, fontSize: 12),
          errorText: _errorText,
          errorStyle: const TextStyle(color: Colors.red, fontSize: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
                color: hasError ? Colors.red : AppColors.primaryBlueColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
                color: hasError ? Colors.red : AppColors.primaryBlueColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
                color: hasError ? Colors.red : AppColors.primaryBlueColor,
                width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
        onSubmitted: (_) => _confirm(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child:  Text('Cancel',
              style: TextStyle(color: AppColors.hintTextColor)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlueColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: _confirm,
          child: const Text('Update',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

class StockTransferScreen extends StatefulWidget {
  const StockTransferScreen({super.key});

  @override
  State<StockTransferScreen> createState() => _StockTransferScreenState();
}

class _StockTransferScreenState extends State<StockTransferScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;
  late StockTransferController _transferCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranches();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cache reference safely here — context is still valid
    _transferCtrl =
        Provider.of<StockTransferController>(context, listen: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    // Reset all data when leaving the screen (notify: false — tree is locked during dispose)
    _transferCtrl.resetData(notify: false);
    super.dispose();
  }

  Future<void> _loadBranches() async {
    final branchController =
        Provider.of<BranchController>(context, listen: false);
    // Always refresh branches
    await branchController.getBranches(context: context);
    if (!mounted) return;
    final ctrl =
        Provider.of<StockTransferController>(context, listen: false);
    // Always auto-select first branch and fetch items fresh
    if (branchController.branches.isNotEmpty) {
      ctrl.setFromBranch(branchController.branches.first);
      await ctrl.fetchItems(context: context, reset: true);
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final ctrl =
          Provider.of<StockTransferController>(context, listen: false);
      ctrl.loadMore(context: context);
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    final ctrl =
        Provider.of<StockTransferController>(context, listen: false);
    ctrl.onSearchChanged(query);
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ctrl.searchItems(context: context);
    });
  }

  void _showCartSheet() {
    final ctrl =
        Provider.of<StockTransferController>(context, listen: false);
    if (ctrl.toBranch == null) {
      NotifySnackBar.show(
          'Please select a To Store before transferring', SnackBarType.Fail);
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CartSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Stock Transfer',
        showBackButton: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_outlined,
                color: AppColors.primaryBlueColor),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const _HistorySheet(),
              );
            },
          ),
         ],
      ),
      body: Column(
        children: [
          // Store selectors
          _buildStoreSelectors(height, width),
          // Search
          _buildSearchBar(height, width),
          // Items list
          Expanded(
            child: Consumer<StockTransferController>(
              builder: (_, ctrl, __) {
                if (ctrl.fromBranch == null) {
                  return const Center(
                    child: Text('Please select a From Store to load items'),
                  );
                }
                if (ctrl.isLoading) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primaryBlueColor));
                }
                if (ctrl.items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 60,
                            color: AppColors.primaryBlueColor.withOpacity(0.4)),
                        const SizedBox(height: 12),
                        AppText(
                          text: 'No items found',
                          style: appTextStyle(15, FontWeight.w500,
                              AppColors.primaryTextColor),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(
                      horizontal: width * 0.04, vertical: height * 0.01),
                  itemCount: ctrl.items.length + (ctrl.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == ctrl.items.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primaryBlueColor)),
                      );
                    }
                    return _buildItemCard(ctrl.items[index], ctrl, height, width);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Consumer<StockTransferController>(
        builder: (_, ctrl, __) {
          if (ctrl.cart.isEmpty) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: _showCartSheet,
            backgroundColor: AppColors.primaryBlueColor,
            icon: const Icon(Icons.send_outlined, color: Colors.white),
            label: Text(
              'Transfer (${ctrl.cart.length})',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStoreSelectors(double height, double width) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          width * 0.04, height * 0.015, width * 0.04, height * 0.015),
      child: Consumer2<BranchController, StockTransferController>(
        builder: (_, branchCtrl, transferCtrl, __) {
          final branches = branchCtrl.branches;
          return Row(
            children: [
              Expanded(
                child: CustomDropdownWidget<GetBranchResponseModel>(
                  value: transferCtrl.fromBranch,
                  items: branches,
                  labelText: 'From Store',
                  hintText: 'Select',
                  isRequired: true,
                  itemDisplayName: (b) => b.branchName ?? 'Unknown',
                  onChanged: (branch) async {
                    transferCtrl.setFromBranch(branch);
                    _searchController.clear();
                    if (branch != null) {
                      await transferCtrl.fetchItems(
                          context: context, reset: true);
                    }
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.03),
                child: const Icon(Icons.arrow_forward,
                    color: AppColors.primaryBlueColor),
              ),
              Expanded(
                child: CustomDropdownWidget<GetBranchResponseModel>(
                  value: transferCtrl.toBranch,
                  items: branches
                      .where((b) => b.id != transferCtrl.fromBranch?.id)
                      .toList(),
                  labelText: 'To Store',
                  hintText: 'Select',
                  isRequired: true,
                  itemDisplayName: (b) => b.branchName ?? 'Unknown',
                  onChanged: (branch) {
                    transferCtrl.setToBranch(branch);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar(double height, double width) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          width * 0.04, 0, width * 0.04, height * 0.012),
      child: SearchFieldWidget(
        controller: _searchController,
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        backgroundColor: const Color(0xFFF5F6FA),
        hintText: 'Search items...',
        onChanged: _onSearchChanged,
        onClear: () {
          _searchController.clear();
          _onSearchChanged('');
        },
      ),
    );
  }

  Widget _buildItemCard(StockTransferItemModel item,
      StockTransferController ctrl, double height, double width) {
    if (item.variants.isNotEmpty) {
      return Card(
        margin: EdgeInsets.only(bottom: height * 0.012),
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 1,
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.symmetric(
                horizontal: width * 0.03, vertical: 4),
            childrenPadding: EdgeInsets.fromLTRB(
                width * 0.03, 0, width * 0.03, height * 0.01),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.inventory_2_outlined,
                  color: AppColors.primaryBlueColor, size: 20),
            ),
            title: AppText(
              text: item.itemName ?? '',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            subtitle: item.categoryName != null
                ? AppText(
                    text: item.categoryName!,
                    style: appTextStyle(12, FontWeight.w400, AppColors.hintTextColor),
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber[700],
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'VAR',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.expand_more, color: AppColors.primaryBlueColor),
              ],
            ),
            children: [
              const Divider(height: 1),
              // Variants (stock <= 0 shows name but no Add button)
              ...item.variants.map((v) {
                final qty = ctrl.cartQtyForItem(item.itemId,
                    variantId: v.variantId);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: v.variantName ?? '',
                              style: appTextStyle(13, FontWeight.w500,
                                  AppColors.primaryTextColor),
                            ),
                            AppText(
                              text: 'Stock: ${v.stock}',
                              style: appTextStyle(
                                  11, FontWeight.w400, AppColors.hintTextColor),
                            ),
                          ],
                        ),
                      ),
                      _buildQtyControl(
                        qty: qty,
                        maxStock: v.stock,
                        onAdd: () => ctrl.addToCart(item,
                            variantId: v.variantId,
                            variantName: v.variantName),
                        onRemove: () {
                          final idx = ctrl.cart.indexWhere((c) =>
                              c.item.itemId == item.itemId &&
                              c.variantId == v.variantId);
                          if (idx >= 0) ctrl.updateCartQty(idx, qty - 1);
                        },
                        onQtyTap: () {
                          final idx = ctrl.cart.indexWhere((c) =>
                              c.item.itemId == item.itemId &&
                              c.variantId == v.variantId);
                          if (idx >= 0) {
                            _showQtyInputDialog(
                                context, qty, v.stock,
                                (val) => ctrl.updateCartQty(idx, val));
                          }
                        },
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }

    // Simple item (no variants)
    final qty = ctrl.cartQtyForItem(item.itemId);
    return Card(
      margin: EdgeInsets.only(bottom: height * 0.012),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: width * 0.04, vertical: height * 0.014),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.inventory_2_outlined,
                  color: AppColors.primaryBlueColor, size: 22),
            ),
            SizedBox(width: width * 0.03),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: item.itemName ?? '',
                    style: appTextStyle(
                        14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  Row(
                    children: [
                      if (item.categoryName != null)
                        AppText(
                          text: item.categoryName!,
                          style: appTextStyle(
                              11, FontWeight.w400, AppColors.hintTextColor),
                        ),
                      if (item.categoryName != null)
                        AppText(
                          text: '  •  ',
                          style: appTextStyle(
                              11, FontWeight.w400, AppColors.hintTextColor),
                        ),
                      AppText(
                        text: 'Stock: ${item.stock}',
                        style: appTextStyle(
                            11, FontWeight.w400, AppColors.hintTextColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _buildQtyControl(
              qty: qty,
              maxStock: item.stock,
              onAdd: () => ctrl.addToCart(item),
              onRemove: () {
                final idx = ctrl.cart.indexWhere(
                    (c) => c.item.itemId == item.itemId && c.variantId == null);
                if (idx >= 0) ctrl.updateCartQty(idx, qty - 1);
              },
              onQtyTap: () {
                final idx = ctrl.cart.indexWhere(
                    (c) => c.item.itemId == item.itemId && c.variantId == null);
                if (idx >= 0) {
                  _showQtyInputDialog(
                      context, qty, item.stock,
                      (v) => ctrl.updateCartQty(idx, v));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQtyControl({
    required num qty,
    required num maxStock,
    required VoidCallback onAdd,
    required VoidCallback onRemove,
    required VoidCallback onQtyTap,
  }) {
    if (qty <= 0) {
      if (maxStock <= 0) return const SizedBox.shrink();
      return GestureDetector(
        onTap: onAdd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Add',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
        ),
      );
    }
    final atMax = qty >= maxStock;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _circleBtn(Icons.remove, onRemove),
        GestureDetector(
          onTap: onQtyTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 36),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                  color: AppColors.primaryBlueColor.withOpacity(0.25), width: 1),
            ),
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: appTextStyle(
                  14, FontWeight.w700, AppColors.primaryBlueColor),
            ),
          ),
        ),
        _circleBtnOptional(Icons.add, atMax ? null : onAdd),
      ],
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return _circleBtnOptional(icon, onTap);
  }

  Widget _circleBtnOptional(IconData icon, VoidCallback? onTap) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(
              color: enabled
                  ? AppColors.primaryBlueColor.withOpacity(0.3)
                  : Colors.grey.withOpacity(0.3),
              width: 1),
        ),
        child: Icon(icon,
            size: 16,
            color: enabled ? AppColors.primaryBlueColor : Colors.grey),
      ),
    );
  }
}

// ── Cart Bottom Sheet ──────────────────────────────────────────────────────────

class _CartSheet extends StatelessWidget {
  const _CartSheet();

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Container(
      height: height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Header
          Padding(
            padding:
                EdgeInsets.symmetric(horizontal: width * 0.05, vertical: 4),
            child: Row(
              children: [
                AppText(
                  text: 'Transfer Items',
                  style: appTextStyle(
                      17, FontWeight.w700, AppColors.primaryTextColor),
                ),
                const Spacer(),
                Consumer<StockTransferController>(
                  builder: (_, ctrl, __) {
                    return AppText(
                      text: '${ctrl.cart.length} item(s)',
                      style: appTextStyle(
                          13, FontWeight.w500, AppColors.hintTextColor),
                    );
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Cart items
          Expanded(
            child: Consumer<StockTransferController>(
              builder: (_, ctrl, __) {
                if (ctrl.cart.isEmpty) {
                  return Center(
                    child: AppText(
                      text: 'No items added',
                      style: appTextStyle(
                          14, FontWeight.w500, AppColors.hintTextColor),
                    ),
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.symmetric(
                      horizontal: width * 0.04, vertical: height * 0.01),
                  itemCount: ctrl.cart.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final cartItem = ctrl.cart[index];
                    return Padding(
                      padding:
                          EdgeInsets.symmetric(vertical: height * 0.012),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: cartItem.displayName,
                                  style: appTextStyle(13, FontWeight.w600,
                                      AppColors.primaryTextColor),
                                ),
                                AppText(
                                  text:
                                      'Available: ${cartItem.variantId != null ? cartItem.item.variants.firstWhere((v) => v.variantId == cartItem.variantId, orElse: () => StockTransferVariant(stock: 0, purchaseRate: 0)).stock : cartItem.item.stock}',
                                  style: appTextStyle(11, FontWeight.w400,
                                      AppColors.hintTextColor),
                                ),
                              ],
                            ),
                          ),
                          // Qty control
                          Row(
                            children: [
                              _circleBtn(
                                context,
                                Icons.remove,
                                () => ctrl.updateCartQty(
                                    index, cartItem.transferQty - 1),
                              ),
                              GestureDetector(
                                onTap: () {
                                  final maxStock = cartItem.variantId != null
                                      ? cartItem.item.variants
                                          .firstWhere(
                                            (v) => v.variantId == cartItem.variantId,
                                            orElse: () => StockTransferVariant(
                                                stock: 0, purchaseRate: 0),
                                          )
                                          .stock
                                      : cartItem.item.stock;
                                  _showQtyInputDialog(
                                    context,
                                    cartItem.transferQty,
                                    maxStock,
                                    (v) => ctrl.updateCartQty(index, v),
                                  );
                                },
                                child: Container(
                                  constraints:
                                      const BoxConstraints(minWidth: 36),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlueColor
                                        .withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: AppColors.primaryBlueColor
                                            .withOpacity(0.25),
                                        width: 1),
                                  ),
                                  child: Text(
                                    '${cartItem.transferQty}',
                                    textAlign: TextAlign.center,
                                    style: appTextStyle(14, FontWeight.w700,
                                        AppColors.primaryBlueColor),
                                  ),
                                ),
                              ),
                              _circleBtn(
                                context,
                                Icons.add,
                                () {
                                  final maxStock = cartItem.variantId != null
                                      ? cartItem.item.variants
                                          .firstWhere(
                                            (v) => v.variantId == cartItem.variantId,
                                            orElse: () => StockTransferVariant(
                                                stock: 0, purchaseRate: 0),
                                          )
                                          .stock
                                      : cartItem.item.stock;
                                  if (cartItem.transferQty < maxStock) {
                                    ctrl.updateCartQty(
                                        index, cartItem.transferQty + 1);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 20),
                            onPressed: () => ctrl.removeFromCart(index),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Submit button
          Consumer<StockTransferController>(
            builder: (_, ctrl, __) {
              return Padding(
                padding: EdgeInsets.fromLTRB(
                    width * 0.05, 8, width * 0.05, height * 0.03),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: ctrl.isSubmitting
                        ? null
                        : () async {
                            final success =
                                await ctrl.submitTransfer(context: context);
                            if (success && context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      disabledBackgroundColor:
                          AppColors.primaryBlueColor.withOpacity(0.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: ctrl.isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : AppText(
                            text: 'Submit Transfer',
                            style: appTextStyle(
                                15, FontWeight.w600, Colors.white),
                          ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(BuildContext context, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.primaryBlueColor.withOpacity(0.1),
          shape: BoxShape.circle,
          border: Border.all(
              color: AppColors.primaryBlueColor.withOpacity(0.3), width: 1),
        ),
        child: Icon(icon, size: 16, color: AppColors.primaryBlueColor),
      ),
    );
  }
}

// ── History Bottom Sheet ───────────────────────────────────────────────────────

class _HistorySheet extends StatefulWidget {
  const _HistorySheet();

  @override
  State<_HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<_HistorySheet> {
  GetBranchResponseModel? _selectedBranch;
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  bool _hasSearched = false;

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _displayDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _fromDate : _toDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme:  ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              onSurface: AppColors.primaryTextColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
          if (_toDate.isBefore(_fromDate)) _toDate = _fromDate;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  Future<void> _apply() async {
    if (_selectedBranch == null) {
      NotifySnackBar.show('Please select a branch', SnackBarType.Fail);
      return;
    }
    setState(() => _hasSearched = true);
    final ctrl =
        Provider.of<StockTransferController>(context, listen: false);
    await ctrl.fetchHistory(
      branchId: _selectedBranch!.id ?? 0,
      fromDate: _formatDate(_fromDate),
      toDate: _formatDate(_toDate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final branchCtrl = Provider.of<BranchController>(context, listen: false);

    return Container(
      height: height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title + Close
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: width * 0.05, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.history_outlined,
                    color: AppColors.primaryBlueColor, size: 22),
                const SizedBox(width: 8),
                AppText(
                  text: 'Transfer History',
                  style: appTextStyle(
                      17, FontWeight.w700, AppColors.primaryTextColor),
                ),
                const Spacer(),
                IconButton(
                  icon:  Icon(Icons.close, color: AppColors.hintTextColor),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Filters
          Padding(
            padding: EdgeInsets.fromLTRB(
                width * 0.05, height * 0.015, width * 0.05, height * 0.01),
            child: Column(
              children: [
                // Branch dropdown
                CustomDropdownWidget<GetBranchResponseModel>(
                  value: _selectedBranch,
                  items: branchCtrl.branches,
                  labelText: 'Branch',
                  hintText: 'Select branch',
                  isRequired: true,
                  itemDisplayName: (b) => b.branchName ?? 'Unknown',
                  onChanged: (b) => setState(() => _selectedBranch = b),
                ),
                SizedBox(height: height * 0.012),
                // Date row
                Row(
                  children: [
                    Expanded(
                      child: _DatePickerField(
                        label: 'From Date',
                        value: _displayDate(_fromDate),
                        onTap: () => _pickDate(true),
                      ),
                    ),
                    SizedBox(width: width * 0.03),
                    Expanded(
                      child: _DatePickerField(
                        label: 'To Date',
                        value: _displayDate(_toDate),
                        onTap: () => _pickDate(false),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.015),
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: AppColors.primaryBlueColor),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: AppText(
                          text: 'Cancel',
                          style: appTextStyle(14, FontWeight.w600,
                              AppColors.primaryBlueColor),
                        ),
                      ),
                    ),
                    SizedBox(width: width * 0.03),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _apply,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlueColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding:
                              const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: AppText(
                          text: 'Apply',
                          style: appTextStyle(
                              14, FontWeight.w600, Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Results
          Expanded(
            child: Consumer<StockTransferController>(
              builder: (_, ctrl, __) {
                if (ctrl.isLoadingHistory) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryBlueColor),
                  );
                }
                if (!_hasSearched) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history_outlined,
                            size: 52,
                            color:
                                AppColors.primaryBlueColor.withOpacity(0.3)),
                        const SizedBox(height: 12),
                        AppText(
                          text: 'Select filters and tap Apply',
                          style: appTextStyle(14, FontWeight.w500,
                              AppColors.hintTextColor),
                        ),
                      ],
                    ),
                  );
                }
                if (ctrl.history.isEmpty) {
                  return Center(
                    child: AppText(
                      text: 'No transfers found',
                      style: appTextStyle(
                          14, FontWeight.w500, AppColors.hintTextColor),
                    ),
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.symmetric(
                      horizontal: width * 0.04, vertical: height * 0.01),
                  itemCount: ctrl.history.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 8),
                  itemBuilder: (_, i) =>
                      _HistoryCard(transfer: ctrl.history[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _DatePickerField(
      {required this.label,
      required this.value,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
              color: AppColors.primaryBlueColor.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:  TextStyle(
                          fontSize: 11,
                          color: AppColors.hintTextColor)),
                  const SizedBox(height: 2),
                  Text(value,
                      style:  TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryTextColor)),
                ],
              ),
            ),
            const Icon(Icons.calendar_today_outlined,
                size: 16, color: AppColors.primaryBlueColor),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final StockTransferHistoryModel transfer;
  const _HistoryCard({required this.transfer});

  @override
  Widget build(BuildContext context) {
    final date = transfer.transferDate != null
        ? DateTime.tryParse(transfer.transferDate!)
        : null;
    final dateStr = date != null
        ? '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
        : '';

    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: transfer.transferNo ?? 'ST#${transfer.id}',
                      style: appTextStyle(
                          14, FontWeight.w700, AppColors.primaryTextColor),
                    ),
                    AppText(
                      text: dateStr,
                      style: appTextStyle(
                          11, FontWeight.w400, AppColors.hintTextColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.store_outlined,
                    size: 13, color: AppColors.primaryBlueColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${transfer.fromBranchName ?? '-'}  →  ${transfer.toBranchName ?? '-'}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryBlueColor,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 6),
            ...transfer.items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined,
                          size: 14,
                          color: AppColors.primaryBlueColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.variantName != null
                              ? '${item.itemName} (${item.variantName})'
                              : item.itemName ?? '',
                          style:  TextStyle(
                              fontSize: 13,
                              color: AppColors.primaryTextColor,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Qty: ${item.quantity}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryBlueColor,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

