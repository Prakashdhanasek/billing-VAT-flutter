import 'package:accounting_flutter/views/tools_screens/master_settings_screens/controller/master_settings_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Full-screen preview of parsed Excel data before uploading.
/// Shows column mapping dropdowns + data preview table.
class ImportPreviewScreen extends StatefulWidget {
  final String fileName;
  final List<String> headers;
  final List<List<String>> rows;
  final int totalRowCount;
  final String filePath;
  final List<int> branchIds;
  final double? fileSizeMB;

  const ImportPreviewScreen({
    super.key,
    required this.fileName,
    required this.headers,
    required this.rows,
    required this.totalRowCount,
    required this.filePath,
    required this.branchIds,
    this.fileSizeMB,
  });

  @override
  State<ImportPreviewScreen> createState() => _ImportPreviewScreenState();
}

class _ImportPreviewScreenState extends State<ImportPreviewScreen> {
  static const _bgColor = Color(0xFFF5F7FA);
  static const _cardColor = Colors.white;
  static const _borderColor = Color(0xFFE2E8F0);
  static const _accentBlue = Color(0xFF2563EB);
  static const _textPrimary = Color(0xFF1A202C);
  static const _textSecondary = Color(0xFF64748B);
  static const _textMuted = Color(0xFF94A3B8);

  final List<_MappingField> _expectedFields = [
    _MappingField(key: 'itemName', label: 'Item Name', icon: Icons.inventory_2_rounded, required: true),
    _MappingField(key: 'hsnCode', label: 'HSN Code', icon: Icons.pin_rounded),
    _MappingField(key: 'barcode', label: 'Barcode', icon: Icons.qr_code_scanner_rounded),
    _MappingField(key: 'regionalName', label: 'Regional Name', icon: Icons.translate_rounded),
    _MappingField(key: 'category', label: 'Category', icon: Icons.category_rounded),
    _MappingField(key: 'manufacturer', label: 'Manufacturer', icon: Icons.factory_rounded),
    _MappingField(key: 'unit', label: 'Unit', icon: Icons.straighten_rounded),
    _MappingField(key: 'rack', label: 'Rack', icon: Icons.shelves),
    _MappingField(key: 'purchaseRate', label: 'Purchase Rate', icon: Icons.shopping_cart_rounded),
    _MappingField(key: 'salesRate', label: 'Sales Rate', icon: Icons.sell_rounded),
    _MappingField(key: 'mrp', label: 'MRP', icon: Icons.currency_rupee_rounded),
    _MappingField(key: 'quantity', label: 'Quantity (Stock)', icon: Icons.warehouse_rounded),
    _MappingField(key: 'gst', label: 'GST %', icon: Icons.percent_rounded),
    _MappingField(key: 'purchaseInclusive', label: 'Purchase Inclusive', icon: Icons.receipt_long_rounded),
    _MappingField(key: 'salesInclusive', label: 'Sales Inclusive', icon: Icons.price_check_rounded),
  ];

  late Map<String, int?> _columnMapping;

  @override
  void initState() {
    super.initState();
    _columnMapping = {};
    _autoDetectMapping();
  }

