import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/model/receipt_template/printer_config_model.dart';
import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/database/app_database.dart' hide BranchTable;
import 'package:accounting_flutter/database/dao/item_dao.dart';
import 'package:accounting_flutter/database/dao/store_data_dao.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/services/thermal_print_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/kot_screens/controller/kot_controller.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/controller/branch_table_controller.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/model/branch_table_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/kot_printer_list_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/order_type_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/model/table_kots_response_model.dart';
import 'package:accounting_flutter/views/kot_screens/select_item_screen.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetStoreDetails_model.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class RunningKotScreen extends StatefulWidget {
  final String? tableNo;
  final String? tableName;
  final int? branchId;
  final int? kotId;

  const RunningKotScreen({
    super.key,
    this.tableNo,
    this.tableName,
    this.branchId,
    this.kotId,
  });

  @override
  State<RunningKotScreen> createState() => _RunningKotScreenState();
}

class _RunningKotScreenState extends State<RunningKotScreen> {
  List<TableKotDetail> _kotList = [];
  bool _isLoading = true;

  // Printer support for cancel/delete slips
  late ThermalPrintService _thermalPrintService;
  List<KotPrinterListResponseModel> _apiPrinters = [];
  bool _kotBluetoothEnabled = false;
  bool _kotIs80mm = true;

  @override
  void initState() {
    super.initState();
    _thermalPrintService = ThermalPrintService();
    _fetchKotDetails();
    _loadKotPrinters();
  }

  Future<void> _loadKotPrinters() async {
    try {
      final btEnabled = await SecureStorage.getKotBluetoothEnabled();
      final paperSize = await SecureStorage.getKotPaperSize();
      if (!mounted) return;
      final kotController = context.read<KotController>();
      final branchId = widget.branchId ?? kotController.selectedBranchId;
      if (branchId != null) {
        await kotController.fetchKotPrinters(context: context, branchId: branchId);
      }
      if (mounted) {
        setState(() {
          _apiPrinters = kotController.kotPrinterList;
          _kotBluetoothEnabled = btEnabled;
          _kotIs80mm = paperSize == '80';
        });
      }
    } catch (e) {
      log('Error loading KOT printers: $e');
    }
  }

