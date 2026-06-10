import 'dart:io';
import 'package:accounting_flutter/model/request_model/master_request_model/add_vender_request_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/vender_screen/controller/vender_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_success_screen.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Right-side cart panel for tablet landscape Purchase Order POS view.
/// Contains ALL functionality from GeneratePurchaseOrderScreen:
/// vendor selection, editable item fields, remarks, and submit.
class PurchaseOrderTabletCartPanel extends StatefulWidget {
  final int? selectedBranchId;

  const PurchaseOrderTabletCartPanel({
    super.key,
    this.selectedBranchId,
  });

  @override
  State<PurchaseOrderTabletCartPanel> createState() =>
      _PurchaseOrderTabletCartPanelState();
}

class _PurchaseOrderTabletCartPanelState
    extends State<PurchaseOrderTabletCartPanel> {
  String? _selectedVendor;
  final TextEditingController _remarksController = TextEditingController();
  final Set<int> _expandedItems = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = context.read<PurchaseOrderController>();
      await controller.fetchAllVendor(context: context);
      final vendors = controller.getAllVendor;
      final defaultVendor =
          vendors.where((v) => v.vendorName == 'Default').firstOrNull ??
              (vendors.isNotEmpty ? vendors.first : null);
      if (defaultVendor?.vendorName != null && mounted) {
        setState(() {
          _selectedVendor = defaultVendor!.vendorName;
        });
      }
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  String _getImageUrl(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return '';
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'))
      return imageUrl;
    if (imageUrl.startsWith('/data/') ||
        imageUrl.startsWith('/storage/') ||
        imageUrl.contains('/cache/') ||
        imageUrl.contains('/app_flutter/')) return imageUrl;
    if (imageUrl.startsWith('/')) return '${ApiEndpoint.baseUrl}$imageUrl';
    return '${ApiEndpoint.baseUrl}/$imageUrl';
  }

  static bool _isLocalFile(String path) {
    return path.startsWith('/data/') ||
        path.startsWith('/storage/') ||
        path.contains('/cache/') ||
        path.contains('/app_flutter/') ||
        (!path.startsWith('http://') &&
            !path.startsWith('https://') &&
            !path.startsWith('/'));
  }

  void _showQuickAddVendorDialog() {
    final vendorNameController = TextEditingController();
    final contactController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person_add_rounded,
                    color: AppColors.primaryBlueColor, size: 22),
              ),
              const SizedBox(width: 12),
              AppText(
                  text: "Quick Add Vendor",
                  style: appTextStyle(
                      17, FontWeight.w700, AppColors.primaryTextColor)),
            ],
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(
                    label: 'Vendor Name',
                    controller: vendorNameController,
                    hint: 'Enter vendor name',
                    icon: Icons.store_outlined,
                    isRequired: true,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null),
                const SizedBox(height: 14),
                _dialogField(
                    label: 'Contact Person',
                    controller: contactController,
                    hint: 'Enter contact person',
                    icon: Icons.person_outline),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                  text: "Cancel",
                  style: appTextStyle(
                      14, FontWeight.w600, AppColors.mediumGrey)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext);
                  final venderCtrl = context.read<VenderController>();
                  await venderCtrl.addVendor(
                    context: context,
                    vendorData: AddVenderRequestModel(
                      vendorName: vendorNameController.text.trim(),
                      contactPerson:
                          contactController.text.trim().isNotEmpty
                              ? contactController.text.trim()
                              : null,
                    ),
                  );
                  final poCtrl = context.read<PurchaseOrderController>();
                  await poCtrl.fetchAllVendor(context: context);
                  if (mounted) {
                    final newVendor = poCtrl.getAllVendor
                        .where((v) =>
                            v.vendorName ==
                            vendorNameController.text.trim())
                        .firstOrNull;
                    setState(() {
                      _selectedVendor = newVendor?.vendorName;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12)),
              child: AppText(
                  text: "Add Vendor",
                  style:
                      appTextStyle(14, FontWeight.w700, Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Widget _dialogField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isRequired = false,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          AppText(
              text: label,
              style: appTextStyle(
                  12, FontWeight.w500, AppColors.hintTextColor)),
          if (isRequired)
            const Text(' *',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.red)),
        ]),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20, color: AppColors.mediumGrey),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                    color: AppColors.primaryBlueColor, width: 1.5)),
          ),
        ),
      ],
    );
  }

  Future<void> _submitPurchaseOrder(
      PurchaseOrderController controller, int vendorId) async {
    if (widget.selectedBranchId == null) {
      NotifySnackBar.show('Branch not selected', SnackBarType.Fail);
      return;
    }

    final purchaseOrderItems = controller.cart.entries.map((entry) {
      final cartItem = entry.value;
      final variantType = cartItem.item.variantType ?? 0;
      final Map<String, dynamic> orderItem = {
        'itemId': cartItem.item.id,
        'quantity': cartItem.quantity,
        'rate': cartItem.purchaseRate,
        'saleRate': cartItem.saleRate,
        'mrp': cartItem.mrp,
        'discountPercent': cartItem.discount,
        'saleTaxInclusive': cartItem.item.salesInclusive ?? true,
        'purchaseTaxInclusive': cartItem.isPurchaseInclusive,
      };
      if (variantType == 2 && cartItem.variantId != null) {
        orderItem['variantId'] = cartItem.variantId;
      }
      if (cartItem.multiplier != null) {
        orderItem['multiplier'] = cartItem.multiplier;
      }
      if (cartItem.variantName != null) {
        orderItem['variantName'] = cartItem.variantName;
      }
      return orderItem;
    }).toList();

    final orderId = await controller.addPurchaseOrder(
      context: context,
      branchId: widget.selectedBranchId!,
      vendorId: vendorId,
      orderDate: DateTime.now(),
      subTotal: controller.totalGrossAmount,
      taxAmount: controller.totalTax,
      discountAmount: controller.totalDiscount,
      grandTotal: controller.totalAmount,
      remarks: _remarksController.text,
      purchaseOrderItems: purchaseOrderItems,
    );

    if (controller.errorMessage == null && orderId != null) {
      controller.clearCart();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PurchaseOrderSuccessScreen(purchaseOrderId: orderId),
          ),
          (r) => r.isFirst,
        );
      }
    } else {
      NotifySnackBar.show(
          'Failed to create purchase order', SnackBarType.Fail);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PurchaseOrderController>(
      builder: (context, controller, child) {
        final grossAmount = controller.totalGrossAmount;
        final taxAmount = controller.totalTax;
        final total = controller.totalAmount;
        final discount = controller.totalDiscount;

        int? selectedVendorId;
        if (_selectedVendor != null) {
          selectedVendorId = controller.getAllVendor
              .where((v) => v.vendorName == _selectedVendor)
              .firstOrNull
              ?.id;
        }

        final isSubmitEnabled = selectedVendorId != null &&
            controller.cart.isNotEmpty &&
            widget.selectedBranchId != null;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border:
                Border(left: BorderSide(color: Colors.grey.shade200, width: 1)),
          ),
          child: Column(
            children: [
              _buildHeader(controller),
              Expanded(
                child: controller.cart.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_cart_outlined,
                                size: 48, color: Colors.grey.shade300),
                            const SizedBox(height: 8),
                            AppText(
                                text: "Add items to cart",
                                style: appTextStyle(14, FontWeight.w500,
                                    AppColors.hintTextColor)),
                          ],
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.fromLTRB(12, 10, 12, 0),
                            itemCount: controller.cart.length,
                            separatorBuilder: (_, __) =>
                                Divider(color: Colors.grey.shade200),
                            itemBuilder: (context, index) {
                              final entry = controller.cart.entries
                                  .elementAt(index);
                              return _buildCartItemTile(
                                  controller, entry.key, entry.value);
                            },
                          ),
                          const SizedBox(height: 12),
                          Divider(color: Colors.grey.shade200, height: 1),
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: _buildRemarksSection(),
                          ),
                        ],
                      ),
              ),
              _buildFooter(grossAmount, taxAmount, total, discount,
                  isSubmitEnabled, controller, selectedVendorId),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(PurchaseOrderController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
              bottom: BorderSide(color: Colors.grey.shade200, width: 1))),
      child: Row(
        children: [
          AppText(
              text: "Order Summary",
              style: appTextStyle(
                  14, FontWeight.w700, AppColors.primaryTextColor)),
          const Spacer(),
          GestureDetector(
            onTap: _showQuickAddVendorDialog,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.primaryBlueColor.withOpacity(0.3)),
              ),
              child: const Icon(Icons.person_add_rounded,
                  size: 16, color: AppColors.primaryBlueColor),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _selectedVendor != null
                  ? AppColors.primaryBlueColor.withOpacity(0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
              border: _selectedVendor != null
                  ? Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.3))
                  : null,
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedVendor,
                isDense: true,
                hint: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text("Vendor",
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600)),
                  ],
                ),
                icon: Icon(Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: _selectedVendor != null
                        ? AppColors.primaryBlueColor
                        : Colors.grey.shade600),
                selectedItemBuilder: (context) => controller.getAllVendor
                    .map((v) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_rounded,
                                size: 14,
                                color: AppColors.primaryBlueColor),
                            const SizedBox(width: 4),
                            ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 80),
                              child: Text(v.vendorName ?? '',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primaryBlueColor),
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ))
                    .toList(),
                items: controller.getAllVendor
                    .where((v) =>
                        v.vendorName != null && v.vendorName!.isNotEmpty)
                    .map((v) => DropdownMenuItem<String>(
                          value: v.vendorName,
                          child: Text(v.vendorName ?? '',
                              style: const TextStyle(fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedVendor = value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemTile(PurchaseOrderController controller, int cartKey,
      PurchaseOrderCartItem cartItem) {
    final item = cartItem.item;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8)),
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _isLocalFile(_getImageUrl(item.imageUrl))
                            ? Image.file(
                                File(_getImageUrl(item.imageUrl)),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                    Icons.inventory_2_outlined,
                                    size: 16,
                                    color: Colors.grey.shade400))
                            : CachedNetworkImage(
                                imageUrl: _getImageUrl(item.imageUrl),
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Icon(
                                    Icons.inventory_2_outlined,
                                    size: 16,
                                    color: Colors.grey.shade400)))
                    : Icon(Icons.inventory_2_outlined,
                        size: 16, color: Colors.grey.shade400),
              ),
              const SizedBox(width: 8),
              Expanded(
                  child: AppText(
                      text: controller.getItemDisplayName(item),
                      style: appTextStyle(
                          13, FontWeight.w600, AppColors.primaryTextColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis)),
              GestureDetector(
                onTap: () => setState(() {
                  if (_expandedItems.contains(cartKey)) {
                    _expandedItems.remove(cartKey);
                  } else {
                    _expandedItems.add(cartKey);
                  }
                }),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                      color:
                          AppColors.primaryBlueColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6)),
                  child: Icon(
                      _expandedItems.contains(cartKey)
                          ? Icons.expand_less
                          : Icons.expand_more,
                      size: 14,
                      color: AppColors.primaryBlueColor),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => controller.deleteFromCart(cartKey),
                child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6)),
                    child: const Icon(Icons.delete_outline,
                        size: 14, color: Colors.red)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildEditableField('Qty', cartItem.quantity,
                  (v) => controller.setItemQuantity(cartKey, v)),
              const SizedBox(width: 6),
              _buildEditableField(
                  'Rate', cartItem.purchaseRate,
                  (v) => controller.updatePurchaseRate(cartKey, v),
                  flex: 3,
                  isPurchaseRate: true),
              const SizedBox(width: 6),
              _buildEditableField('Sale Rate', cartItem.saleRate,
                  (v) => controller.updateSaleRate(cartKey, v),
                  flex: 3),
              const SizedBox(width: 6),
              _buildEditableField('MRP', cartItem.mrp,
                  (v) => controller.updateMrp(cartKey, v)),
              const SizedBox(width: 6),
              _buildEditableField('Disc%', cartItem.discount,
                  (v) => controller.updateDiscount(cartKey, v),
                  isPercent: true),
            ],
          ),
          if (_expandedItems.contains(cartKey)) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        _infoRow(
                            'Cost',
                            '₹${cartItem.cost.toStringAsFixed(2)}'),
                        const SizedBox(height: 3),
                        _infoRow('Cost Inc',
                            '₹${cartItem.costInc.toStringAsFixed(2)}'),
                        const SizedBox(height: 3),
                        _infoRow('Gross',
                            '₹${cartItem.grossAmount.toStringAsFixed(2)}'),
                      ])),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                        _infoRow(
                            'GST',
                            '${cartItem.taxRate.toStringAsFixed(1)}%',
                            alignEnd: true),
                        const SizedBox(height: 3),
                        _infoRow('Tax Amt',
                            '₹${cartItem.taxAmount.toStringAsFixed(2)}',
                            alignEnd: true),
                        const SizedBox(height: 3),
                        _infoRow('Discount',
                            '₹${cartItem.discountAmount.toStringAsFixed(2)}',
                            valueColor: Colors.red,
                            alignEnd: true),
                        const SizedBox(height: 3),
                        _infoRow('Total',
                            '₹${cartItem.totalPrice.toStringAsFixed(2)}',
                            valueColor: Colors.green.shade700,
                            alignEnd: true),
                      ])),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    double value,
    Function(double) onChanged, {
    bool isPercent = false,
    int flex = 2,
    bool isPurchaseRate = false,
  }) {
    final bool showError =
        (isPurchaseRate && value <= 0) || (isPercent && value > 100);
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: showError ? Colors.red : AppColors.hintTextColor)),
          const SizedBox(height: 3),
          Container(
            decoration: BoxDecoration(
              color: showError
                  ? Colors.red.withOpacity(0.05)
                  : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                  color: showError
                      ? Colors.red
                      : AppColors.primaryBlueColor.withOpacity(0.4),
                  width: showError ? 1.5 : 1),
            ),
            child: _SelectAllTextField(
              value: isPercent
                  ? value.toStringAsFixed(0)
                  : value.toStringAsFixed(1),
              isPercent: isPercent,
              onChanged: onChanged,
              isError: showError,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value,
      {Color? valueColor, bool alignEnd = false}) {
    return Row(
      mainAxisAlignment:
          alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        Text('$label: ',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.mediumGrey)),
        Text(value,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.primaryTextColor)),
      ],
    );
  }

  Widget _buildRemarksSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(5)),
                child: Icon(Icons.edit_note_rounded,
                    size: 14, color: Colors.orange.shade600)),
            const SizedBox(width: 6),
            Text('Remarks',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryTextColor)),
            const SizedBox(width: 4),
            Text('(Optional)',
                style: TextStyle(
                    fontSize: 10, color: AppColors.hintTextColor)),
          ]),
          const SizedBox(height: 8),
          TextField(
            controller: _remarksController,
            maxLines: 1,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: 'Add notes for this purchase order...',
              hintStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hintTextColor),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade200)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                      color: AppColors.primaryBlueColor, width: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    double grossAmount,
    double taxAmount,
    double total,
    double discount,
    bool isSubmitEnabled,
    PurchaseOrderController controller,
    int? selectedVendorId,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border:
            Border(top: BorderSide(color: Colors.grey.shade200, width: 1)),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 4,
              offset: const Offset(0, -2))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _summaryRow('Total Value', grossAmount - discount),
                  if (discount > 0)
                    _summaryRow('Discount', discount, isDiscount: true),
                  _summaryRow('Tax', taxAmount),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppText(
                      text: 'Grand Total',
                      style: appTextStyle(
                          11, FontWeight.w500, AppColors.mediumGrey)),
                  AppText(
                      text: '₹${total.toStringAsFixed(2)}',
                      style: appTextStyle(
                          20, FontWeight.w800, AppColors.primaryTextColor)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: isSubmitEnabled
                ? () =>
                    _submitPurchaseOrder(controller, selectedVendorId!)
                : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isSubmitEnabled
                    ? AppColors.primaryBlueColor
                    : AppColors.primaryBlueColor.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    AppText(
                        text: "Submit Purchase Order",
                        style: appTextStyle(
                            14, FontWeight.w700, AppColors.whiteColor)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double value,
      {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          AppText(
              text: '$label: ',
              style: appTextStyle(
                  11, FontWeight.w500, AppColors.mediumGrey)),
          AppText(
              text:
                  '${isDiscount ? "-" : ""}₹${value.abs().toStringAsFixed(2)}',
              style: appTextStyle(
                  11,
                  FontWeight.w600,
                  isDiscount
                      ? AppColors.redColor
                      : AppColors.primaryTextColor)),
        ],
      ),
    );
  }
}