  void _autoDetectMapping() {
    for (final field in _expectedFields) {
      int? bestMatch;
      for (int i = 0; i < widget.headers.length; i++) {
        final headerLower = widget.headers[i].trim().toLowerCase();
        final keyLower = field.key.toLowerCase();
        final labelLower = field.label.toLowerCase().replaceAll(' ', '');
        if (headerLower == keyLower ||
            headerLower == labelLower ||
            headerLower.replaceAll(' ', '') == keyLower ||
            headerLower.replaceAll(' ', '') == labelLower ||
            headerLower.contains(keyLower) ||
            keyLower.contains(headerLower)) {
          bestMatch = i;
          break;
        }
      }
      _columnMapping[field.key] = bestMatch;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: CustomAppBar(title: "Upload Items Data", showBackButton: true),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFileInfoPill(),
                  const SizedBox(height: 20),
                  _buildMappingHeader(),
                  const SizedBox(height: 14),
                  _buildMappingCard(),
                  const SizedBox(height: 20),
                  if (widget.rows.isNotEmpty) _buildDataPreview()
                  else if (widget.totalRowCount > 0) _buildLargeFileInfo(),
                ],
              ),
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildFileInfoPill() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: _accentBlue.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _accentBlue.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file_rounded, size: 16, color: _accentBlue),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.fileName,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _accentBlue),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _accentBlue.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "${widget.totalRowCount} rows",
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _accentBlue),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMappingHeader() {
    return const Column(
      children: [
        Text(
          "Map Your Columns",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _textPrimary),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 4),
        Text(
          "We auto-detected your columns. Adjust if needed.",
          style: TextStyle(fontSize: 13, color: _textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildMappingCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: List.generate(_expectedFields.length, (index) {
          final field = _expectedFields[index];
          final selectedIndex = _columnMapping[field.key];
          final isLast = index == _expectedFields.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(field.icon, size: 20, color: _accentBlue),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              field.label,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textPrimary),
                            ),
                          ),
                          if (field.required) ...[
                            const SizedBox(width: 2),
                            const Text('*', style: TextStyle(color: Colors.redAccent, fontSize: 14, fontWeight: FontWeight.w700)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _bgColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selectedIndex != null ? _accentBlue.withOpacity(0.4) : _borderColor,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: selectedIndex,
                            isExpanded: true,
                            isDense: true,
                            dropdownColor: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            icon: const Icon(Icons.arrow_drop_down_rounded, color: _textSecondary),
                            hint: const Text("Select column", style: TextStyle(fontSize: 13, color: _textMuted)),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _textPrimary),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text("- None -", style: TextStyle(fontSize: 13, color: _textMuted)),
                              ),
                              ...List.generate(widget.headers.length, (i) {
                                return DropdownMenuItem<int?>(
                                  value: i,
                                  child: Text(
                                    widget.headers[i],
                                    style: const TextStyle(fontSize: 13, color: _textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              setState(() => _columnMapping[field.key] = value);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast) Divider(height: 1, color: _borderColor.withOpacity(0.5), indent: 16, endIndent: 16),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildDataPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(Icons.grid_on_rounded, size: 18, color: _accentBlue),
              const SizedBox(width: 8),
              const Text("Data Preview", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _textPrimary)),
              const Spacer(),
              Text("${widget.rows.length} of all rows", style: const TextStyle(fontSize: 11, color: _textSecondary)),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _borderColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(_accentBlue.withOpacity(0.12)),
                headingRowHeight: 42,
                dataRowMinHeight: 38,
                dataRowMaxHeight: 48,
                horizontalMargin: 14,
                columnSpacing: 24,
                dividerThickness: 0.5,
                columns: widget.headers.asMap().entries.map(
                  (entry) => DataColumn(
                    label: Text(
                      entry.value,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: _accentBlue),
                    ),
                  ),
                ).toList(),
                rows: List.generate(widget.rows.length, (rowIndex) {
                  final row = widget.rows[rowIndex];
                  return DataRow(
                    color: WidgetStatePropertyAll(
                      rowIndex.isEven ? Colors.white : const Color(0xFFF8FAFC),
                    ),
                    cells: List.generate(widget.headers.length, (colIndex) {
                      final value = colIndex < row.length ? row[colIndex] : "";
                      return DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(value, style: const TextStyle(fontSize: 12, color: _textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                      );
                    }),
                  );
                }),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLargeFileInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: _accentBlue.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.insert_drive_file_outlined, size: 36, color: _accentBlue),
          ),
          const SizedBox(height: 14),
          Text(
            "${widget.totalRowCount} Items Found",
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            "File will be sent directly to the server.",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.withOpacity(0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: Colors.amber.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Duplicate items will be skipped. Errors will be shown after upload.",
                    style: TextStyle(fontSize: 12, color: Colors.amber.shade800, height: 1.3),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final mappedCount = _columnMapping.values.where((v) => v != null).length;
    final hasRequiredMapped = _expectedFields.where((f) => f.required).every((f) => _columnMapping[f.key] != null);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: _cardColor,
        border: Border(top: BorderSide(color: _borderColor)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasRequiredMapped ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                    size: 16,
                    color: hasRequiredMapped ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "$mappedCount of ${_expectedFields.length} columns mapped",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: hasRequiredMapped ? Colors.green.shade600 : Colors.orange.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: _borderColor),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text("Cancel", style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: (widget.totalRowCount <= 0 || !hasRequiredMapped)
                        ? null
                        : () {
                            Navigator.pop(context);
                            final controller = Provider.of<MasterSettingsController>(context, listen: false);

                            // Build mapped items from preview rows
                            // Note: preview rows may be a subset (max 50). For files with more rows,
                            // we pass the file path + mapping so the controller can parse ALL rows.
                            final hasAllRows = widget.rows.isNotEmpty && widget.rows.length >= widget.totalRowCount;

                            final mappedItems = <Map<String, dynamic>>[];
                            if (hasAllRows) {
                              // We have all rows in memory — map them directly
                              for (final row in widget.rows) {
                                final mapped = <String, dynamic>{};
                                for (final entry in _columnMapping.entries) {
                                  final fieldKey = entry.key;
                                  final colIdx = entry.value;
                                  if (colIdx != null && colIdx < row.length && row[colIdx].trim().isNotEmpty) {
                                    mapped[fieldKey] = row[colIdx].trim();
                                  }
                                }
                                // Skip rows with no itemName
                                if ((mapped['itemName'] ?? '').toString().trim().isEmpty) continue;
                                // Convert types to match backend expectations
                                _convertFieldTypes(mapped);
                                mappedItems.add(mapped);
                              }
                            }

                            controller.uploadMappedItems(
                              context: context,
                              fileName: widget.fileName,
                              branchIds: widget.branchIds,
                              mappedItems: mappedItems,
                              // If we don't have all rows, pass file + mapping for full isolate parsing
                              filePath: hasAllRows ? null : widget.filePath,
                              columnMapping: hasAllRows ? null : _columnMapping,
                              headers: hasAllRows ? null : widget.headers,
                            );
                          },
                    icon: const Icon(Icons.cloud_upload_outlined, color: Colors.white, size: 20),
                    label: Text(
                      "Upload ${widget.totalRowCount} Items",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentBlue,
                      disabledBackgroundColor: Colors.grey.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  /// Convert string values to proper types for the backend API.
  /// Numbers: purchaseRate, salesRate, mrp, quantity, gst
  /// Booleans: purchaseInclusive, salesInclusive
  void _convertFieldTypes(Map<String, dynamic> mapped) {
    // Numeric fields
    const numericFields = ['purchaseRate', 'salesRate', 'mrp', 'quantity', 'gst'];
    for (final field in numericFields) {
      if (mapped.containsKey(field)) {
        final val = mapped[field].toString().trim();
        final parsed = double.tryParse(val);
        if (parsed != null) {
          // Use int if it's a whole number
          mapped[field] = parsed % 1 == 0 ? parsed.toInt() : parsed;
        } else {
          mapped.remove(field); // Remove invalid numeric values
        }
      }
    }

    // Boolean fields
    const boolFields = ['purchaseInclusive', 'salesInclusive'];
    for (final field in boolFields) {
      if (mapped.containsKey(field)) {
        final val = mapped[field].toString().trim().toLowerCase();
        mapped[field] = val == 'true' || val == 'yes' || val == '1';
      }
    }
  }
}

class _MappingField {
  final String key;
  final String label;
  final IconData icon;
  final bool required;
  const _MappingField({required this.key, required this.label, required this.icon, this.required = false});
}
