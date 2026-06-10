import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/inventory_screens/serial_tracking_screen/controller/serial_tracking_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/serial_tracking_screen/model/serial_tracking_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class SerialTrackingScreen extends StatefulWidget {
  const SerialTrackingScreen({super.key});

  @override
  State<SerialTrackingScreen> createState() => _SerialTrackingScreenState();
}

class _SerialTrackingScreenState extends State<SerialTrackingScreen> {
  final TextEditingController _serialController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final branchController =
          Provider.of<BranchController>(context, listen: false);
      final controller =
          Provider.of<SerialTrackingController>(context, listen: false);
      controller.reset();
      if (branchController.branches.isNotEmpty) {
        controller.setSelectedBranchId(branchController.branches.first.id);
      }
    });
  }

  @override
  void dispose() {
    _serialController.dispose();
    super.dispose();
  }

  void _onApply() {
    final serial = _serialController.text.trim();
    if (serial.isEmpty) return;
    FocusScope.of(context).unfocus();
    Provider.of<SerialTrackingController>(context, listen: false)
        .fetchSerialTracking(context: context, serialNumber: serial);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<SerialTrackingController, BranchController>(
      builder: (context, controller, branchController, _) {
        // Deduplicate branches by id
        final seenIds = <int>{};
        final uniqueBranches = branchController.branches.where((b) => b.id != null && seenIds.add(b.id!)).toList();

        // Ensure selectedBranchId is valid
        final validValue = uniqueBranches.any((b) => b.id == controller.selectedBranchId)
            ? controller.selectedBranchId
            : null;

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: CustomAppBar(
            title: 'Serial No Tracking',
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
                    value: validValue,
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
                      return uniqueBranches.map((branch) {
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
                    items: uniqueBranches.map((branch) {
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
                    },
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildBody(controller)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _serialController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _onApply(),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Enter Serial Number',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                  prefixIcon: Icon(
                    Icons.qr_code_rounded,
                    size: 20,
                    color: Colors.grey.shade500,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: _onApply,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                elevation: 0,
              ),
              child: const Text(
                'Apply',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(SerialTrackingController controller) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off_rounded,
                  size: 56, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.trackingItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_scanner_rounded,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Enter a serial number to track',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    // Header info
    final firstItem = controller.trackingItems.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        // Item info header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: AppColors.primaryBlueColor.withOpacity(0.15)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.inventory_2_outlined,
                    size: 20, color: AppColors.primaryBlueColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstItem.itemName ?? '-',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Serial: ${firstItem.serialNumber ?? '-'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Transaction cards
        ...controller.trackingItems
            .map((item) => _buildTrackingCard(item))
            .toList(),
      ],
    );
  }

  Widget _buildTrackingCard(SerialTrackingItem item) {
    final orderType = item.orderType?.toLowerCase() ?? '';
    final isPurchase = orderType == 'purchase';
    final isPurchaseReturn = orderType == 'purchase return';
    final isSalesReturn = orderType == 'sales return';

    final Color cardColor;
    final Color accentColor;
    final IconData iconData;
    final String? date;

    if (isPurchase) {
      cardColor = const Color(0xFFF0F9FF);
      accentColor = const Color(0xFF0284C7);
      iconData = Icons.shopping_cart_outlined;
      date = item.dateOfPurchase;
    } else if (isPurchaseReturn) {
      cardColor = const Color(0xFFFEF2F2);
      accentColor = const Color(0xFFDC2626);
      iconData = Icons.assignment_return_outlined;
      date = item.dateOfPurchaseReturn;
    } else if (isSalesReturn) {
      cardColor = const Color(0xFFFDF2F8);
      accentColor = const Color(0xFFBE185D);
      iconData = Icons.undo_outlined;
      date = item.dateOfSaleReturn;
    } else {
      // Sale
      cardColor = const Color(0xFFFFF7ED);
      accentColor = const Color(0xFFEA580C);
      iconData = Icons.sell_outlined;
      date = item.dateOfSale;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Card header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Icon(iconData, size: 18, color: accentColor),
                const SizedBox(width: 8),
                Text(
                  item.orderType ?? '-',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    item.invoiceNo ?? '-',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Card body
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _buildDetailRow(
                  Icons.person_outline_rounded,
                  'Party',
                  item.partyName ?? '-',
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  Icons.calendar_today_outlined,
                  'Date',
                  _formatDate(date),
                ),
                const SizedBox(height: 8),
                _buildDetailRow(
                  Icons.currency_rupee_rounded,
                  'Amount',
                  item.amount != null
                      ? NumberFormat('#,##,###.##').format(item.amount)
                      : '-',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }
}
