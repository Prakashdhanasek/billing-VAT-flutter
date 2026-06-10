import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/controller/receipt_note_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/widget/receipt_note_filterDialog.dart';
import 'package:accounting_flutter/views/inventory_screens/receipt_note_screen/widget/receipt_note_product_uicard.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/search_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ReceiptNoteScreen extends StatefulWidget {
  const ReceiptNoteScreen({super.key});

  @override
  State<ReceiptNoteScreen> createState() => _ReceiptNoteScreenState();
}

class _ReceiptNoteScreenState extends State<ReceiptNoteScreen> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    // Fetch receipt notes when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReceiptNoteController>(
        context,
        listen: false,
      ).getReceiptNotes(context: context);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(String? date) {
    if (date == null || date.isEmpty) return 'N/A';
    try {
      final parsedDate = DateTime.parse(date);
      return '${parsedDate.day.toString().padLeft(2, '0')}/${parsedDate.month.toString().padLeft(2, '0')}/${parsedDate.year}';
    } catch (e) {
      return date;
    }
  }

  void _applyFilter(
    String? vendor,
    String? rnNumber,
    String? date,
    String? reference,
  ) {
    final controller = Provider.of<ReceiptNoteController>(
      context,
      listen: false,
    );
    controller.applyFilters(
      vendor: vendor,
      rnNumber: rnNumber,
      date: date,
      reference: reference,
      search: _searchController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: "Receipt Note",
        showBackButton: true,
      ),

      body: Padding(
        padding: EdgeInsets.symmetric(
          vertical: height * 0.015,
          horizontal: width * 0.05,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: height * 0.06,
                    child: SearchFieldWidget(
                      controller: _searchController,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      backgroundColor: AppColors.whiteColor,
                      cursorColor: AppColors.primaryBlueColor,
                      hintText: 'Search Receipt Note...',
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                          spreadRadius: 0,
                        ),
                      ],
                      onChanged: (value) {
                        final controller = Provider.of<ReceiptNoteController>(
                          context,
                          listen: false,
                        );
                        controller.updateSearchQuery(value);
                      },
                      onClear: () {
                        _searchController.clear();
                        final controller = Provider.of<ReceiptNoteController>(
                          context,
                          listen: false,
                        );
                        controller.updateSearchQuery('');
                      },
                    ),
                  ),
                ),
                //filter box
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) =>
                          ReceiptNoteFilterdialog(onApplyFilter: _applyFilter),
                    );
                  },
                  child: Container(
                    height: height * 0.06,
                    width: width * 0.12,
                    margin: EdgeInsets.only(left: width * 0.03),
                    padding: EdgeInsets.symmetric(
                      horizontal: width * 0.03,
                      vertical: height * 0.012,
                    ),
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
            Consumer<ReceiptNoteController>(
              builder: (context, controller, child) {
                return Column(
                  children: [
                    if (controller.hasActiveFilters) ...[
                      SizedBox(height: height * 0.015),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: width * 0.03,
                              vertical: height * 0.008,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueColor.withOpacity(
                                0.1,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.primaryBlueColor,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.filter_list,
                                  color: AppColors.primaryBlueColor,
                                  size: 16,
                                ),
                                SizedBox(width: width * 0.01),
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
                          SizedBox(width: width * 0.02),
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              controller.clearFilters();
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: width * 0.03,
                                vertical: height * 0.008,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.grey,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.clear,
                                    color: Colors.grey[600],
                                    size: 16,
                                  ),
                                  SizedBox(width: width * 0.01),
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
                      ),
                    ],
                  ],
                );
              },
            ),
            Expanded(
              child: Consumer<ReceiptNoteController>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return SizedBox.shrink();
                  }

                  if (provider.filteredReceiptNotes.isEmpty) {
                    return Center(
                      child: AppText(
                        text: 'Receipt Note not found',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.mediumGrey,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    backgroundColor: Colors.white,
                    color: AppColors.primaryBlueColor,
                    onRefresh: () =>
                        provider.refreshReceiptNotes(context: context),
                    child: ListView.builder(
                      itemCount: provider.filteredReceiptNotes.length,
                      itemBuilder: (context, index) {
                        final receiptNote =
                            provider.filteredReceiptNotes[index];
                        final items = receiptNote.items ?? [];

                        return Padding(
                          padding: EdgeInsets.only(top: height * 0.015),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.lightGrey,
                                width: 1,
                              ),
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
                              padding: EdgeInsets.all(width * 0.04),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: height * 0.012,
                                children: [
                                  // Header with RN Number and Date
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: height * 0.004,
                                        children: [
                                          AppText(
                                            text: 'Receipt Note',
                                            style: appTextStyle(
                                              14,
                                              FontWeight.w500,
                                              AppColors.mediumGrey,
                                            ),
                                          ),
                                          AppText(
                                            text: receiptNote.rnNumber ?? 'N/A',
                                            style: appTextStyle(
                                              16,
                                              FontWeight.w700,
                                              AppColors.primaryTextColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        spacing: height * 0.004,
                                        children: [
                                          AppText(
                                            text: 'Date',
                                            style: appTextStyle(
                                              14,
                                              FontWeight.w500,
                                              AppColors.mediumGrey,
                                            ),
                                          ),
                                          AppText(
                                            text: _formatDate(receiptNote.date),
                                            style: appTextStyle(
                                              14,
                                              FontWeight.w600,
                                              AppColors.primaryTextColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),

                                  // Vendor Info
                                  Row(
                                    children: [
                                      Image.asset(
                                        AppAssets.vendor,
                                        width: width * 0.06,
                                      ),
                                      SizedBox(width: width * 0.02),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          spacing: height * 0.002,
                                          children: [
                                            AppText(
                                              text: 'Vendor',
                                              style: appTextStyle(
                                                14,
                                                FontWeight.w500,
                                                AppColors.mediumGrey,
                                              ),
                                            ),
                                            AppText(
                                              text:
                                                  receiptNote.vendorName ??
                                                  'N/A',
                                              style: appTextStyle(
                                                16,
                                                FontWeight.w600,
                                                AppColors.primaryTextColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Reference
                                  if (receiptNote.reference != null &&
                                      receiptNote.reference!.isNotEmpty)
                                    Row(
                                      children: [
                                        AppText(
                                          text: 'Ref: ',
                                          style: appTextStyle(
                                            14,
                                            FontWeight.w500,
                                            AppColors.mediumGrey,
                                          ),
                                        ),
                                        Expanded(
                                          child: AppText(
                                            text: receiptNote.reference ?? '',
                                            style: appTextStyle(
                                              14,
                                              FontWeight.w600,
                                              AppColors.primaryTextColor,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),

                                  // Divider
                                  Divider(
                                    thickness: 1,
                                    color: AppColors.lightGrey,
                                    height: height * 0.01,
                                  ),

                                  // Items Header
                                  AppText(
                                    text: 'Items (${items.length})',
                                    style: appTextStyle(
                                      14,
                                      FontWeight.w600,
                                      AppColors.primaryTextColor,
                                    ),
                                  ),

                                  // Items List
                                  Column(
                                    spacing: height * 0.008,
                                    children: List.generate(items.length, (
                                      itemIndex,
                                    ) {
                                      final item = items[itemIndex];
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: Colors.grey[50],
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey[200]!,
                                            width: 0.5,
                                          ),
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: width * 0.03,
                                          vertical: height * 0.008,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                spacing: height * 0.003,
                                                children: [
                                                  AppText(
                                                    text:
                                                        item.itemName ?? 'N/A',
                                                    style: appTextStyle(
                                                      14,
                                                      FontWeight.w600,
                                                      AppColors
                                                          .primaryTextColor,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Row(
                                                    spacing: width * 0.03,
                                                    children: [
                                                      AppText(
                                                        text:
                                                            'Stock: ${item.currentStock ?? 0}',
                                                        style: appTextStyle(
                                                          14,
                                                          FontWeight.w500,
                                                          AppColors.mediumGrey,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.primaryBlueColor,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              padding: EdgeInsets.symmetric(
                                                horizontal: width * 0.025,
                                                vertical: height * 0.005,
                                              ),
                                              child: AppText(
                                                text:
                                                    'Qty: ${item.receiptQty ?? 0}',
                                                style: appTextStyle(
                                                  14,
                                                  FontWeight.w600,
                                                  Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                            ),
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
}
