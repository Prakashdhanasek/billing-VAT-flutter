import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/controller/purchase_order_controller.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/ui/add_purchase_order_pos_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/ui/edit_purchase_order_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/ui/purchase_order_items_screen.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_order_screen/widget/purchase_order_filter_dialog.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/subscription_gate.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PurchaseOrderScreen extends StatefulWidget {
  const PurchaseOrderScreen({super.key});

  @override
  State<PurchaseOrderScreen> createState() => _PurchaseOrderScreenState();
}

class _PurchaseOrderScreenState extends State<PurchaseOrderScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = "";
  final ScrollController _scrollController = ScrollController();
  bool _initialLoadDone = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<PurchaseOrderController>().fetchAllPurchaseOrder(
        context: context,
      );
      context.read<BranchController>().getBranches(context: context);
      context.read<PurchaseOrderController>().fetchAllVendor(context: context);
      if (mounted) {
        setState(() => _initialLoadDone = true);
      }
    });
  }

  /// Handle scroll to load more purchase orders
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context
          .read<PurchaseOrderController>()
          .loadMorePurchaseOrders(context: context);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet() async {
    final controller = context.read<PurchaseOrderController>();
    final branchController = context.read<BranchController>();

    final isTablet = MediaQuery.of(context).size.width >= 600;

    Map<String, dynamic>? result;
    if (isTablet) {
      result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => PurchaseOrderFilterDialog(
          vendors: controller.getAllVendor,
          branches: branchController.branches,
        ),
      );
    } else {
      result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        builder: (context) => PurchaseOrderFilterDialog(
          vendors: controller.getAllVendor,
          branches: branchController.branches,
        ),
      );
    }

    if (!mounted || result == null) return;

    if (result["reset"] == true) {
      controller.clearFilters();
      await controller.fetchAllPurchaseOrder(context: context);
      return;
    }

    await controller.applyFilters(
      context: context,
      vendorId: result["vendorId"],
      branchId: result["branchId"],
      orderNumber: result["orderNumber"],
      orderDate: result["orderDate"],
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    var height = mediaQuery.size.height;
    var width = mediaQuery.size.width;
    final bool isTablet = width >= 600;
    final bool isLandscape = mediaQuery.orientation == Orientation.landscape;
    final double hPad = isTablet ? (isLandscape ? 32 : 24) : width * 0.05;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Purchase Order',
        showBackButton: true,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryBlueColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddPurchaseOrderPosScreen(),
            ),
          );
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Padding(
        padding: EdgeInsets.only(
          top: isTablet ? 16 : height * 0.015,
          left: hPad,
          right: hPad,
          bottom: 0,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: isTablet ? 52 : height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchCtrl,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      hintText: 'Search by vendor, order no',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _searchText = value);
                        // Use server-side search API
                        if (value.trim().length >= 2) {
                          context.read<PurchaseOrderController>().searchPurchaseOrders(
                            context: context,
                            query: value.trim(),
                          );
                        } else if (value.trim().isEmpty) {
                          context.read<PurchaseOrderController>().clearPurchaseOrderSearch(
                            context: context,
                          );
                        }
                      },
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _searchText = "");
                        context.read<PurchaseOrderController>().clearPurchaseOrderSearch(
                          context: context,
                        );
                      },
                    ),
                  ),
                ),
                //filter box
                GestureDetector(
                  onTap: _openFilterSheet,
                  child: Container(
                    height: isTablet ? 52 : height * 0.06,
                    width: isTablet ? 56 : width * 0.12,
                    margin: EdgeInsets.only(left: isTablet ? 12 : width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? 12 : width * 0.03,
                      vertical: isTablet ? 8 : height * 0.012,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Image.asset(
                        AppAssets.filter,
                        height: height * 0.023,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: height * 0.015),

            // Filters applied chip
            Consumer<PurchaseOrderController>(
              builder: (context, p, _) {
                if (!p.hasActiveFilters) return const SizedBox.shrink();
                return Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primaryBlueColor,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.filter_list,
                          color: AppColors.primaryBlueColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        AppText(
                          text: "Filters Applied",
                          style: appTextStyle(
                            12,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      final ctrl = context.read<PurchaseOrderController>();
                      ctrl.clearFilters();
                      ctrl.fetchAllPurchaseOrder(context: context);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey, width: 1),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.clear,
                            color: Colors.grey[600],
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          AppText(
                            text: "Clear All",
                            style: appTextStyle(
                              12,
                              FontWeight.w600,
                              Colors.grey[600]!,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
              },
            ),

            SizedBox(height: height * 0.015),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryBlueColor,
                onRefresh: () async {
                  _searchCtrl.clear();
                  setState(() => _searchText = "");
                  await context
                      .read<PurchaseOrderController>()
                      .fetchAllPurchaseOrder(context: context);
                },
                child: Consumer<PurchaseOrderController>(
                  builder: (context, provider, child) {
                    if (!_initialLoadDone || (provider.isLoading && provider.getAllPurchaseOrder.isEmpty)) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlueColor,
                        ),
                      );
                    }

                    final base = provider.getAllPurchaseOrder;
                    if (provider.getAllPurchaseOrder.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(height: height * 0.3),
                          Center(
                            child: Text(
                              _searchText.isNotEmpty
                                  ? "No results found for '$_searchText'"
                                  : "No Data Found",
                              style: appTextStyle(
                                14,
                                FontWeight.w500,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    final finalList = base;
                    
                    if (finalList.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(height: height * 0.3),
                          Center(
                            child: Text(
                              "No matching results",
                              style: appTextStyle(
                                14,
                                FontWeight.w500,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    if (isTablet) {
                      final int cols = isLandscape ? 3 : 2;
                      return CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.only(bottom: 8),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                mainAxisExtent: 155,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) {
                                  final item = finalList[index];
                                  final vendorName =
                                      item.vendorName ?? 'No Name';
                                  return _buildOrderCard(
                                      context, item, vendorName, width, height);
                                },
                                childCount: finalList.length,
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: _buildListFooter(
                                provider, finalList.length),
                          ),
                        ],
                      );
                    }

                    return ListView.separated(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: finalList.length + 1, // +1 for loading/end indicator
                      separatorBuilder: (context, index) => SizedBox(height: height * 0.012),
                      itemBuilder: (context, index) {
                        // Loading / end indicator at bottom
                        if (index == finalList.length) {
                          return _buildListFooter(provider, finalList.length);
                        }

                        final item = finalList[index];
                        final vendorName = item.vendorName ?? 'No Name';
    


                        return GestureDetector(
                            onTap: () {
                                      Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        PurchaseOrderItemsScreen(
                                          purchaseOrderId: item.purchaseOrderId ?? 0,
                                        ),
                                  ),
                                );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey.withOpacity(0.2),
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(width * 0.04),
                                child: Column(
                                  children: [
                                    // Vendor Name Row
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Vendor Icon
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [Colors.green.shade400, Colors.green.shade600],
                                                
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Center(
                                            child: AppText(
                                              text: vendorName.isNotEmpty ? vendorName[0].toUpperCase() : '#',
                                              style: appTextStyle(18, FontWeight.w700, Colors.white),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: width * 0.03),
                          
                                        // Vendor Details
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: AppText(
                                                      text: vendorName,
                                                      style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  
                                                  
                                                ],
                                              ),
                                              SizedBox(height: 2),
                                              AppText(
                                                text:  item.orderNumber ?? '',
                                                style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                                              ),
                                            ],
                                          ),
                                        ),
                          
                                        // More Options Menu
                                        Row(
                                          children: [

                                            Container(
                                                            margin:
                                                                EdgeInsets.only(
                                                                  left:
                                                                      width *
                                                                      0.02,
                                                                ),
                                                            padding:
                                                                EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      width *
                                                                      0.02,
                                                                  vertical: 2,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: item.isConverted == true
                                                                  ? Colors.green.withOpacity(0.1)
                                                                  : AppColors.lightGrey,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    4,
                                                                  ),
                                                            ),
                                                            child: AppText(
                                                              text: item.isConverted == true
                                                                  ? 'Converted'
                                                                  : 'Not Converted',
                                                              style: appTextStyle(
                                                                10,
                                                                FontWeight.w600,
                                                                item.isConverted == true
                                                                    ? Colors.green[700]!
                                                                    : AppColors.primaryBlueColor,
                                                              ),
                                                            ),
                                                          ),

                                           

                                            SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: PopupMenuButton<String>(
                                                padding: EdgeInsets.zero,
                                                icon: Icon(
                                                  Icons.more_vert_outlined,
                                                  color: AppColors.mediumGrey,
                                                  size: 20,
                                                ),
                                                color: AppColors.whiteColor,
                                                onSelected: (String value) {
                                                  if (value == 'edit') {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) => EditPurchaseOrderScreen(
                                                          purchaseOrderId: item.purchaseOrderId ?? 0,
                                                        ),
                                                      ),
                                                    );
                                                  } else if (value == 'delete') {
                                                    _showDeleteConfirmDialog(item.purchaseOrderId ?? 0);
                                                  }
                                                },
                                                itemBuilder: (BuildContext context) => [
                                                  PopupMenuItem<String>(
                                                    value: 'edit',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.edit,
                                                          color: AppColors.primaryBlueColor,
                                                        ),
                                                        SizedBox(width: 8),
                                                        AppText(
                                                          text: 'Edit',
                                                          style: appTextStyle(
                                                            14,
                                                            FontWeight.w500,
                                                            AppColors.primaryTextColor,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem<String>(
                                                    value: 'delete',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.delete,
                                                          color: Colors.red,
                                                        ),
                                                        SizedBox(width: 8),
                                                        AppText(
                                                          text: 'Delete',
                                                          style: appTextStyle(
                                                            14,
                                                            FontWeight.w500,
                                                            Colors.red,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                           
                                      ],
                                    ),
                          
                                    SizedBox(height: height * 0.015),
                          
                                    // Quick Stats Row
                                    Row(
                                      children: [
                                        _buildQuickStatFixed('Date', _safeFormatDate(item.orderDate), Icons.calendar_today_outlined),
                                       _buildDivider(),
                                       
                                        Expanded(
                                          child: _buildQuickStatFull('Branch', item.branchName ?? '', Icons.store_outlined),
                                        ),
                                        SizedBox(width: width * 0.04),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            AppText(
                                              text: 'Total',
                                              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                                            ),
                                            AppText(
                                              text: '₹${(item.grandTotal ?? 0).toStringAsFixed(0)}',
                                              style: appTextStyle(14, FontWeight.w700, Colors.green[700]!),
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
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

 String _safeFormatDate(dynamic invoiceDate) {
    try {
      final dt = DateTime.parse(invoiceDate.toString());
      return DateFormat('dd-MM-yyyy').format(dt);
    } catch (_) {
      return "";
    }
  }



  // Fixed width stat (for Date)
  Widget _buildQuickStatFixed(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              text: label,
              style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
            ),
            AppText(
              text: value,
              style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
            ),
          ],
        ),
      ],
    );
  }

  // Full text stat (for Branch - shows complete text)
  Widget _buildQuickStatFull(String label, String value, IconData icon) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 4),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: label,
                style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
              ),
              AppText(
                text: value,
                style: appTextStyle(12, FontWeight.w600, AppColors.primaryTextColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 30,
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: 12),
      color: Colors.grey[200],
    );
  }

  Widget _buildListFooter(PurchaseOrderController provider, int listLength) {
    if (provider.isLoadingOrderList) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primaryBlueColor,
            ),
          ),
        ),
      );
    }
    if (!provider.orderListHasNextPage && listLength > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Text(
            "All ${provider.orderListTotalCount} orders loaded",
            style: appTextStyle(12, FontWeight.w400, AppColors.hintTextColor),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildOrderCard(
    BuildContext context,
    dynamic item,
    String vendorName,
    double width,
    double height,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PurchaseOrderItemsScreen(
              purchaseOrderId: item.purchaseOrderId ?? 0,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.withOpacity(0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.green.shade400,
                          Colors.green.shade600
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: AppText(
                        text: vendorName.isNotEmpty
                            ? vendorName[0].toUpperCase()
                            : '#',
                        style:
                            appTextStyle(16, FontWeight.w700, Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: vendorName,
                          style: appTextStyle(13, FontWeight.w600,
                              AppColors.primaryTextColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          text: item.orderNumber ?? '',
                          style: appTextStyle(
                              11, FontWeight.w500, AppColors.mediumGrey),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: item.isConverted == true
                          ? Colors.green.withOpacity(0.1)
                          : AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: AppText(
                      text: item.isConverted == true
                          ? 'Converted'
                          : 'Not Converted',
                      style: appTextStyle(
                        9,
                        FontWeight.w600,
                        item.isConverted == true
                            ? Colors.green[700]!
                            : AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.more_vert_outlined,
                          color: AppColors.mediumGrey, size: 18),
                      color: AppColors.whiteColor,
                      onSelected: (String value) {
                        if (value == 'edit') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditPurchaseOrderScreen(
                                purchaseOrderId:
                                    item.purchaseOrderId ?? 0,
                              ),
                            ),
                          );
                        } else if (value == 'delete') {
                          _showDeleteConfirmDialog(
                              item.purchaseOrderId ?? 0);
                        }
                      },
                      itemBuilder: (BuildContext context) => [
                        PopupMenuItem<String>(
                          value: 'edit',
                          child: Row(children: [
                            Icon(Icons.edit,
                                color: AppColors.primaryBlueColor),
                            const SizedBox(width: 8),
                            AppText(
                                text: 'Edit',
                                style: appTextStyle(
                                    14,
                                    FontWeight.w500,
                                    AppColors.primaryTextColor)),
                          ]),
                        ),
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(children: [
                            const Icon(Icons.delete, color: Colors.red),
                            const SizedBox(width: 8),
                            AppText(
                                text: 'Delete',
                                style: appTextStyle(
                                    14, FontWeight.w500, Colors.red)),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildQuickStatFixed('Date',
                      _safeFormatDate(item.orderDate), Icons.calendar_today_outlined),
                  _buildDivider(),
                  Expanded(
                    child: _buildQuickStatFull(
                        'Branch', item.branchName ?? '', Icons.store_outlined),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AppText(
                        text: 'Total',
                        style: appTextStyle(
                            10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                      AppText(
                        text:
                            '₹${(item.grandTotal ?? 0).toStringAsFixed(0)}',
                        style: appTextStyle(
                            13, FontWeight.w700, Colors.green[700]!),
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

  void _showDeleteConfirmDialog(int purchaseOrderId) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Delete Purchase Order',
                    style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                ),
              ],
            ),
            content: Text(
              'Are you sure you want to delete this purchase order? This action cannot be undone.',
              style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey, null, null, TextOverflow.visible),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: Text(
                  'Cancel',
                  style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogCtx);
                  _deletePurchaseOrder(purchaseOrderId);
                },
                child: Text(
                  'Delete',
                  style: appTextStyle(14, FontWeight.w600, Colors.red),
                ),
              ),
            ],
          );
      },
    );
  }

  Future<void> _deletePurchaseOrder(int purchaseOrderId) async {
    final controller = context.read<PurchaseOrderController>();

    final success = await controller.deletePurchaseOrder(
      context: context,
      orderId: purchaseOrderId,
    );

    if (!mounted) return;

    if (success) {
      NotifySnackBar.show(
        'Purchase Order deleted successfully!',
        SnackBarType.Success,
      );
    } else {
      NotifySnackBar.show(
        controller.errorMessage ?? 'Failed to delete Purchase Order',
      );
    }
  }
}
