import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/controller/branch_table_controller.dart';
import 'package:accounting_flutter/views/master_screens/table_screen/model/branch_table_response_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class EditTableDialog extends StatefulWidget {
  final BranchTable table;
  final VoidCallback onUpdated;

  const EditTableDialog({
    super.key,
    required this.table,
    required this.onUpdated,
  });

  @override
  State<EditTableDialog> createState() => _EditTableDialogState();
}

class _EditTableDialogState extends State<EditTableDialog> {
  late TextEditingController _tableNameController;
  String? _selectedTableType;
  final _formKey = GlobalKey<FormState>();

  final List<String> _tableTypes = ['Dine in', 'Dine in AC'];

  @override
  void initState() {
    super.initState();
    _tableNameController = TextEditingController(
      text: widget.table.tableName ?? '',
    );
    _selectedTableType = widget.table.tableType;
    if (_selectedTableType != null &&
        !_tableTypes.contains(_selectedTableType)) {
      _tableTypes.add(_selectedTableType!);
    }
  }

  @override
  void dispose() {
    _tableNameController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<BranchTableController>();
    final success = await controller.updateTable(
      context: context,
      tableId: widget.table.id!,
      data: {
        'tableName': _tableNameController.text.trim(),
      'tableType': _selectedTableType,
      },
    );

    if (success && mounted) {
      Navigator.pop(context);
      widget.onUpdated();
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.only(
        left: width * 0.05,
        right: width * 0.05,
        top: height * 0.02,
        bottom: MediaQuery.of(context).viewInsets.bottom + height * 0.02,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.mediumGrey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            SizedBox(height: height * 0.02),

            // Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.primaryBlueColor,
                  ),
                ),
                const SizedBox(width: 12),
                AppText(
                  text: 'Edit Table - ${widget.table.tableNo ?? ''}',
                  style: appTextStyle(
                    16,
                    FontWeight.w700,
                    AppColors.primaryTextColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: height * 0.025),

            // Table Name
            AppText(
              text: 'Table Name',
              style: appTextStyle(
                13,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tableNameController,
              decoration: InputDecoration(
                hintText: 'Enter table name',
                hintStyle: appTextStyle(
                  13,
                  FontWeight.w400,
                  AppColors.mediumGrey,
                ),
                filled: true,
                fillColor: AppColors.fieldColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter table name';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.02),

            // Table Type
            AppText(
              text: 'Table Type',
              style: appTextStyle(
                13,
                FontWeight.w600,
                AppColors.primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedTableType,
              decoration: InputDecoration(
                hintText: 'Select table type',
                hintStyle: appTextStyle(
                  13,
                  FontWeight.w400,
                  AppColors.mediumGrey,
                ),
                filled: true,
                fillColor: AppColors.fieldColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.mediumGrey,
              ),
              items: _tableTypes.map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text(
                    type,
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedTableType = value;
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select table type';
                }
                return null;
              },
            ),
            SizedBox(height: height * 0.03),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: height * 0.06,
              child: ElevatedButton(
                onPressed: _onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: AppText(
                  text: 'Update Table',
                  style: appTextStyle(
                    15,
                    FontWeight.w700,
                    AppColors.whiteColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