/// A TextField that auto-selects all text on tap for quick editing
class _SelectAllTextField extends StatefulWidget {
  final String value;
  final bool isPercent;
  final Function(double) onChanged;
  final bool isError;

  const _SelectAllTextField({
    required this.value,
    required this.isPercent,
    required this.onChanged,
    this.isError = false,
  });

  @override
  State<_SelectAllTextField> createState() => _SelectAllTextFieldState();
}

class _SelectAllTextFieldState extends State<_SelectAllTextField> {
  late TextEditingController _ctrl;
  late FocusNode _focus;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
    _focus = FocusNode();
    _focus.addListener(() {
      _isFocused = _focus.hasFocus;
      if (!_isFocused && _ctrl.text != widget.value) {
        _ctrl.text = widget.value;
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SelectAllTextField old) {
    super.didUpdateWidget(old);
    if (!_isFocused &&
        old.value != widget.value &&
        _ctrl.text != widget.value) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _ctrl,
      focusNode: _focus,
      keyboardType: TextInputType.numberWithOptions(
          decimal: !widget.isPercent),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: widget.isError ? Colors.red : AppColors.primaryTextColor,
      ),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding:
            EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        border: InputBorder.none,
      ),
      onTap: () {
        _ctrl.selection = TextSelection(
            baseOffset: 0, extentOffset: _ctrl.text.length);
      },
      inputFormatters: widget.isPercent
          ? [FilteringTextInputFormatter.digitsOnly]
          : [
              FilteringTextInputFormatter.allow(
                  RegExp(r'^\d*\.?\d*'))
            ],
      onChanged: (text) {
        final parsed = double.tryParse(text);
        if (parsed != null) {
          if (widget.isPercent && parsed > 100) return;
          widget.onChanged(parsed);
        }
      },
    );
  }
}
