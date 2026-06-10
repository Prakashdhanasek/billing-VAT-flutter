import 'dart:convert';
import 'dart:developer';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:accounting_flutter/services/connectivity_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class PendingSalesScreen extends StatefulWidget {
  const PendingSalesScreen({super.key});

  @override
  State<PendingSalesScreen> createState() => _PendingSalesScreenState();
}

class _PendingSalesScreenState extends State<PendingSalesScreen> {
  List<PendingSale> _pendingSales = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPendingSales();
  }

  Future<void> _loadPendingSales() async {
    setState(() => _isLoading = true);
    try {
      final db = AppDatabase.instance;
      final sales = await (db.select(db.pendingSales)
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();
      setState(() {
        _pendingSales = sales;
        _isLoading = false;
      });
    } catch (e) {
      log('Error loading pending sales: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unsyncedCount =
        _pendingSales.where((s) => !s.isSynced).length;

    return Scaffold(
      appBar: CustomAppBar(
        title: "Pending Sales",
        actions: [
          Consumer<ConnectivityService>(
            builder: (context, connectivity, _) {
              if (connectivity.isConnected && unsyncedCount > 0) {
                return TextButton.icon(
                  onPressed: connectivity.isSyncing
                      ? null
                      : () async {
                          await connectivity.triggerSync();
                          await _loadPendingSales();
                        },
                  icon: connectivity.isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync, color: Colors.white, size: 18),
                  label: Text(
                    connectivity.isSyncing ? 'Syncing...' : 'Sync Now',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pendingSales.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadPendingSales,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _pendingSales.length,
                    itemBuilder: (context, index) =>
                        _buildPendingSaleCard(_pendingSales[index]),
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline,
              size: 64, color: Colors.green.shade300),
          const SizedBox(height: 16),
          const Text(
            'No pending sales',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'All sales have been synced',
            style: TextStyle(fontSize: 13, color: Colors.black38),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingSaleCard(PendingSale sale) {
    Map<String, dynamic>? payload;
    try {
      payload = jsonDecode(sale.jsonPayload) as Map<String, dynamic>;
    } catch (_) {}

    final items = payload?['items'] as List<dynamic>? ?? [];
    final total = (payload?['total'] as num?)?.toDouble() ?? 0.0;
    final paymentMethod = payload?['paymentMethod'] as String? ?? '-';
    final createdAt = sale.createdAt;
    final isSynced = sale.isSynced;
    final errorMsg = sale.errorMessage;

    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(createdAt);
    final itemCount = items.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showSaleDetails(sale, payload),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: status + date
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSynced
                          ? Colors.green.shade50
                          : errorMsg != null
                              ? Colors.red.shade50
                              : Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSynced
                              ? Icons.cloud_done
                              : errorMsg != null
                                  ? Icons.error_outline
                                  : Icons.cloud_upload_outlined,
                          size: 14,
                          color: isSynced
                              ? Colors.green.shade700
                              : errorMsg != null
                                  ? Colors.red.shade700
                                  : Colors.orange.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isSynced
                              ? 'Synced'
                              : errorMsg != null
                                  ? 'Failed'
                                  : 'Pending',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isSynced
                                ? Colors.green.shade700
                                : errorMsg != null
                                    ? Colors.red.shade700
                                    : Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Total + payment method
              Row(
                children: [
                  Text(
                    '₹${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      paymentMethod,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$itemCount item${itemCount == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              // Error message
              if (errorMsg != null && !isSynced) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    errorMsg,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red.shade700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showSaleDetails(PendingSale sale, Map<String, dynamic>? payload) async {
    if (payload == null) return;

    final items = payload['items'] as List<dynamic>? ?? [];

    // Look up item names from local DB
    final db = AppDatabase.instance;
    final Map<int, String> itemNames = {};
    for (final item in items) {
      final itemId = item['itemId'] as int?;
      if (itemId != null && !itemNames.containsKey(itemId)) {
        try {
          final row = await (db.select(db.items)..where((t) => t.id.equals(itemId))).getSingleOrNull();
          if (row != null) {
            itemNames[itemId] = row.itemName;
          }
        } catch (_) {}
      }
    }

    if (!mounted) return;

    final total = (payload['total'] as num?)?.toDouble() ?? 0.0;
    final subtotal = (payload['subtotal'] as num?)?.toDouble() ?? 0.0;
    final tax = (payload['tax'] as num?)?.toDouble() ?? 0.0;
    final paymentMethod = payload['paymentMethod'] as String? ?? '-';
    final discount = (payload['invoiceDiscountPercent'] as num?)?.toDouble() ?? 0.0;
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(sale.createdAt);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Text(
                      'Sale Details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      dateStr,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Items list
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    ...items.map((item) {
                      final itemId = item['itemId'] as int?;
                      final name = itemNames[itemId] ?? item['itemName'] as String? ?? 'Item #${itemId ?? ''}';
                      final qty = (item['quantity'] as num?)?.toDouble() ?? 1;
                      final rate = (item['rate'] as num?)?.toDouble() ?? 0;
                      final itemTotal = qty * rate;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${qty.toStringAsFixed(qty == qty.roundToDouble() ? 0 : 2)} × ₹${rate.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '₹${itemTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(),
                    _summaryRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
                    if (discount > 0)
                      _summaryRow('Discount', '${discount.toStringAsFixed(1)}%'),
                    _summaryRow('Tax', '₹${tax.toStringAsFixed(2)}'),
                    const SizedBox(height: 4),
                    _summaryRow(
                      'Total',
                      '₹${total.toStringAsFixed(2)}',
                      isBold: true,
                    ),
                    const SizedBox(height: 8),
                    _summaryRow('Payment', paymentMethod),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? Colors.black87 : Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? Colors.black87 : Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