  Future<void> _fetchKotDetails() async {
    setState(() => _isLoading = true);

    if (widget.branchId != null) {
      final kotController = context.read<KotController>();

      if (widget.tableNo != null) {
        // Table-specific KOTs
        final data = await kotController.fetchTableKots(
          context: context,
          tableNo: widget.tableNo!,
          branchId: widget.branchId!,
        );
        if (mounted) {
          setState(() {
            _kotList = data?.kots ?? [];
            _isLoading = false;
          });
        }
      } else {
        // All unbilled KOTs — use already loaded data if available, else fetch
        final hasData = kotController.unbilledKots.isNotEmpty;
        if (!hasData) {
          await kotController.fetchUnbilledKots(branchId: widget.branchId!);
        }
        if (mounted) {
          setState(() {
            var unbilled = kotController.unbilledKots;
            if (widget.kotId != null) {
              unbilled = unbilled.where((e) => e.kotId == widget.kotId).toList();
            }
            _kotList = unbilled.map((e) => TableKotDetail(
              kotId: e.kotId,
              kotNo: e.kotNo,
              tableNo: e.tableNo,
              tableName: e.tableName,
              status: e.status,
              kotNote: e.kotNote,
              customerName: e.customerName,
              orderTypeId: e.orderTypeId,
              orderTypeName: e.orderTypeName,
              waiterName: e.waiterName,
              createdAt: e.createdAt,
              minutesElapsed: e.minutesElapsed,
              subtotal: e.subtotal,
              tax: e.tax,
              total: e.total,
              kotType: e.kotType,
              paymentStatus: e.paymentStatus,
              paymentMethod: e.paymentMethod,
              generateBillStatus: e.generateBillStatus,
              invoiceNumber: e.invoiceNumber,
              invoiceStatus: e.invoiceStatus,
              mergedKot: e.mergedKot,
              items: e.items,
            )).toList();
            _isLoading = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToAddKot() {
    final kotController = context.read<KotController>();
    kotController.setSelectedKot(null, null);
    if (widget.tableNo != null) {
      kotController.setSelectedTable(widget.tableNo!, tableName: widget.tableName);
    }
    if (widget.branchId != null) {
      kotController.setSelectedBranchId(widget.branchId);
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SelectItemScreen()),
    );
  }

  void _navigateToAddItemsForKot(TableKotDetail kot) {
    final kotController = context.read<KotController>();
    if (widget.branchId != null) {
      kotController.setSelectedBranchId(widget.branchId);
    }
    // Set order type from the KOT FIRST (this clears table state)
    if (kot.orderTypeId != null) {
      final matchingOrderType = kotController.orderTypes.firstWhere(
        (ot) => ot.id == kot.orderTypeId,
        orElse: () => OrderTypeResponseModel(
          id: kot.orderTypeId,
          name: kot.orderTypeName,
          isActive: true,
        ),
      );
      kotController.setSelectedOrderType(matchingOrderType);
    }
    // Set table AFTER order type so it isn't cleared
    final tableNo = widget.tableNo ?? kot.tableNo;
    final tableName = widget.tableName ?? kot.tableName;
    if (tableNo != null) {
      kotController.setSelectedTable(tableNo, tableName: tableName);
    }
    // Set selected KOT so SelectItemScreen knows we are adding items to an existing KOT
    kotController.setSelectedKot(kot.kotId, kot.kotNo);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SelectItemScreen()),
    ).then((_) {
      // Refresh KOT list when returning from item selection
      _fetchKotDetails();
    });
  }

  @override
  Widget build(BuildContext context) {
    var width = MediaQuery.of(context).size.width;
    var height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: widget.tableNo != null ? "Running KOT - ${widget.tableName}" : "Running KOT",
        showBackButton: true,
        centerTitle: false,
        actions: widget.tableNo != null ? [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: _showMergeKotDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.merge_type_rounded,
                      size: 16,
                      color: AppColors.primaryBlueColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "Merge KOT",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ] : null,
      ),
      bottomNavigationBar: widget.tableNo != null ? _buildBottomBar(width, height) : null,
      body: _isLoading
          ? SizedBox.shrink()
          : _buildBody(width, height),
    );
  }

  Widget _buildBottomBar(double width, double height) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            width * 0.05,
            height * 0.015,
            width * 0.05,
            height * 0.012,
          ),
          child: SizedBox(
            width: double.infinity,
            height: height * 0.06,
            child: ElevatedButton.icon(
              onPressed: _navigateToAddKot,
              icon: const Icon(
                Icons.add_circle_outline,
                size: 22,
                color: Colors.white,
              ),
              label: AppText(
                text: "New KOT", 
                style: appTextStyle(15, FontWeight.w700, AppColors.whiteColor),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final isLandscape = width > height;
    if (_kotList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: AppColors.mediumGrey.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            AppText(
              text: widget.tableNo != null
                  ? "No running KOT for this table"
                  : "No running KOTs",
              style: appTextStyle(
                14,
                FontWeight.w500,
                AppColors.mediumGrey,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchKotDetails,
      child: isTablet
          ? ListView.builder(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.02,
              ),
              itemCount: (_kotList.length / (isLandscape ? 3 : 2)).ceil(),
              itemBuilder: (context, rowIndex) {
                final crossAxisCount = isLandscape ? 3 : 2;
                final startIndex = rowIndex * crossAxisCount;
                final rowItems = _kotList.skip(startIndex).take(crossAxisCount).toList();
                return Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (int i = 0; i < crossAxisCount; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: i < rowItems.length
                                ? _buildKotCard(rowItems[i], width, height)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            )
          : ListView.builder(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.02,
              ),
              itemCount: _kotList.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: EdgeInsets.only(bottom: height * 0.018),
                  child: _buildKotCard(_kotList[index], width, height),
                );
              },
            ),
    );
  }

  Widget _buildKotCard(TableKotDetail kot, double width, double height) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            spreadRadius: 0,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _buildKotCardChildren(kot, width, height),
      ),
    );
  }

  List<Widget> _buildKotCardChildren(TableKotDetail kot, double width, double height) {
    final isTablet = MediaQuery.of(context).size.shortestSide > 600;
    final pad = isTablet ? 12.0 : width * 0.04;
    final vSpace = isTablet ? 4.0 : height * 0.006;
    return [
          // KOT Header
          Container(
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.04),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
                const SizedBox(width: 8),
                AppText(
                  text: kot.kotNo ?? '-',
                  style: appTextStyle(
                    15,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
                const Spacer(),
                if (kot.status != null)
                  kot.generateBillStatus == true
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.green.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 14,
                                color: AppColors.green,
                              ),
                              const SizedBox(width: 4),
                              AppText(
                                text: 'Bill Generated',
                                style: appTextStyle(
                                  11,
                                  FontWeight.w700,
                                  AppColors.green,
                                ),
                              ),
                            ],
                          ),
                        )
                      : _allItemsServed(kot) && kot.status!.toLowerCase() == 'completed'
                      ? InkWell(
                          onTap: () => _showGenerateBillDialog(kot),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.green,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_outlined,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                AppText(
                                  text: 'Generate Bill',
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w700,
                                    Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : widget.tableNo != null
                      ? InkWell(
                          onTap: () => _showKotStatusUpdateSheet(kot),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(kot.status!).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getStatusColor(kot.status!).withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppText(
                                  text: kot.status!,
                                  style: appTextStyle(
                                    11,
                                    FontWeight.w600,
                                    _getStatusColor(kot.status!),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.edit,
                                  size: 12,
                                  color: _getStatusColor(kot.status!),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(kot.status!).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: AppText(
                            text: kot.status!,
                            style: appTextStyle(
                              11,
                              FontWeight.w600,
                              _getStatusColor(kot.status!),
                            ),
                          ),
                        ),
                if (_allItemsPending(kot) && kot.status?.toLowerCase() == 'pending' && widget.tableNo != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: InkWell(
                      onTap: () => _showDeleteKotDialog(kot),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.redColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.redColor,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // KOT Info
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: pad,
              vertical: vSpace * 2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.tableNo == null && kot.tableNo != null) ...[
                  _buildInfoRow("Table", kot.tableName ?? kot.tableNo!),
                  SizedBox(height: vSpace),
                ],
                _buildInfoRow("Customer", kot.customerName ?? 'Walk-in'),
                SizedBox(height: vSpace),
                _buildInfoRow("Waiter", kot.waiterName ?? '-'),
                SizedBox(height: vSpace),
                _buildInfoRow("Order Type", kot.orderTypeName ?? '-'),
                SizedBox(height: vSpace),
                _buildInfoRow("Date", _formatDate(kot.createdAt ?? '-')),
                    SizedBox(height: vSpace),
                _buildInfoRow("KOT Type", kot.kotType ?? '-',
                    valueColor: _getKotTypeColor(kot.kotType)),
                SizedBox(height: vSpace),
                _buildInfoRow("Payment Status", kot.paymentStatus ?? '-',
                    valueColor: _getPaymentStatusColor(kot.paymentStatus)),
                SizedBox(height: vSpace),
                _buildInfoRow("Payment Method", kot.paymentMethod ?? '-'),
                if (kot.generateBillStatus == true && kot.invoiceNumber != null) ...[  
                  SizedBox(height: vSpace),
                  _buildInfoRow("Invoice No", kot.invoiceNumber!),
                ],
                if (kot.total != null) ...[
                  SizedBox(height: vSpace),
                  _buildInfoRow(
                    "Total",
                    "₹${kot.total!.toStringAsFixed(2)}",
                    isBold: true,
                  ),
                ],
                if (kot.kotNote != null && kot.kotNote!.isNotEmpty) ...[
                  SizedBox(height: vSpace * 2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.yellow.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.event_note_outlined,
                          size: 14,
                          color: AppColors.yellow,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: AppText(
                            text: kot.kotNote!,
                            style: appTextStyle(
                              11,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Divider
          if (kot.items != null && kot.items!.isNotEmpty)
            Divider(color: Colors.grey.shade200, height: 1),

          // Items
          if (kot.items != null && kot.items!.isNotEmpty)
            Padding(
              padding: EdgeInsets.all(pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.list_alt,
                        size: 16,
                        color: AppColors.primaryBlueColor,
                      ),
                      const SizedBox(width: 6),
                      AppText(
                        text: "Items (${kot.items!.length})",
                        style: appTextStyle(
                          13,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: vSpace),
                  ...kot.items!.map((item) => _buildItemRow(item)),
                ],
              ),
            ),

          // Action buttons
          if (kot.generateBillStatus != true && widget.tableNo != null)
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: OutlinedButton.icon(
                        onPressed: () => _navigateToAddItemsForKot(kot),
                        icon: Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: AppColors.primaryBlueColor,
                        ),
                        label: AppText(
                          text: "Add Items",
                          style: appTextStyle(13, FontWeight.w600, AppColors.primaryBlueColor),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppColors.primaryBlueColor.withOpacity(0.3)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 40,
                    child: OutlinedButton.icon(
                      onPressed: () => _resendKotToKitchen(kot),
                      icon: Icon(
                        Icons.print_rounded,
                        size: 18,
                        color: Colors.orange.shade700,
                      ),
                      label: AppText(
                        text: "Print KOT",
                        style: appTextStyle(13, FontWeight.w600, Colors.orange.shade700),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.orange.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Change Table button for non-billed KOTs
          if (kot.generateBillStatus != true)
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: () => _showChangeTableDialog(kot),
                  icon: Icon(
                    Icons.swap_horiz_rounded,
                    size: 18,
                    color: AppColors.primaryBlueColor,
                  ),
                  label: AppText(
                    text: "Change Table",
                    style: appTextStyle(13, FontWeight.w600, AppColors.primaryBlueColor),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primaryBlueColor.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),

          // Print Cash Receipt button for generated bills (only when all items served)
          if (kot.generateBillStatus == true && _allItemsServed(kot))
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: () => _onPrintCashReceipt(kot),
                  icon: Icon(
                    Icons.receipt_long_rounded,
                    size: 18,
                    color: AppColors.primaryBlueColor,
                  ),
                  label: AppText(
                    text: "Print Cash Receipt",
                    style: appTextStyle(13, FontWeight.w600, AppColors.primaryBlueColor),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.primaryBlueColor.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
        ];
  }

  Future<void> _showChangeTableDialog(TableKotDetail kot) async {
    final kotController = context.read<KotController>();
    final branchId = widget.branchId ?? kotController.selectedBranchId;
    if (branchId == null) return;

    final tableController = context.read<BranchTableController>();
    await tableController.fetchBranchTables(context: context, branchId: branchId);

    final allTables = tableController.tables;
    if (!mounted) return;

    // Current table numbers for this KOT
    final currentTableNos = kot.tableNo?.split(',').map((e) => e.trim()).toSet() ?? <String>{};

    // Group tables by tableType, excluding current table(s)
    final grouped = <String, List<BranchTable>>{};
    for (final t in allTables) {
      if (currentTableNos.contains(t.tableNo?.trim())) continue;
      final type = t.tableType ?? 'Other';
      grouped.putIfAbsent(type, () => []).add(t);
    }
    final typeKeys = grouped.keys.toList();

    String? selectedTable;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.7,
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.lightBlue,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.swap_horiz_rounded,
                              color: AppColors.primaryBlueColor, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Change Table',
                                style: appTextStyle(
                                    18, FontWeight.w700, AppColors.primaryTextColor),
                              ),
                              if (kot.tableName != null || kot.tableNo != null)
                                Text(
                                  'Current: ${kot.tableName ?? kot.tableNo}',
                                  style: appTextStyle(
                                      13, FontWeight.w400, AppColors.mediumGrey),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: AppColors.borderColor),
                  // Table grid grouped by type
                  Expanded(
                    child: allTables.isEmpty
                        ? Center(
                            child: Text('No tables found',
                                style: appTextStyle(
                                    14, FontWeight.w500, AppColors.mediumGrey)),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                            itemCount: typeKeys.length,
                            itemBuilder: (_, groupIndex) {
                              final type = typeKeys[groupIndex];
                              final tables = grouped[type]!;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (groupIndex > 0)
                                    const SizedBox(height: 20),
                                  // Section header
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppColors.lightBlue,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      type,
                                      style: appTextStyle(
                                          13, FontWeight.w600, AppColors.primaryBlueColor),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  // Grid of table cards
                                  GridView.count(
                                    crossAxisCount: 4,
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                    childAspectRatio: 1,
                                    children: tables.map((table) {
                                      final tableNo = table.tableNo ?? '';
                                      final isSelected =
                                          selectedTable == tableNo;
                                      return GestureDetector(
                                        onTap: () {
                                          setSheetState(() {
                                            selectedTable = isSelected
                                                ? null
                                                : tableNo;
                                          });
                                        },
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.lightBlue
                                                : AppColors.whiteColor,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isSelected
                                                  ? AppColors.primaryBlueColor
                                                  : AppColors.borderColor,
                                              width: isSelected ? 2 : 1,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                isSelected
                                                    ? Icons.check_circle_rounded
                                                    : Icons.table_bar_outlined,
                                                size: 24,
                                                color: isSelected
                                                    ? AppColors.primaryBlueColor
                                                    : AppColors.darkGrey,
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                table.tableName ?? tableNo,
                                                style: appTextStyle(
                                                  12,
                                                  FontWeight.w600,
                                                  isSelected
                                                      ? AppColors.primaryBlueColor
                                                      : AppColors.primaryTextColor,
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                  // Bottom action bar
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      12 + MediaQuery.of(ctx).padding.bottom,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.whiteColor,
                      border: Border(
                        top: BorderSide(color: AppColors.borderColor),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: AppColors.borderColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                'Cancel',
                                style: appTextStyle(
                                    14, FontWeight.w600, AppColors.primaryTextColor),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: selectedTable == null
                                  ? null
                                  : () => Navigator.pop(ctx, selectedTable),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlueColor,
                                foregroundColor: AppColors.whiteColor,
                                disabledBackgroundColor: AppColors.fieldColor,
                                disabledForegroundColor: AppColors.mediumGrey,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                selectedTable == null
                                    ? 'Select a table'
                                    : 'Change Table',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 15),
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
          },
        );
      },
    );

    if (result != null && mounted) {
      final success = await kotController.changeKotTable(
        kotId: kot.kotId!,
        newTableNo: [result],
      );
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Table changed to $result'),
              backgroundColor: AppColors.green,
            ),
          );
          _fetchKotDetails();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to change table'),
              backgroundColor: AppColors.redColor,
            ),
          );
        }
      }
    }
  }

  Widget _buildInfoRow(String label, String value,
      {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            12,
            FontWeight.w500,
            AppColors.mediumGrey,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: AppText(
            text: value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: appTextStyle(
              12,
              isBold ? FontWeight.w700 : FontWeight.w600,
              valueColor ??
                  (isBold
                      ? AppColors.primaryBlueColor
                      : AppColors.primaryTextColor),
            ),
          ),
        ),
      ],
    );
  }

  Color _getKotTypeColor(String? kotType) {
    switch (kotType?.toLowerCase()) {
      case 'quickbillkot':
      case 'quick bill kot':
        return Colors.green;
      case 'generatekot':
      case 'generate kot':
        return AppColors.primaryBlueColor;
      default:
        return AppColors.primaryTextColor;
    }
  }

  Color _getPaymentStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return AppColors.green;
      case 'unpaid':
        return AppColors.yellow;
      case 'partial':
        return AppColors.yellow;
      default:
        return AppColors.primaryTextColor;
    }
  }

  Widget _buildItemRow(TableKotItem item) {
    final statusColor = _getItemStatusColor(item.status ?? 'Pending');
    final isCancelled = item.status?.toLowerCase() == 'cancelled';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: qty + name + amount + delete
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isCancelled
                      ? AppColors.redColor.withOpacity(0.1)
                      : AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: AppText(
                  text: "${item.quantity ?? 1}x",
                  style: appTextStyle(
                    11,
                    FontWeight.w700,
                    isCancelled ? AppColors.redColor : AppColors.primaryBlueColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: item.itemName ?? 'Item',
                      style: appTextStyle(
                        12,
                        FontWeight.w600,
                        isCancelled
                            ? AppColors.mediumGrey
                            : AppColors.primaryTextColor,
                      ),
                    ),
                    if (item.variantName != null)
                      AppText(
                        text: item.variantName!,
                        style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                      ),
                  ],
                ),
              ),
              AppText(
                text: "₹${item.amount?.toStringAsFixed(2) ?? '0.00'}",
                style: appTextStyle(
                  12,
                  FontWeight.w600,
                  isCancelled ? AppColors.mediumGrey : AppColors.primaryTextColor,
                ),
              ),
              if (item.status?.toLowerCase() == 'pending' && widget.tableNo != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showCancelItemSheet(item),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.redColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.delete_outline,
                      size: 16,
                      color: AppColors.redColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                 "${ item.kotbatch ?? '-'} | ${_formatDate(item.createdAt ?? '-')}",
                  style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.status ?? 'Pending',
                  style: appTextStyle(10, FontWeight.w600, statusColor),
                ),
              ),
            ],
          ),
          // Note
          if (item.note != null && item.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.event_note_outlined, size: 12, color: AppColors.mediumGrey),
                const SizedBox(width: 4),
                Expanded(
                  child: AppText(
                    text: item.note!,
                    style: appTextStyle(10, FontWeight.w500, AppColors.mediumGrey),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showCancelItemSheet(TableKotItem item) {
    final reasonController = TextEditingController();
    int cancelQuantity = 1;
    final maxQty = item.quantity ?? 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: "Cancel Item - ${item.itemName ?? 'Item'}",
                    style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  if (item.variantName != null) ...[  
                    const SizedBox(height: 4),
                    AppText(
                      text: item.variantName!,
                      style: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
                    ),
                  ],
                  const SizedBox(height: 20),
                  // Quantity selector
                  AppText(
                    text: "Cancel Quantity",
                    style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildQtyButton(
                        icon: Icons.remove,
                        onTap: cancelQuantity > 1
                            ? () => setSheetState(() => cancelQuantity--)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: AppText(
                          text: "$cancelQuantity / $maxQty",
                          style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
                        ),
                      ),
                      _buildQtyButton(
                        icon: Icons.add,
                        onTap: cancelQuantity < maxQty
                            ? () => setSheetState(() => cancelQuantity++)
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Reason field
                  AppText(
                    text: "Reason",
                    style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: "Enter reason for cancellation",
                      hintStyle: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: AppColors.primaryBlueColor),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Confirm button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () async {
                        final reason = reasonController.text.trim();
                        if (reason.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a reason')),
                          );
                          return;
                        }
                        Navigator.pop(ctx);
                        final kotController = this.context.read<KotController>();
                        final success = await kotController.cancelKotItem(
                          context: this.context,
                          kotItemId: item.kotItemId!,
                          cancelQuantity: cancelQuantity,
                          reason: reason,
                        );
                        if (success) {
                          // Print item cancel slip to configured printers
                          final remainingQty = (item.quantity ?? 0) - cancelQuantity;
                          await _printCancelSlip(
                            cancelData: {
                              'kotNo': _getKotNoForItem(item),
                              'kotBatch': item.kotbatch ?? '-',
                              'itemName': item.itemName ?? 'Unknown',
                              'variantName': item.variantName,
                              'totalQty': item.quantity ?? 0,
                              'cancelQty': cancelQuantity,
                              'remainingQty': remainingQty,
                              'reason': reason,
                              'categoryId': item.categoryId,
                            },
                            type: 'itemCancel',
                          );
                          _fetchKotDetails();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.redColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: AppText(
                        text: "Confirm Cancel",
                        style: appTextStyle(14, FontWeight.w700, Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQtyButton({required IconData icon, VoidCallback? onTap}) {
    final isEnabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isEnabled
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isEnabled
                ? AppColors.primaryBlueColor.withOpacity(0.3)
                : Colors.grey.shade300,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isEnabled ? AppColors.primaryBlueColor : Colors.grey.shade400,
        ),
      ),
    );
  }

  bool _allItemsPending(TableKotDetail kot) {
    if (kot.items == null || kot.items!.isEmpty) return false;
    return kot.items!.every((item) {
      return item.status?.toLowerCase() == 'pending';
    });
  }

  bool _allItemsServed(TableKotDetail kot) {
    if (kot.items == null || kot.items!.isEmpty) return false;
    return kot.items!.every((item) {
      final status = item.status?.toLowerCase();
      return status == 'served' || status == 'cancelled';
    });
  }

  // ==================== MERGE KOT ====================

  void _showMergeKotDialog() {
    // Filter KOTs: only those where all items are served (status == completed)
    final eligibleKots = _kotList.where((kot) {
      return _allItemsServed(kot) &&
          kot.status?.toLowerCase() == 'completed' &&
          kot.generateBillStatus != true &&
          kot.kotId != null;
    }).toList();

    if (eligibleKots.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('At least 2 eligible KOTs (all items served) are required to merge'),
          backgroundColor: AppColors.redColor,
        ),
      );
      return;
    }

    Set<int> selectedKotIds = {};

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.merge_type_rounded,
                      color: AppColors.primaryBlueColor,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: "Merge KOT",
                          style: appTextStyle(
                            16,
                            FontWeight.w700,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          text: "Select KOTs to merge",
                          style: appTextStyle(
                            11,
                            FontWeight.w400,
                            AppColors.mediumGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: eligibleKots.length,
                  itemBuilder: (context, index) {
                    final kot = eligibleKots[index];
                    final isSelected = selectedKotIds.contains(kot.kotId);
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          if (isSelected) {
                            selectedKotIds.remove(kot.kotId);
                          } else {
                            selectedKotIds.add(kot.kotId!);
                          }
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlueColor.withOpacity(0.08)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 20,
                              color: isSelected
                                  ? AppColors.primaryBlueColor
                                  : AppColors.mediumGrey,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    text: kot.kotNo ?? '-',
                                    style: appTextStyle(
                                      13,
                                      FontWeight.w700,
                                      AppColors.primaryTextColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      AppText(
                                        text: kot.customerName ?? 'Walk-in',
                                        style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                                      ),
                                      const SizedBox(width: 8),
                                      AppText(
                                        text: "${kot.items?.length ?? 0} items",
                                        style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            AppText(
                              text: "₹${kot.total?.toStringAsFixed(2) ?? '0.00'}",
                              style: appTextStyle(
                                13,
                                FontWeight.w700,
                                AppColors.primaryBlueColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: AppText(
                    text: "Cancel",
                    style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                  ),
                ),
                ElevatedButton(
                  onPressed: selectedKotIds.length >= 2
                      ? () {
                          Navigator.pop(dialogContext);
                          _onMergeKots(selectedKotIds.toList());
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    disabledBackgroundColor: AppColors.primaryBlueColor.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: AppText(
                    text: "Merge (${selectedKotIds.length})",
                    style: appTextStyle(14, FontWeight.w700, Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _onMergeKots(List<int> kotIds) async {
    final kotController = context.read<KotController>();
    final success = await kotController.mergeKots(
      context: context,
      kotIds: kotIds,
    );
    if (success) {
      _fetchKotDetails();
    }
  }

  Future<void> _showDeleteKotDialog(TableKotDetail kot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.redColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.redColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppText(
                  text: "Delete KOT",
                  style: appTextStyle(
                    18,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: "Do you Want Delete this KOT?",
                style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.redColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.redColor.withOpacity(0.15),
                  ),
                ),
                child: Column(
                  children: [
                    _buildDialogInfoRow("KOT No", kot.kotNo ?? '-'),
                    const SizedBox(height: 8),
                    _buildDialogInfoRow("Customer", kot.customerName ?? 'Walk-in'),
                    const SizedBox(height: 8),
                    _buildDialogInfoRow("Items", "${kot.items?.length ?? 0}"),
                    if (kot.total != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Divider(
                          height: 1,
                          color: AppColors.redColor.withOpacity(0.2),
                        ),
                      ),
                      _buildDialogInfoRow(
                        "Total",
                        "₹${kot.total!.toStringAsFixed(2)}",
                        isBold: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.redColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: AppText(
                text: "Confirm",
                style: appTextStyle(14, FontWeight.w700, Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      _onDeleteKot(kot);
    }
  }

  Future<void> _onDeleteKot(TableKotDetail kot) async {
    if (kot.kotId == null) return;
    final kotController = context.read<KotController>();
    final success = await kotController.deleteKot(
      context: context,
      kotId: kot.kotId!,
    );
    if (success) {
      // Print KOT delete slip to configured printers
      final items = (kot.items ?? [])
          .map((item) => {
                'itemName': item.itemName ?? 'Unknown',
                'variantName': item.variantName,
                'quantity': item.quantity ?? 0,
                'kotBatch': item.kotbatch ?? '-',
                'status': 'Cancelled',
                'categoryId': item.categoryId,
              })
          .toList();
      await _printCancelSlip(
        cancelData: {
          'kotNo': kot.kotNo ?? '-',
          'items': items,
        },
        type: 'kotDelete',
      );
      _fetchKotDetails();
    }
  }

  Future<void> _showGenerateBillDialog(TableKotDetail kot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.receipt_outlined,
                  color: AppColors.primaryBlueColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppText(
                  text: "Generate Bill",
                  style: appTextStyle(
                    18,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: "Generate bill for this KOT?",
                style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primaryBlueColor.withOpacity(0.15),
                  ),
                ),
                child: Column(
                  children: [
                    _buildDialogInfoRow("KOT No", kot.kotNo ?? '-'),
                    const SizedBox(height: 8),
                    _buildDialogInfoRow("Customer", kot.customerName ?? 'Walk-in'),
                    const SizedBox(height: 8),
                    _buildDialogInfoRow("Order Type", kot.orderTypeName ?? '-'),
                    if (kot.total != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Divider(
                          height: 1,
                          color: AppColors.primaryBlueColor.withOpacity(0.2),
                        ),
                      ),
                      _buildDialogInfoRow(
                        "Total",
                        "₹${kot.total!.toStringAsFixed(2)}",
                        isBold: true,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: AppText(
                text: "Cancel",
                style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: AppText(
                text: "Confirm",
                style: appTextStyle(14, FontWeight.w700, Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      _onGenerateBill(kot);
    }
  }

  Widget _buildDialogInfoRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: label,
          style: appTextStyle(
            13,
            isBold ? FontWeight.w700 : FontWeight.w500,
            AppColors.primaryTextColor,
          ),
        ),
        AppText(
          text: value,
          style: appTextStyle(
            13,
            isBold ? FontWeight.w700 : FontWeight.w600,
            isBold ? AppColors.primaryBlueColor : AppColors.primaryTextColor,
          ),
        ),
      ],
    );
  }

  Future<void> _onGenerateBill(TableKotDetail kot) async {
    if (kot.kotId == null) return;
    final kotController = context.read<KotController>();
    final billResponse = await kotController.generateBill(
      context: context,
      kotId: kot.kotId!,
    );
    if (billResponse != null) {
      final billNo = billResponse['billNo'] as String?;
      final invoiceNumber = billResponse['invoiceNumber'] as String?;
      log('Bill generated for KOT: ${kot.kotNo}, billNo: $billNo, invoiceNumber: $invoiceNumber');

      // Store billNo and invoiceNumber on the KOT for reprinting
      if (billNo != null) {
        kot.billNo = billNo;
      }
      if (invoiceNumber != null) {
        kot.invoiceNumber = invoiceNumber;
      }

      // Extract bill creation date from API response
      final billCreatedAt = billResponse['createdAt'] as String?;

      // Print cash receipt using KOT data with actual bill number
      await _printCashReceipt(kot, billNo: billNo, billCreatedAt: billCreatedAt);

      // Refresh the unbilled KOTs list so the parent screen updates immediately
      if (mounted) {
        final branchId = widget.branchId ?? kotController.selectedBranchId;
        if (branchId != null) {
          kotController.fetchUnbilledKots(branchId: branchId);
        }
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _resendKotToKitchen(TableKotDetail kot) async {
    if (kot.kotNo == null) return;

    final hasIpPrinters = _apiPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasIpPrinters && !hasBluetooth) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.print_disabled, color: Colors.orange.shade700, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    text: 'No Printers Configured',
                    style: appTextStyle(16, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                ),
              ],
            ),
            content: AppText(
              text: 'Please configure KOT printers in Printer Settings first.',
              style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('OK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Fetch full KOT details
    if (!mounted) return;
    final kotController = context.read<KotController>();
    final kotDetails = await kotController.fetchKotByKotNo(
      context: context,
      kotNo: kot.kotNo!,
    );

    if (kotDetails == null || !mounted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to fetch KOT details'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Inject tableName so the KOT receipt shows the name instead of number
    if (widget.tableName != null) {
      kotDetails['tableName'] = widget.tableName!;
    }

    // Show printer dialog with scanning animation and retry
    List<Map<String, dynamic>> allItems = [];
    if (kotDetails['items'] is List) {
      allItems = (kotDetails['items'] as List).cast<Map<String, dynamic>>();
    }

    final List<String> printerErrors = [];
    final List<String> printerSuccesses = [];
    final List<KotPrinterListResponseModel> failedPrinters = [];
    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;
    int retryCount = 0;
    const int maxDialogRetries = 3;

    if (!mounted) return;

    Future<void> printToSinglePrinter(KotPrinterListResponseModel printer) async {
      final assignedCategoryIds = printer.assignedCategories
              ?.map((c) => c.categoryId)
              .whereType<int>()
              .toSet() ??
          <int>{};

      List<Map<String, dynamic>> itemsForPrinter;
      if (assignedCategoryIds.isEmpty) {
        itemsForPrinter = allItems;
      } else {
        itemsForPrinter = allItems.where((item) {
          final itemCategoryId = item['categoryId'] as int?;
          return itemCategoryId != null && assignedCategoryIds.contains(itemCategoryId);
        }).toList();
      }

      if (itemsForPrinter.isEmpty) return;

      final filteredKotDetails = Map<String, dynamic>.from(kotDetails);
      filteredKotDetails['items'] = itemsForPrinter;

      final addressParts = (printer.address ?? '').split(':');
      final ip = addressParts.isNotEmpty ? addressParts[0] : '';
      final port = addressParts.length > 1
          ? (int.tryParse(addressParts[1]) ?? 9100)
          : 9100;
      final name = printer.name ?? 'Unknown';

      if (ip.isEmpty) {
        printerErrors.add('$name: Invalid IP');
        failedPrinters.add(printer);
        return;
      }

      try {
        final result = await _thermalPrintService.printKotToIP(
          ip: ip,
          port: port,
          kotData: filteredKotDetails,
          is80mm: _kotIs80mm,
        );
        if (result.success) {
          printerSuccesses.add('$name: Sent successfully');
        } else {
          printerErrors.add('$name: ${result.message}');
          failedPrinters.add(printer);
        }
      } catch (e) {
        printerErrors.add('$name: $e');
        failedPrinters.add(printer);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              // Fetch KOT print count from GeneralSettings
              final printCounts = await _fetchPrintCounts();
              final kotPrintCount = printCounts['kotReceiptPrintCount'] ?? 1;

              for (int copy = 0; copy < kotPrintCount; copy++) {
                if (hasIpPrinters) {
                  final activePrinters = _apiPrinters.where((p) => p.isActive == true).toList();
                  final kotPrinters = activePrinters.where((p) =>
                      p.isKot == true || p.isPrintAll == true).toList();

                  for (final printer in kotPrinters) {
                    await printToSinglePrinter(printer);
                  }
                }

                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    final result = await _thermalPrintService.printKotBluetooth(
                      kotDetails,
                      is80mm: _kotIs80mm,
                    );
                    if (result.success) {
                      printerSuccesses.add('Bluetooth: Sent successfully${kotPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                    } else {
                      printerErrors.add('Bluetooth: ${result.message}');
                      btFailed = true;
                    }
                  } else {
                    printerErrors.add('Bluetooth: Not connected');
                    btFailed = true;
                  }
                }
              }

              if (dialogContext.mounted) {
                setDialogState(() {
                  isPrinting = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPrinting
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : (printerErrors.isEmpty
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isPrinting
                        ? Icons.print_rounded
                        : (printerErrors.isEmpty
                            ? Icons.check_circle
                            : Icons.warning_rounded),
                    color: isPrinting
                        ? AppColors.primaryBlueColor
                        : (printerErrors.isEmpty
                            ? Colors.green.shade700
                            : Colors.orange.shade700),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Sending to Kitchen...'
                        : printerErrors.isEmpty
                            ? 'KOT Sent Successfully'
                            : 'Print Status',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connecting to kitchen printers...',
                          style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sending KOT to assigned printers',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mediumGrey.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (printerSuccesses.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Successful',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerSuccesses.map((message) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check, color: Colors.green.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (printerErrors.isNotEmpty) const SizedBox(height: 16),
                        ],
                        if (printerErrors.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Issues',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerErrors.map((error) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close, color: Colors.red.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (printerSuccesses.isEmpty && printerErrors.isEmpty) ...[
                          Center(
                            child: Text(
                              'No printers processed',
                              style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    if (failedPrinters.isNotEmpty && retryCount < maxDialogRetries)
                      TextButton(
                        onPressed: () async {
                          setDialogState(() {
                            isPrinting = true;
                          });

                          printerErrors.clear();
                          printerSuccesses.clear();
                          final retryPrinters = List<KotPrinterListResponseModel>.from(failedPrinters);
                          failedPrinters.clear();

                          for (final printer in retryPrinters) {
                            await printToSinglePrinter(printer);
                          }

                          if (btFailed && hasBluetooth && _thermalPrintService.isConnected) {
                            final result = await _thermalPrintService.printKotBluetooth(
                              kotDetails,
                              is80mm: _kotIs80mm,
                            );
                            if (result.success) {
                              printerSuccesses.add('Bluetooth: Sent successfully');
                            } else {
                              printerErrors.add('Bluetooth: ${result.message}');
                            }
                          }

                          retryCount++;
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                            });
                          }
                        },
                        child: Text(
                          'Retry (${maxDialogRetries - retryCount} left)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
          );
        },
      ),
    );
  }

  void _showKotStatusUpdateSheet(TableKotDetail kot) {
    final pendingBatches = (kot.items ?? [])
        .where((item) =>
            item.status?.toLowerCase() == 'pending' &&
            item.kotbatch != null &&
            item.kotbatch!.isNotEmpty)
        .map((item) => item.kotbatch!)
        .toSet()
        .toList();

    final selectedBatches = <String>{...pendingBatches};

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.whiteColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: AppText(
                text: "Update KOT Status - #${kot.kotNo ?? '-'}",
                style: appTextStyle(15, FontWeight.w700, AppColors.primaryTextColor),
              ),
              content: pendingBatches.isEmpty
                  ? AppText(
                      text: "No pending batches found.",
                      style: appTextStyle(13, FontWeight.w500, AppColors.mediumGrey),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: "Select KOT Batches",
                          style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                        ),
                        const SizedBox(height: 8),
                        ...pendingBatches.map((batch) {
                          final isSelected = selectedBatches.contains(batch);
                          return CheckboxListTile(
                            value: isSelected,
                            onChanged: (val) {
                              setDialogState(() {
                                if (val == true) {
                                  selectedBatches.add(batch);
                                } else {
                                  selectedBatches.remove(batch);
                                }
                              });
                            },
                            title: AppText(
                              text: "Batch: $batch",
                              style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColors.primaryBlueColor,
                            controlAffinity: ListTileControlAffinity.leading,
                            dense: true,
                          );
                        }),
                      ],
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: AppText(
                    text: "Cancel",
                    style: appTextStyle(14, FontWeight.w600, AppColors.mediumGrey),
                  ),
                ),
                ElevatedButton(
                  onPressed: pendingBatches.isEmpty || selectedBatches.isEmpty
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          if (kot.kotId != null) {
                            final kotController = context.read<KotController>();
                            final success = await kotController.updateKotStatus(
                              context: context,
                              kotId: kot.kotId!,
                              status: 'Completed',
                              kotBatch: selectedBatches.toList(),
                            );
                            if (success) {
                              _fetchKotDetails();
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: AppText(
                    text: "Complete",
                    style: appTextStyle(14, FontWeight.w700, Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _getItemStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'served':
        return AppColors.green;
      case 'preparing':
        return AppColors.primaryBlueColor;
      case 'pending':
        return AppColors.yellow;
      case 'cancelled':
        return AppColors.redColor;
      default:
        return AppColors.mediumGrey;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.green;
      case 'pending':
        return AppColors.yellow;
      case 'cancelled':
        return AppColors.redColor;
      default:
        return AppColors.primaryBlueColor;
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return dateStr;
    }
  }

  // ==================== GENERAL SETTINGS (PRINT COUNTS) ====================

  /// Fetch print counts from GeneralSettings API for current branch
  Future<Map<String, int>> _fetchPrintCounts() async {
    try {
      final controller = context.read<GeneralSettingsController>();
      await controller.fetchGeneralSettings(context: context);
      final settings = controller.getGeneralSettings;
      final branchId = widget.branchId;
      if (settings.isNotEmpty && branchId != null) {
        final branchSettings = settings.firstWhere(
          (s) => s.branchId == branchId,
          orElse: () => settings.first,
        );
        return {
          'kotReceiptPrintCount': branchSettings.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount': branchSettings.cashReceiptPrintCount ?? 1,
        };
      } else if (settings.isNotEmpty) {
        return {
          'kotReceiptPrintCount': settings.first.kotReceiptPrintCount ?? 1,
          'cashReceiptPrintCount': settings.first.cashReceiptPrintCount ?? 1,
        };
      }
    } catch (e) {
      log('Error fetching print counts: $e');
    }
    return {'kotReceiptPrintCount': 1, 'cashReceiptPrintCount': 1};
  }

  // ==================== CASH RECEIPT PRINTING ====================

  /// Print cash receipt using already loaded KOT data
  Future<void> _onPrintCashReceipt(TableKotDetail kot) async {
    await _printCashReceipt(kot, billNo: kot.billNo);
  }

  /// Print cash receipt after bill generation — only to printers with isCash = true
  /// Uses KOT data directly (no billNo needed)
  Future<void> _printCashReceipt(TableKotDetail kot, {String? billNo, String? billCreatedAt}) async {
    // Filter printers: only active printers with isCash print type
    final cashPrinters = _apiPrinters
        .where((p) => p.isActive == true && p.isCash == true)
        .toList();

    final hasCashIpPrinters = cashPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasCashIpPrinters && !hasBluetooth) {
      log('Cash Receipt: No cash-type printers configured, skipping');
      return;
    }
    if (!mounted) return;

    // Prepare receipt data before showing dialog
    ReceiptData? receiptData;
    ReceiptTemplateModel? template;
    String? prepareError;

    try {
      // 1. Get receipt template
      template = await _getReceiptTemplate();

      // 2. Get store & branch details
      final storeDetails = await _getStoreDetails();
      final branchId = widget.branchId;
      final branchDetails = branchId != null
          ? await _getBranchDetails(branchId)
          : null;

      // 3. Build receipt data from KOT
      receiptData = await _buildReceiptDataFromKot(
        kot: kot,
        storeDetails: storeDetails,
        branchDetails: branchDetails,
        billNo: billNo,
        billCreatedAt: billCreatedAt,
      );
    } catch (e) {
      log('Cash Receipt: Error preparing data: $e');
      prepareError = e.toString();
    }

    if (receiptData == null || template == null || !mounted) {
      if (prepareError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to prepare cash receipt: $prepareError'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Show printer dialog with searching animation and retry
    final List<String> printerErrors = [];
    final List<String> printerSuccesses = [];
    final List<KotPrinterListResponseModel> failedPrinters = [];
    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;
    int retryCount = 0;
    const int maxDialogRetries = 3;

    // Capture for use inside dialog closure
    final ReceiptData finalReceiptData = receiptData;
    final ReceiptTemplateModel finalTemplate = template;

    Future<void> printToSingleCashPrinter(KotPrinterListResponseModel printer) async {
      final addressParts = (printer.address ?? '').split(':');
      final ip = addressParts.isNotEmpty ? addressParts[0] : '';
      final port = addressParts.length > 1
          ? (int.tryParse(addressParts[1]) ?? 9100)
          : 9100;
      final name = printer.name ?? 'Unknown Printer';

      if (ip.isEmpty) {
        printerErrors.add('$name: Invalid IP address');
        failedPrinters.add(printer);
        return;
      }

      try {
        final result = await _thermalPrintService.printReceiptToIP(
          ip: ip,
          port: port,
          receiptData: finalReceiptData,
          template: finalTemplate,
        );
        if (result.success) {
          printerSuccesses.add('$name: Print sent successfully');
        } else {
          printerErrors.add('$name: ${result.message}');
          failedPrinters.add(printer);
        }
      } catch (e) {
        printerErrors.add('$name: $e');
        failedPrinters.add(printer);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              // Fetch cash receipt print count from GeneralSettings
              final printCounts = await _fetchPrintCounts();
              final cashPrintCount = printCounts['cashReceiptPrintCount'] ?? 1;

              for (int copy = 0; copy < cashPrintCount; copy++) {
                // Print to all cash-type IP printers
                for (final printer in cashPrinters) {
                  await printToSingleCashPrinter(printer);
                }

                // Print to Bluetooth if enabled
                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    try {
                      final result = await _thermalPrintService.printReceipt(
                        receiptData: finalReceiptData,
                        template: finalTemplate,
                      );
                      if (result.success) {
                        printerSuccesses.add('Bluetooth Printer: Print sent successfully${cashPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                      } else {
                        printerErrors.add('Bluetooth Printer: ${result.message}');
                        btFailed = true;
                      }
                    } catch (e) {
                      printerErrors.add('Bluetooth Printer: $e');
                      btFailed = true;
                    }
                  } else {
                    printerErrors.add('Bluetooth Printer: Not connected');
                    btFailed = true;
                  }
                }
              }

              if (dialogContext.mounted) {
                setDialogState(() {
                  isPrinting = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPrinting
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : (printerErrors.isEmpty
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isPrinting
                        ? Icons.print_rounded
                        : (printerErrors.isEmpty
                            ? Icons.check_circle
                            : Icons.warning_rounded),
                    color: isPrinting
                        ? AppColors.primaryBlueColor
                        : (printerErrors.isEmpty
                            ? Colors.green.shade700
                            : Colors.orange.shade700),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Printing Cash Receipt...'
                        : (printerErrors.isEmpty
                            ? 'Receipt Printed Successfully'
                            : 'Print Status'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connecting to cash printers...',
                          style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Sending cash receipt to assigned printers',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mediumGrey.withOpacity(0.7),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (printerSuccesses.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Successful',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerSuccesses.map((message) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check, color: Colors.green.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      message,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (printerErrors.isNotEmpty) const SizedBox(height: 16),
                        ],
                        if (printerErrors.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Issues',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerErrors.map((error) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close, color: Colors.red.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (printerSuccesses.isEmpty && printerErrors.isEmpty) ...[
                          Center(
                            child: Text(
                              'No printers processed',
                              style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    if (printerErrors.isNotEmpty && retryCount < maxDialogRetries)
                      TextButton(
                        onPressed: () async {
                          // Only toggle isPrinting for UI; keep printStarted=true
                          // so the original microtask does NOT re-fire
                          setDialogState(() {
                            isPrinting = true;
                          });

                          printerErrors.clear();
                          printerSuccesses.clear();
                          final retryList = List<KotPrinterListResponseModel>.from(failedPrinters);
                          failedPrinters.clear();

                          for (final printer in retryList) {
                            await printToSingleCashPrinter(printer);
                          }

                          bool newBtFailed = false;
                          if (btFailed) {
                            if (_thermalPrintService.isConnected) {
                              try {
                                final result = await _thermalPrintService.printReceipt(
                                  receiptData: finalReceiptData,
                                  template: finalTemplate,
                                );
                                if (result.success) {
                                  printerSuccesses.add('Bluetooth Printer: Print sent successfully');
                                } else {
                                  printerErrors.add('Bluetooth Printer: ${result.message}');
                                  newBtFailed = true;
                                }
                              } catch (e) {
                                printerErrors.add('Bluetooth Printer: $e');
                                newBtFailed = true;
                              }
                            } else {
                              printerErrors.add('Bluetooth Printer: Not connected');
                              newBtFailed = true;
                            }
                          }

                          btFailed = newBtFailed;
                          retryCount++;
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                            });
                          }
                        },
                        child: Text(
                          'Retry',
                          style: TextStyle(
                            color: AppColors.primaryBlueColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'OK',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
          );
        },
      ),
    );
  }

  /// Get customized receipt template (same logic as SaleInvoiceScreen)
  Future<ReceiptTemplateModel> _getReceiptTemplate() async {
    final controller = context.read<ReceiptTemplateController>();
    final settings = await controller.fetchSelectedTemplateSettings(
      context: context,
      showLoader: false,
    );

    ReceiptTemplateModel template;
    switch (settings?.templateId) {
      case 'compact_58mm':
        template = ReceiptTemplates.compact58mm;
        break;
      case 'standard_58mm':
        template = ReceiptTemplates.standard58mm;
        break;
      case 'standard_80mm':
        template = ReceiptTemplates.standard80mm;
        break;
      case 'detailed_80mm':
        template = ReceiptTemplates.detailed80mm;
        break;
      case 'retail_80mm_qr':
        template = ReceiptTemplates.retail80mmWithQR;
        break;
      default:
        template = ReceiptTemplates.standard80mm;
    }

    if (settings?.defaultSettings == null) return template;

    final api = settings!.defaultSettings!;
    final footer = api.footer;
    final cols = api.itemColumns;

    final apiHeader = api.header;

    return template.copyWith(
      showLogo: api.showLogo ?? template.showLogo,
      showQrCode: api.showQrCode ?? template.showQrCode,
      showBarcode: api.showBarcode ?? template.showBarcode,
      showMrp: api.showMrp ?? template.showMrp,
      showSavings: api.showSavings ?? template.showSavings,
      showTaxBreakdown: api.showTaxBreakdown ?? template.showTaxBreakdown,
      showAmountInWords: api.showAmountInWords ?? template.showAmountInWords,
      showCashReceived: api.showCashReceived ?? template.showCashReceived,
      showBalanceGiven: api.showBalanceGiven ?? template.showBalanceGiven,
      header: template.header.copyWith(
        showStoreName: apiHeader?.showStoreName ?? template.header.showStoreName,
        showStoreAddress: apiHeader?.showStoreAddress ?? template.header.showStoreAddress,
        showStorePhone: apiHeader?.showStorePhone ?? template.header.showStorePhone,
        showGstNumber: apiHeader?.showGstNumber ?? template.header.showGstNumber,
        showCustomerName: apiHeader?.showCustomerName ?? template.header.showCustomerName,
      ),
      itemConfig: template.itemConfig.copyWith(
        showHsn: cols?.showHsn ?? template.itemConfig.showHsn,
        showMrp: cols?.showMrp ?? api.showMrp ?? template.itemConfig.showMrp,
        showRate: cols?.showRate ?? template.itemConfig.showRate,
      ),
      footer: template.footer.copyWith(
        showThankYouMessage:
            footer?.showThankYouMessage ?? template.footer.showThankYouMessage,
        thankYouMessage:
            footer?.thankYouMessage ?? template.footer.thankYouMessage,
        showReturnPolicy:
            footer?.showReturnPolicy ?? template.footer.showReturnPolicy,
        returnPolicyText:
            footer?.returnPolicyText ?? template.footer.returnPolicyText,
        customMessage: footer?.customMessage,
      ),
    );
  }

  Future<GetStoreDetails?> _getStoreDetails() async {
    try {
      final ctrl = Provider.of<CompanySettingsController>(
        context,
        listen: false,
      );
      if (ctrl.getStoreDetails.isNotEmpty) return ctrl.getStoreDetails.first;

      final api = ApiProvider();
      final storeId = await SecureStorage.getStoreId();
      if (storeId != null && storeId.isNotEmpty) {
        final resp = await api.get(
          '/api/StoreSetup/$storeId',
          requiresAuth: true,
        );
        if (resp != null) return GetStoreDetails.fromJson(resp);
      } else {
        final resp = await api.get('/api/StoreSetup', requiresAuth: true);
        final list = getStoreDetailsFromJson(jsonEncode(resp));
        if (list.isNotEmpty) return list.first;
      }
    } catch (e) {
      log('Cash Receipt: store details error: $e');
    }
    // Fallback: load store details from local DB
    try {
      final dao = StoreDataDao(AppDatabase.instance);
      final store = await dao.getFirstStore();
      if (store != null) {
        return GetStoreDetails(
          id: store.id,
          adminId: store.adminId,
          storeName: store.storeName,
          businessType: store.businessType,
          phone: store.phone,
          email: store.email,
          address: store.address,
          city: store.city,
          state: store.state,
          gstin: store.gstin,
          logo: store.logo,
        );
      }
    } catch (e) {
      log('Cash Receipt: local DB store fallback error: $e');
    }
    return null;
  }

  Future<Branch?> _getBranchDetails(int branchId) async {
    try {
      final resp = await ApiProvider().get('/api/Branch', requiresAuth: true);
      final data = getBranchDetailsFromJson(jsonEncode(resp));
      if (data.branches != null) {
        return data.branches!.firstWhere(
          (b) => b.id == branchId,
          orElse: () => data.branches!.first,
        );
      }
    } catch (e) {
      log('Cash Receipt: branch details error: $e');
    }
    return null;
  }

  /// Build ReceiptData from KOT data (using kotNo as invoice number)
  Future<ReceiptData> _buildReceiptDataFromKot({
    required TableKotDetail kot,
    GetStoreDetails? storeDetails,
    Branch? branchDetails,
    String? billNo,
    String? billCreatedAt,
  }) async {
    // Only include non-cancelled items
    final items = (kot.items ?? [])
        .where((item) => item.status?.toLowerCase() != 'cancelled')
        .toList();
    final invoiceNo = kot.invoiceNumber ?? billNo ?? kot.kotNo ?? 'N/A';
    final customerName = kot.customerName?.trim();
    final subtotal = kot.subtotal ?? 0.0;
    final tax = kot.tax ?? 0.0;
    final total = kot.total ?? 0.0;

    // Look up MRP from local Items DB (API doesn't return MRP)
    final itemDao = ItemDao(AppDatabase.instance);
    final mrpMap = <int, double>{};
    for (final item in items) {
      if (item.itemId != null && !mrpMap.containsKey(item.itemId)) {
        try {
          final dbItem = await itemDao.getById(item.itemId!);
          mrpMap[item.itemId!] = dbItem.mrp;
        } catch (_) {}
      }
    }

    // Build receipt items from KOT items
    final receiptItems = items.map((item) {
      final mrp = (item.itemId != null ? mrpMap[item.itemId!] : null) ?? item.mrp ?? item.rate ?? 0.0;
      final rate = item.rate ?? 0.0;
      final qty = (item.quantity ?? 0).toDouble();
      final amount = item.amount ?? (rate * qty);
      final taxPercent = item.taxPercent ?? 0.0;
      final taxAmount = item.tax ?? 0.0;
      final discountPercent = item.discountPercent ?? 0.0;
      final savings = (mrp - rate) * qty;

      String name = item.itemName ?? 'Unknown Item';
      if (item.variantName != null && item.variantName!.isNotEmpty) {
        name = '$name (${item.variantName})';
      }
      return ReceiptItemData(
        name: name,
        quantity: qty,
        mrp: mrp,
        rate: rate,
        amount: amount,
        discountPercent: discountPercent,
        discountAmount: 0.0,
        taxPercent: taxPercent,
        taxAmount: taxAmount,
        savings: savings > 0 ? savings : 0.0,
        note: item.note,
      );
    }).toList();

    // Calculate discount from items
    final discountAmount = items.fold(0.0, (sum, item) {
      final quantity = (item.quantity ?? 0).toDouble();
      final rate = item.rate ?? 0.0;
      final dp = item.discountPercent ?? 0.0;
      if (dp > 0) return sum + ((rate * quantity) * (dp / 100));
      return sum;
    });

    // Bill generated time from API response, fallback to current time
    DateTime kotDate;
    if (billCreatedAt != null) {
      try {
        kotDate = DateTime.parse(billCreatedAt);
      } catch (_) {
        kotDate = DateTime.now();
      }
    } else {
      kotDate = DateTime.now();
    }

    // Store info
    final storeName = storeDetails?.storeName ?? 'Store';
    final storePhone = storeDetails?.phone;
    final storeEmail = storeDetails?.email;
    final storeGstin = storeDetails?.gstin;

    // Branch address
    String? fullAddress;
    if (branchDetails != null) {
      final parts = <String>[];
      if (branchDetails.address?.isNotEmpty == true)
        parts.add(branchDetails.address!);
      if (branchDetails.city?.isNotEmpty == true)
        parts.add(branchDetails.city!);
      if (branchDetails.state?.isNotEmpty == true)
        parts.add(branchDetails.state!);
      if (branchDetails.pincode?.isNotEmpty == true)
        parts.add(branchDetails.pincode!);
      fullAddress = parts.join(', ');
    }

    // Logo from store
    String? logoPath;
    final storeLogo = storeDetails?.logo;
    if (storeLogo != null && storeLogo.isNotEmpty) {
      if (storeLogo.startsWith('http')) {
        logoPath = storeLogo;
      } else if (storeLogo.startsWith('assets/')) {
        logoPath = storeLogo;
      } else {
        // Server-relative path (e.g. '/uploads/...' or 'uploads/...')
        logoPath = storeLogo.startsWith('/')
            ? '${ApiEndpoint.baseUrl}$storeLogo'
            : '${ApiEndpoint.baseUrl}/$storeLogo';
      }
    }

    final qrCodeData =
        'upi://pay?pa=store@upi&pn=${Uri.encodeComponent(storeName)}&am=${total.toStringAsFixed(2)}&tn=$invoiceNo';

    return ReceiptData(
      storeName: storeName,
      storeAddress: fullAddress,
      storePhone: storePhone,
      storeEmail: storeEmail,
      gstNumber: storeGstin,
      logoPath: logoPath,
      invoiceNumber: invoiceNo,
      invoiceDate: kotDate,
      customerName: customerName,
      items: receiptItems,
      subtotal: subtotal,
      totalMrp: receiptItems.fold(0.0, (sum, item) => sum + (item.mrp * item.quantity)),
      totalSavings: receiptItems.fold(0.0, (sum, item) => sum + item.savings),
      discountAmount: discountAmount,
      invoiceDiscountAmount: 0.0,
      invoiceDiscountPercent: 0.0,
      taxAmount: tax,
      total: total,
      paymentMethod: '',
      orderType: kot.orderTypeName,
      qrCodeData: qrCodeData,
      barcodeData: invoiceNo,
      customMessage: 'Thank you for shopping with us!',
    );
  }

  // ==================== END CASH RECEIPT PRINTING ====================

  // ==================== CANCEL/DELETE PRINT HELPERS ====================

  String _getKotNoForItem(TableKotItem item) {
    for (final kot in _kotList) {
      if (kot.items?.any((i) => i.kotItemId == item.kotItemId) == true) {
        return kot.kotNo ?? '-';
      }
    }
    return '-';
  }

  /// Check if a printer should handle the cancel/delete based on category assignment
  bool _printerMatchesCategories(KotPrinterListResponseModel printer, Map<String, dynamic> cancelData, String type) {
    // PrintAll printers always print everything
    if (printer.isPrintAll == true) return true;

    final assignedCategoryIds = printer.assignedCategories
            ?.map((c) => c.categoryId)
            .whereType<int>()
            .toSet() ??
        <int>{};

    // If printer has no categories assigned, print everything
    if (assignedCategoryIds.isEmpty) return true;

    if (type == 'itemCancel') {
      // Single item cancel — check item's categoryId
      final itemCategoryId = cancelData['categoryId'] as int?;
      return itemCategoryId != null && assignedCategoryIds.contains(itemCategoryId);
    } else {
      // KOT delete — check if any item's category matches
      final items = cancelData['items'] as List<dynamic>? ?? [];
      return items.any((item) {
        final catId = (item as Map<String, dynamic>)['categoryId'] as int?;
        return catId != null && assignedCategoryIds.contains(catId);
      });
    }
  }

  Future<void> _printCancelSlip({
    required Map<String, dynamic> cancelData,
    required String type,
  }) async {
    final activePrinters = _apiPrinters.where((p) => p.isActive == true).toList();
    // Only print cancel/delete slips to KOT or PrintAll printers
    final allKotPrinters = activePrinters.where((p) =>
        p.isKot == true || p.isPrintAll == true).toList();
    // Filter by category assignment
    final kotPrinters = allKotPrinters.where((p) =>
        _printerMatchesCategories(p, cancelData, type)).toList();
    final hasIpPrinters = kotPrinters.isNotEmpty;
    final hasBluetooth = _kotBluetoothEnabled;

    if (!hasIpPrinters && !hasBluetooth) {
      log('Cancel Print: No matching printers for item categories, skipping cancel slip');
      return;
    }

    if (!mounted) return;

    final List<String> printerErrors = [];
    final List<String> printerSuccesses = [];
    final List<KotPrinterListResponseModel> failedPrinters = [];
    bool isPrinting = true;
    bool btFailed = false;
    bool printStarted = false;
    int retryCount = 0;
    const int maxDialogRetries = 3;

    Future<void> printToSinglePrinter(KotPrinterListResponseModel printer) async {
      final addressParts = (printer.address ?? '').split(':');
      final ip = addressParts.isNotEmpty ? addressParts[0] : '';
      final port = addressParts.length > 1 ? (int.tryParse(addressParts[1]) ?? 9100) : 9100;
      final name = printer.name ?? 'Unknown Printer';

      if (ip.isEmpty) {
        printerErrors.add('$name: Invalid IP address');
        failedPrinters.add(printer);
        return;
      }

      try {
        PrintResult result;
        if (type == 'itemCancel') {
          result = await _thermalPrintService.printKotItemCancelToIP(
            ip: ip, port: port, cancelData: cancelData, is80mm: _kotIs80mm,
          );
        } else {
          result = await _thermalPrintService.printKotDeleteToIP(
            ip: ip, port: port, deleteData: cancelData, is80mm: _kotIs80mm,
          );
        }
        if (result.success) {
          printerSuccesses.add('$name: Print sent successfully');
        } else {
          printerErrors.add('$name: ${result.message}');
          failedPrinters.add(printer);
        }
      } catch (e) {
        printerErrors.add('$name: $e');
        failedPrinters.add(printer);
      }
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          if (isPrinting && !printStarted) {
            printStarted = true;
            Future.microtask(() async {
              // Fetch KOT print count from GeneralSettings
              final printCounts = await _fetchPrintCounts();
              final kotPrintCount = printCounts['kotReceiptPrintCount'] ?? 1;

              for (int copy = 0; copy < kotPrintCount; copy++) {
                // Print to all KOT IP printers
                for (final printer in kotPrinters) {
                  await printToSinglePrinter(printer);
                }

                // Print to Bluetooth if enabled
                if (hasBluetooth) {
                  if (_thermalPrintService.isConnected) {
                    try {
                      PrintResult result;
                      if (type == 'itemCancel') {
                        result = await _thermalPrintService.printKotItemCancelBluetooth(
                          cancelData, is80mm: _kotIs80mm,
                        );
                      } else {
                        result = await _thermalPrintService.printKotDeleteBluetooth(
                          cancelData, is80mm: _kotIs80mm,
                        );
                      }
                      if (result.success) {
                        printerSuccesses.add('Bluetooth Printer: Print sent successfully${kotPrintCount > 1 ? " (copy ${copy + 1})" : ""}');
                      } else {
                        printerErrors.add('Bluetooth Printer: ${result.message}');
                        btFailed = true;
                      }
                    } catch (e) {
                      printerErrors.add('Bluetooth Printer: $e');
                      btFailed = true;
                    }
                  } else {
                    printerErrors.add('Bluetooth Printer: Not connected');
                    btFailed = true;
                  }
                }
              }

              if (dialogContext.mounted) {
                setDialogState(() {
                  isPrinting = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPrinting
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : (printerSuccesses.isNotEmpty && printerErrors.isEmpty
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isPrinting
                        ? Icons.print_rounded
                        : (printerSuccesses.isNotEmpty && printerErrors.isEmpty ? Icons.check_circle : Icons.warning_rounded),
                    color: isPrinting
                        ? AppColors.primaryBlueColor
                        : (printerSuccesses.isNotEmpty && printerErrors.isEmpty ? Colors.green.shade700 : Colors.orange.shade700),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isPrinting
                        ? 'Checking Printers...'
                        : (printerSuccesses.isNotEmpty && printerErrors.isEmpty ? 'Print Sent Successfully' : 'Print Status'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            content: isPrinting
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlueColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Connecting to assigned printers...',
                          style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Please wait',
                          style: TextStyle(fontSize: 11, color: AppColors.mediumGrey.withOpacity(0.7)),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (printerSuccesses.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 18),
                              const SizedBox(width: 8),
                              Text('Successful', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green.shade700)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerSuccesses.map((message) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.check, color: Colors.green.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(message, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green.shade700))),
                                ],
                              ),
                            );
                          }),
                          if (printerErrors.isNotEmpty) const SizedBox(height: 16),
                        ],
                        if (printerErrors.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red, size: 18),
                              const SizedBox(width: 8),
                              Text('Issues', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...printerErrors.map((error) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.close, color: Colors.red.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(error, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.red.shade700))),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (printerSuccesses.isEmpty && printerErrors.isEmpty) ...[
                          Center(
                            child: Text(
                              'No printers processed',
                              style: TextStyle(fontSize: 13, color: AppColors.mediumGrey),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
            actions: isPrinting
                ? []
                : [
                    if (printerErrors.isNotEmpty && retryCount < maxDialogRetries)
                      TextButton(
                        onPressed: () async {
                          // Only toggle isPrinting for UI; keep printStarted=true
                          // so the original microtask does NOT re-fire
                          setDialogState(() {
                            isPrinting = true;
                          });

                          printerErrors.clear();
                          printerSuccesses.clear();
                          final retryList = List<KotPrinterListResponseModel>.from(failedPrinters);
                          failedPrinters.clear();

                          for (final printer in retryList) {
                            await printToSinglePrinter(printer);
                          }

                          bool newBtFailed = false;
                          if (btFailed) {
                            if (_thermalPrintService.isConnected) {
                              PrintResult result;
                              if (type == 'itemCancel') {
                                result = await _thermalPrintService.printKotItemCancelBluetooth(
                                  cancelData, is80mm: _kotIs80mm,
                                );
                              } else {
                                result = await _thermalPrintService.printKotDeleteBluetooth(
                                  cancelData, is80mm: _kotIs80mm,
                                );
                              }
                              if (result.success) {
                                printerSuccesses.add('Bluetooth Printer: Print sent successfully');
                              } else {
                                printerErrors.add('Bluetooth Printer: ${result.message}');
                                newBtFailed = true;
                              }
                            } else {
                              printerErrors.add('Bluetooth Printer: Not connected');
                              newBtFailed = true;
                            }
                          }

                          btFailed = newBtFailed;
                          retryCount++;
                          if (dialogContext.mounted) {
                            setDialogState(() {
                              isPrinting = false;
                            });
                          }
                        },
                        child: Text('Retry', style: TextStyle(color: AppColors.primaryBlueColor, fontWeight: FontWeight.w600)),
                      ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlueColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text(
                        'OK',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
          );
        },
      ),
    );
  }
}
