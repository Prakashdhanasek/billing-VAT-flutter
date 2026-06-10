import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/kot_screens/model/takeaway_order_response_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/takeaway_screens/takeaway_order_detail_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
class TakeawayOrdersScreen extends StatefulWidget {
  const TakeawayOrdersScreen({super.key});

  @override
  State<TakeawayOrdersScreen> createState() => _TakeawayOrdersScreenState();
}

class _TakeawayOrdersScreenState extends State<TakeawayOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBranchAndFetch();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBranchAndFetch() async {
    final branchController = Provider.of<BranchController>(
      context,
      listen: false,
    );
    final kotController = Provider.of<KotController>(
      context,
      listen: false,
    );

    kotController.setTakeawaySearchQuery('');

    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (branchController.branches.isNotEmpty && mounted) {
      final firstBranch = branchController.branches.first;
      setState(() {
        _selectedBranchId = firstBranch.id;
      });
      if (firstBranch.id != null) {
        kotController.fetchTakeawayOrders(branchId: firstBranch.id!);
      }
    }
  }

  Future<void> _onRefresh() async {
    if (_selectedBranchId != null) {
      await context.read<KotController>().fetchTakeawayOrders(
            branchId: _selectedBranchId!,
          );
    }
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return '';
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'completed':
      case 'delivered':
        return AppColors.green;
      case 'cancelled':
        return AppColors.redColor;
      case 'preparing':
        return AppColors.primaryBlueColor;
      default:
        return AppColors.mediumGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final orientation = MediaQuery.of(context).orientation;
    final isTablet = width > 600;
    final isLandscape = orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: CustomAppBar(
        title: "Takeaway Orders",
        centerTitle: false,
        actions: [
          Consumer<BranchController>(
            builder: (context, branchController, child) {
              if (branchController.branches.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _selectedBranchId,
                    isDense: true,
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primaryBlueColor,
                      size: 18,
                    ),
                    selectedItemBuilder: (context) {
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 14,
                              color: AppColors.primaryBlueColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              branch.branchName ?? 'Branch',
                              style: TextStyle(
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
                      if (value != null) {
                        setState(() {
                          _selectedBranchId = value;
                        });
                        final kotCtrl = context.read<KotController>();
                        kotCtrl.setTakeawaySearchQuery('');
                        _searchController.clear();
                        kotCtrl.fetchTakeawayOrders(branchId: value);
                      }
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<KotController>(
        builder: (context, kotController, child) {
          if (kotController.isFetchingTakeawayOrders) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (kotController.takeawayOrdersError != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 56,
                    color: AppColors.mediumGrey.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Failed to load takeaway orders',
                    style: appTextStyle(
                      15,
                      FontWeight.w600,
                      AppColors.mediumGrey,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _onRefresh,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            );
          }

          final allOrders = kotController.takeawayOrders;
          final filteredOrders = kotController.filteredTakeawayOrders;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppColors.primaryBlueColor,
            child: Column(
              children: [
                // Header section
                Container(
                  color: AppColors.whiteColor,
                  padding: EdgeInsets.fromLTRB(
                    width * 0.025,
                    height * 0.008,
                    width * 0.025,
                    height * 0.008,
                  ),
                  child: Column(
                    children: [
                      // Search
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            kotController.setTakeawaySearchQuery(value);
                          },
                          style: appTextStyle(
                            14,
                            FontWeight.w500,
                            AppColors.primaryTextColor,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search KOT, invoice, customer...',
                            hintStyle: appTextStyle(
                              13,
                              FontWeight.w400,
                              AppColors.mediumGrey,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: AppColors.mediumGrey,
                              size: 20,
                            ),
                            suffixIcon: kotController
                                    .takeawaySearchQuery.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      kotController
                                          .setTakeawaySearchQuery('');
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      color: AppColors.mediumGrey,
                                      size: 20,
                                    ),
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: height * 0.006),
                      // Order Count
                      Row(
                        children: [
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.primaryBlueColor.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: AppText(
                              text: '${allOrders.length} Orders',
                              style: appTextStyle(
                                11,
                                FontWeight.w600,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Orders Grid
                Expanded(
                  child: filteredOrders.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(height: height * 0.2),
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.takeout_dining_outlined,
                                    size: 56,
                                    color:
                                        AppColors.mediumGrey.withOpacity(0.4),
                                  ),
                                  const SizedBox(height: 12),
                                  AppText(
                                    text: allOrders.isEmpty
                                        ? 'No takeaway orders'
                                        : 'No matching orders',
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w500,
                                      AppColors.mediumGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          padding: EdgeInsets.symmetric(
                            horizontal: isTablet ? 20 : width * 0.025,
                            vertical: isTablet ? 16 : height * 0.008,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isTablet
                                ? (isLandscape ? 5 : 4)
                                : (isLandscape ? 4 : 3),
                            crossAxisSpacing: isTablet ? 14 : 6,
                            mainAxisSpacing: isTablet ? 14 : 6,
                            childAspectRatio: isTablet
                                ? (isLandscape ? 1.15 : 0.95)
                                : (isLandscape ? 1.0 : 0.9),
                          ),
                          itemCount: filteredOrders.length,
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];
                            return _buildOrderCard(
                              order: order,
                              width: width,
                              height: height,
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderCard({
    required TakeawayOrderResponseModel order,
    required double width,
    required double height,
  }) {
    final isPaid = (order.paymentStatus ?? '').toLowerCase() == 'paid';
    final itemCount = order.items?.length ?? 0;
    final orientation = MediaQuery.of(context).orientation;
    final isTablet = width > 600;
    final isLandscape = orientation == Orientation.landscape;
    // Tablet-only scaling; mobile unchanged
    final double iconSize = isTablet ? 12 : 11;
    final double labelFs = isTablet ? 11 : 10;
    final double valueFs = isTablet ? 13 : 12;
    final double badgeFs = isTablet ? 10 : 9;
    final double badgeIconSize = isTablet ? 11 : 10;
    final double cardBadgeSize = isTablet ? 34 : 32;
    final double badgeIconDisplaySize = isTablet ? 17 : 16;
    final EdgeInsets cardPad = isTablet
        ? const EdgeInsets.all(10)
        : const EdgeInsets.fromLTRB(8, 8, 8, 6);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TakeawayOrderDetailScreen(id: order.id!),
          ),
        ).then((_) {
          if (_selectedBranchId != null) {
            context.read<KotController>().fetchTakeawayOrders(
                  branchId: _selectedBranchId!,
                );
          }
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(isTablet ? 14 : 10),
          border: Border.all(
            color: Colors.grey.shade200,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: cardPad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ── Top section ───────────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Takeaway badge + KOT No
                  Row(
                    children: [
                      Container(
                        width: cardBadgeSize,
                        height: cardBadgeSize,
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(isTablet ? 10 : 8),
                          border: Border.all(
                            color: Colors.green.shade200,
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.takeout_dining,
                            size: badgeIconDisplaySize,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: order.kotNo ?? 'KOT',
                              style: appTextStyle(
                                valueFs,
                                FontWeight.w700,
                                AppColors.primaryTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (isTablet) ...[
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPaid
                                      ? AppColors.green.withOpacity(0.1)
                                      : Colors.orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: AppText(
                                  text: order.paymentStatus ?? 'Unknown',
                                  style: appTextStyle(
                                    badgeFs,
                                    FontWeight.w600,
                                    isPaid
                                        ? AppColors.green
                                        : Colors.orange,
                                  ),
                                ),
                              ),
                            ] else if (order.invoiceNumber != null &&
                                order.invoiceNumber!.isNotEmpty) ...[
                              AppText(
                                text: order.invoiceNumber!,
                                style: appTextStyle(
                                  9,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 6 : 3),
                  // Customer
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: iconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: order.customerName ?? 'Walk-in',
                          style: appTextStyle(
                            labelFs,
                            FontWeight.w500,
                            AppColors.mediumGrey,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 4 : 2),
                  // Takeaway Status
                  Row(
                    children: [
                      Icon(
                        Icons.local_shipping_outlined,
                        size: iconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: AppText(
                          text: order.takeawayStatus ?? '-',
                          style: appTextStyle(
                            labelFs,
                            FontWeight.w600,
                            _getStatusColor(order.takeawayStatus),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // ── Bottom section ────────────────────────────────────
              Column(
                children: [
                  Divider(
                    height: isTablet ? 10 : 6,
                    color: Colors.grey.shade200,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: '₹${(order.total ?? 0).toStringAsFixed(0)}',
                        style: appTextStyle(
                          valueFs,
                          FontWeight.w800,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      if (!isTablet)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isPaid
                                ? AppColors.green.withOpacity(0.1)
                                : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: AppText(
                            text: order.paymentStatus ?? 'Unknown',
                            style: appTextStyle(
                              badgeFs,
                              FontWeight.w600,
                              isPaid ? AppColors.green : Colors.orange,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: isTablet ? 4 : 2),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: badgeIconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 3),
                      AppText(
                        text: _formatTime(order.createdAt),
                        style: appTextStyle(
                          badgeFs,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.receipt_outlined,
                        size: badgeIconSize,
                        color: AppColors.mediumGrey,
                      ),
                      const SizedBox(width: 3),
                      AppText(
                        text: '$itemCount items',
                        style: appTextStyle(
                          badgeFs,
                          FontWeight.w500,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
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
