import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/model/response_model/held_cart_response_model/held_cart_response_model.dart';
import 'package:accounting_flutter/views/home_screen/controller/held_cart_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/controller/pos_sale_controller.dart';
import 'package:accounting_flutter/views/sales_screens/pos_sales_screen/generate_pos_sale.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class HeldCartListScreen extends StatefulWidget {
  const HeldCartListScreen({super.key});

  @override
  State<HeldCartListScreen> createState() => _HeldCartListScreenState();
}

class _HeldCartListScreenState extends State<HeldCartListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = context.read<HeldCartController>();
      controller.resetAll();
      await controller.loadBranches();
      controller.initDefaults();
      if (mounted) {
        controller.fetchHeldCarts(context: context);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;
    final isLandscape = width > height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Held Carts",
        showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 16 : height * 0.015,
          horizontal: isTablet ? 24 : width * 0.05,
        ),
        child: Column(
          spacing: isTablet ? 14 : height * 0.018,
          children: [
            // Search + Branch Filter Row
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: isTablet ? 50 : height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search held carts...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        context
                            .read<HeldCartController>()
                            .searchHeldCarts(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        context
                            .read<HeldCartController>()
                            .searchHeldCarts('');
                      },
                    ),
                  ),
                ),
                // Branch filter dropdown
                Consumer<HeldCartController>(
                  builder: (context, controller, child) {
                    if (controller.branches.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      height: isTablet ? 50 : height * 0.06,
                      margin: EdgeInsets.only(left: isTablet ? 12 : width * 0.03),
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                            spreadRadius: 0,
                          ),
                        ],
                        border: Border.all(
                          color: AppColors.primaryBlueColor,
                          width: 1,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: controller.selectedBranchId,
                          isDense: true,
                          dropdownColor: AppColors.whiteColor,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primaryBlueColor,
                            size: 18,
                          ),
                          selectedItemBuilder: (context) {
                            return controller.branches.map((branch) {
                              return Center(
                                child: Text(
                                  branch['name'] ?? 'Branch',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryBlueColor,
                                  ),
                                ),
                              );
                            }).toList();
                          },
                          items: controller.branches.map((branch) {
                            return DropdownMenuItem<String>(
                              value: branch['id']?.toString(),
                              child: Text(
                                branch['name'] ?? 'Branch',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            controller.selectBranch(value);
                            controller.fetchHeldCarts(context: context);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),

            // Overview cards
            Consumer<HeldCartController>(
              builder: (context, controller, child) {
                final totalCarts = controller.heldCarts.length;
                final totalAmount = controller.heldCarts.fold<double>(
                  0,
                  (sum, cart) => sum + (cart.totalAmount ?? 0),
                );
                final formatter = NumberFormat('#,##,###.##', 'en_IN');

                return Row(
                  spacing: isTablet ? 12 : width * 0.018,
                  children: [
                    Expanded(
                      child: _overviewWidget(
                        count: totalCarts.toString(),
                        title: "Total Held",
                        countColor: AppColors.primaryTextColor,
                      ),
                    ),
                    Expanded(
                      child: _overviewWidget(
                        count: '₹${formatter.format(totalAmount)}',
                        countColor: AppColors.primaryBlueColor,
                        title: "Total Amount",
                      ),
                    ),
                  ],
                );
              },
            ),

            // Held cart list
            Expanded(
              child: Consumer<HeldCartController>(
                builder: (context, controller, child) {
                  if (controller.isLoading) {
                    return const SizedBox.shrink();
                  }
                  return controller.heldCarts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.pause_circle_outline_rounded,
                                size: 64,
                                color: AppColors.mediumGrey,
                              ),
                              SizedBox(height: height * 0.02),
                              AppText(
                                text: "No held carts found",
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.mediumGrey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => controller.fetchHeldCarts(
                            context: context,
                            showLoader: false,
                          ),
                          color: AppColors.primaryBlueColor,
                          backgroundColor: AppColors.whiteColor,
                          child: isTablet
                            ? GridView.builder(
                                padding: EdgeInsets.only(bottom: 40),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: isLandscape ? 2 : 1,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 160,
                                ),
                                itemCount: controller.heldCarts.length,
                                itemBuilder: (context, index) {
                                  final cart = controller.heldCarts[index];
                                  return _heldCartWidget(
                                    context: context,
                                    cart: cart,
                                    isTablet: isTablet,
                                    onTap: () {
                                      _onResumeHeldCart(context, cart, controller);
                                    },
                                    onDelete: () {
                                      _showDeleteConfirmDialog(context, cart, controller);
                                    },
                                  );
                                },
                              )
                            : ListView.builder(
                                padding: EdgeInsets.only(bottom: isTablet ? 40 : height * 0.1),
                                itemCount: controller.heldCarts.length,
                                itemBuilder: (context, index) {
                                  final cart = controller.heldCarts[index];
                                  return Padding(
                                    padding: EdgeInsets.only(top: isTablet ? 10 : height * 0.015),
                                    child: _heldCartWidget(
                                      context: context,
                                      cart: cart,
                                      isTablet: isTablet,
                                      onTap: () {
                                        _onResumeHeldCart(context, cart, controller);
                                      },
                                      onDelete: () {
                                        _showDeleteConfirmDialog(context, cart, controller);
                                      },
                                    ),
                                  );
                                },
                              ),
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onResumeHeldCart(
    BuildContext context,
    HeldCartResponseModel cart,
    HeldCartController heldCartController,
  ) {
    final posSaleController = Provider.of<PosSaleController>(
      context,
      listen: false,
    );

    // Clear existing cart and set up billing state
    posSaleController.clearCart();
    posSaleController.initBillingState(
      customerId: cart.customerId,
      isWalkIn: cart.customerId == null || cart.customerId == 0,
      branchId: cart.branchId,
    );

    // Set payment method if available
    if (cart.paymentMethod != null && cart.paymentMethod!.isNotEmpty) {
      posSaleController.setSelectedPaymentMethod(cart.paymentMethod!);
    }

    // Populate the cart with held items
    if (cart.items != null && cart.items!.isNotEmpty) {
      posSaleController.populateCartFromHeldCart(cart.items!);
    }

    // Navigate to GeneratePosSaleScreen
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => GeneratePosSaleScreen(
          customerId: cart.customerId,
          isWalkIn: cart.customerId == null || cart.customerId == 0,
          branchId: cart.branchId,
          isFromHeldCart: true,
          heldCartId: cart.id,
        ),
      ),
    ).then((result) {
      if (result == true && cart.id != null) {
        // Bill was generated — delete the held cart and refresh
        heldCartController.deleteHeldCart(
          context: context,
          cartId: cart.id!,
          showMessage: false,
        ).then((_) {
          if (mounted) {
            heldCartController.fetchHeldCarts(
              context: context,
              showLoader: false,
            );
          }
        });
      } else if (result == false) {
        // Cart was held/updated — just refresh the list
        if (mounted) {
          heldCartController.fetchHeldCarts(
            context: context,
            showLoader: false,
          );
        }
      }
    });
  }

  void _showDeleteConfirmDialog(
    BuildContext context,
    dynamic cart,
    HeldCartController controller,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red,
              size: 28,
            ),
            SizedBox(width: 10),
            Text(
              'Delete Held Cart',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryTextColor,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete this held cart? This action cannot be undone.',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.primaryTextColor,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.hintTextColor,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final cartId = cart.id;
              if (cartId != null) {
                final deleted = await controller.deleteHeldCart(
                  context: context,
                  cartId: cartId,
                );
                if (deleted && mounted) {
                  controller.fetchHeldCarts(
                    context: context,
                    showLoader: false,
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Delete',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overviewWidget({
    required String title,
    required String count,
    required Color countColor,
  }) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final isTablet = size.shortestSide > 600;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 14 : height * 0.02,
          horizontal: isTablet ? 14 : width * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: isTablet ? 8 : height * 0.015,
          children: [
            AppText(
              text: title,
              style: appTextStyle(
                14,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            AppText(
              text: count,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appTextStyle(16, FontWeight.w600, countColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heldCartWidget({
    required BuildContext context,
    required dynamic cart,
    bool isTablet = false,
    required VoidCallback onTap,
    required VoidCallback onDelete,
  }) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    final amount = cart.totalAmount ?? 0.0;
    final formatter = NumberFormat('#,##,###.##', 'en_IN');
    final formattedAmount = formatter.format(amount);

    String formattedDate = cart.createdAt ?? '';
    if (formattedDate.isNotEmpty) {
      try {
        final date = DateTime.parse(formattedDate);
        formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
      } catch (_) {}
    }

    final customerName = cart.customerName ?? '';
    final heldBy = cart.heldByUserName ?? '';
    final paymentMethod = cart.paymentMethod ?? '';
    final itemCount = cart.itemCount ?? 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.lightGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 14 : width * 0.02,
          vertical: isTablet ? 10 : height * 0.01,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: isTablet ? 6 : height * 0.01,
          children: [
            // Icon + date + menu
            Row(
              spacing: isTablet ? 10 : width * 0.02,
              children: [
                Container(
                  height: isTablet ? 44 : height * 0.055,
                  width: isTablet ? 44 : width * 0.14,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.pause_circle_outline_rounded,
                      size: isTablet ? 24 : width * 0.07,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    spacing: height * 0.0005,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: formattedDate.isNotEmpty
                            ? formattedDate
                            : 'Held Cart',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          if (itemCount > 0) ...[
                            AppText(
                              text: '$itemCount item${itemCount > 1 ? 's' : ''}',
                              style: appTextStyle(
                                12,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                            if (paymentMethod.isNotEmpty) ...[
                              SizedBox(width: 6),
                              Container(
                                height: 4,
                                width: 4,
                                decoration: BoxDecoration(
                                  color: AppColors.mediumGrey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 6),
                            ],
                          ],
                          if (paymentMethod.isNotEmpty)
                            AppText(
                              text: paymentMethod,
                              style: appTextStyle(
                                12,
                                FontWeight.w500,
                                AppColors.mediumGrey,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert,
                    color: AppColors.mediumGrey,
                    size: 22,
                  ),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Customer name row
            if (customerName.isNotEmpty)
              Row(
                spacing: isTablet ? 8 : width * 0.02,
                children: [
                  Icon(
                    Icons.person_outline,
                    size: isTablet ? 18 : width * 0.045,
                    color: AppColors.mediumGrey,
                  ),
                  Expanded(
                    child: AppText(
                      text: customerName,
                      style: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.mediumGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            // Held by user row
            if (heldBy.isNotEmpty)
              Row(
                spacing: isTablet ? 8 : width * 0.02,
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: isTablet ? 18 : width * 0.045,
                    color: AppColors.mediumGrey,
                  ),
                  Expanded(
                    child: AppText(
                      text: 'Held by: $heldBy',
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            // Item names
            if (cart.items != null && cart.items!.isNotEmpty)
              Row(
                spacing: isTablet ? 8 : width * 0.02,
                children: [
                  Icon(
                    Icons.shopping_bag_outlined,
                    size: isTablet ? 18 : width * 0.045,
                    color: AppColors.mediumGrey,
                  ),
                  Expanded(
                    child: AppText(
                      text: cart.items!
                          .map((item) => '${item.itemName ?? 'Item'} x${item.quantity ?? 1}')
                          .join(', '),
                      style: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.mediumGrey,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

            Divider(thickness: 1, color: AppColors.lightGrey),

            // Bottom stats
            Row(
              children: [
                AppText(
                  text: "Total Amount",
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                AppText(
                  text: '₹$formattedAmount',
                  style: appTextStyle(
                    14,
                    FontWeight.w600,
                    AppColors.green,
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
}
