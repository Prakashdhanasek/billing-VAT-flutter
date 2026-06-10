import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/utils/app_assets.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/clear_invoice_screen/controller/clear_invoice_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/CustomDropdownWidget.dart';
import 'package:accounting_flutter/widgets/custom_alertbox.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class ClearInvoiceScreen extends StatefulWidget {
  const ClearInvoiceScreen({super.key});

  @override
  State<ClearInvoiceScreen> createState() => _ClearInvoiceScreenState();
}

class _ClearInvoiceScreenState extends State<ClearInvoiceScreen> {
  GetBranchResponseModel? _selectedBranch;
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now();
  String _selectedInvoiceType = "All";

  final List<String> _invoiceTypes = ["All", "Sale", "Purchase", "LocalSale"];

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    final branchController = Provider.of<BranchController>(context, listen: false);
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (branchController.branches.isNotEmpty && _selectedBranch == null) {
      setState(() {
        _selectedBranch = branchController.branches.first;
      });
    }
  }

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _fromDate : _toDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryBlueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.primaryTextColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _fromDate = picked;
          if (_fromDate.isAfter(_toDate)) {
            _toDate = _fromDate;
          }
        } else {
          _toDate = picked;
        }
      });
    }
  }

  int _getInvoiceTypeIndex(String type) {
    switch (type) {
      case "All":
        return 0;
      case "Sale":
        return 1;
      case "Purchase":
        return 2;
      case "LocalSale":
        return 3;
      default:
        return 0;
    }
  }

  Future<void> _handleClearInvoice() async {
    if (_selectedBranch == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return DialogBox(
          image: AppAssets.warning,
          title: 'Clear Invoice',
          message:
              "Are you sure you want to delete $_selectedInvoiceType invoices from ${DateFormat('dd/MM/yyyy').format(_fromDate)} to ${DateFormat('dd/MM/yyyy').format(_toDate)}?",
          leftButtonName: "Cancel",
          rightButtonName: "Delete",
          onApply: () => Navigator.of(context).pop(true),
          onCancel: () => Navigator.of(context).pop(false),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final controller = ClearInvoiceController();
    await controller.bulkDeleteInvoices(
      context: context,
      branchId: _selectedBranch!.id ?? 0,
      fromDate: _fromDate,
      toDate: _toDate,
      deleteInvoiceType: _getInvoiceTypeIndex(_selectedInvoiceType),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const CustomAppBar(title: "Clear Invoice"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Branch Selection
            Consumer<BranchController>(
              builder: (context, branchController, _) {
                if (branchController.branches.length <= 1) {
                  return const SizedBox.shrink();
                }
                return CustomDropdownWidget<GetBranchResponseModel>(
                  value: _selectedBranch,
                  items: branchController.branches,
                  labelText: "Branch",
                  hintText: "Select Branch",
                  isRequired: true,
                  itemDisplayName: (branch) => branch.branchName ?? "Unknown",
                  onChanged: (branch) {
                    setState(() {
                      _selectedBranch = branch;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),

            // From Date
            _buildDateField(
              label: "From Date",
              date: _fromDate,
              onTap: () => _selectDate(context, true),
            ),
            const SizedBox(height: 16),

            // To Date
            _buildDateField(
              label: "To Date",
              date: _toDate,
              onTap: () => _selectDate(context, false),
            ),
            const SizedBox(height: 16),

            // Invoice Type Dropdown
            CustomDropdownWidget<String>(
              value: _selectedInvoiceType,
              items: _invoiceTypes,
              labelText: "Invoice Type",
              hintText: "Select Invoice Type",
              isRequired: true,
              itemDisplayName: (type) => type,
              onChanged: (type) {
                if (type != null) {
                  setState(() {
                    _selectedInvoiceType = type;
                  });
                }
              },
            ),
            const SizedBox(height: 32),

            // Clear Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _handleClearInvoice,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.redColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  "Clear Invoice",
                  style: appTextStyle(15, FontWeight.w600, Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fieldColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('dd/MM/yyyy').format(date),
                  style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                ),
                Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.mediumGrey,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
