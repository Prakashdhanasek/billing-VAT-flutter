import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/views/inventory_screens/price_list_screen/controller/price_list_controller.dart';
import 'package:accounting_flutter/views/inventory_screens/price_list_screen/model/price_list_model.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PriceListScreen extends StatefulWidget {
  const PriceListScreen({super.key});

  @override
  State<PriceListScreen> createState() => _PriceListScreenState();
}

class _PriceListScreenState extends State<PriceListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final controller =
          Provider.of<PriceListController>(context, listen: false);
      final branchController =
          Provider.of<BranchController>(context, listen: false);

      controller.reset();
      await branchController.getBranches(context: context);
      if (!mounted) return;

      if (branchController.branches.isNotEmpty) {
        controller.setSelectedBranchId(branchController.branches.first.id);
      }
      await controller.fetchPriceLists(context: context);
    });
  }

  Future<void> _showAddDialog(PriceListController controller) async {
    final nameCtrl = TextEditingController();
    final adjustmentValueCtrl = TextEditingController();
    String? selectedType;
    String? selectedBaseValue;
    String? selectedBaseValueType;
    String? selectedAdjustmentType;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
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
                    const Text(
                      'Add Price List',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: _inputDecoration('Price List Name'),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedBaseValue,
                      decoration: _inputDecoration('Select Base Value'),
                      hint: Text('Select Base Value',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400)),
                      items: const [
                        DropdownMenuItem(
                            value: 'SaleRate', child: Text('Sale Rate')),
                        DropdownMenuItem(
                            value: 'PurchaseRate',
                            child: Text('Purchase Rate')),
                        DropdownMenuItem(
                            value: 'MRP', child: Text('MRP')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() {
                            selectedBaseValue = v;
                            if (v == 'MRP') {
                              selectedBaseValueType = 'Inclusive';
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('baseValueType_$selectedBaseValue'),
                      value: selectedBaseValue == 'MRP' ? 'Inclusive' : selectedBaseValueType,
                      decoration: _inputDecoration('Select Base Value Type'),
                      hint: Text('Select Base Value Type',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400)),
                      items: selectedBaseValue == 'MRP'
                          ? const [
                              DropdownMenuItem(
                                  value: 'Inclusive', child: Text('Inclusive')),
                            ]
                          : const [
                              DropdownMenuItem(
                                  value: 'Inclusive', child: Text('Inclusive')),
                              DropdownMenuItem(
                                  value: 'Exclusive', child: Text('Exclusive')),
                            ],
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() => selectedBaseValueType = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedAdjustmentType,
                      decoration: _inputDecoration('Select Adjustment Type'),
                      hint: Text('Select Adjustment Type',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400)),
                      items: const [
                        DropdownMenuItem(
                            value: 'Percentage', child: Text('Percentage')),
                        DropdownMenuItem(
                            value: 'Amount', child: Text('Amount')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() => selectedAdjustmentType = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: adjustmentValueCtrl,
                      decoration: _inputDecoration('Adjustment Value'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: _inputDecoration('Select Price List Type'),
                      hint: Text('Select Price List Type',
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade400)),
                      items: const [
                        DropdownMenuItem(
                            value: 'Increment', child: Text('Increment')),
                        DropdownMenuItem(
                            value: 'Decrement', child: Text('Decrement')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setSheetState(() => selectedType = v);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text('Cancel',
                                style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlueColor,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: controller.isSubmitting
                                ? null
                                : () async {
                                    final name = nameCtrl.text.trim();
                                    final adjVal = double.tryParse(
                                        adjustmentValueCtrl.text.trim());
                                    if (name.isEmpty) {
                                      NotifySnackBar.show(
                                          'Enter price list name');
                                      return;
                                    }
                                    if (selectedBaseValue == null) {
                                      NotifySnackBar.show(
                                          'Select a base value');
                                      return;
                                    }
                                    if (selectedBaseValueType == null) {
                                      NotifySnackBar.show(
                                          'Select a base value type');
                                      return;
                                    }
                                    if (selectedAdjustmentType == null) {
                                      NotifySnackBar.show(
                                          'Select an adjustment type');
                                      return;
                                    }
                                    if (adjVal == null || adjVal <= 0) {
                                      NotifySnackBar.show(
                                          'Enter a valid adjustment value');
                                      return;
                                    }
                                    if (selectedType == null) {
                                      NotifySnackBar.show(
                                          'Select a price list type');
                                      return;
                                    }
                                    Navigator.pop(ctx);
                                    final success =
                                        await controller.createPriceList(
                                      context: context,
                                      priceListName: name,
                                      adjustmentType: selectedAdjustmentType!,
                                      adjustmentValue: adjVal,
                                      priceListType: selectedType!,
                                      baseValue: selectedBaseValue!,
                                      baseValueType: selectedBaseValueType!,
                                    );
                                    if (!mounted) return;
                                    if (success) {
                                      NotifySnackBar.show(
                                          'Price list added successfully',
                                          SnackBarType.Success);
                                    } else {
                                      NotifySnackBar.show(
                                          'Failed to add price list');
                                    }
                                  },
                            child: const Text('Add',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.grey.shade100,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
            color: AppColors.primaryBlueColor, width: 1.5),
      ),
    );
  }

  Future<void> _confirmDelete(
      PriceListController controller, PriceListItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Delete Price List',
              style:
                  TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: Text(
              'Are you sure you want to delete "${item.priceListName}"?',
            style: const TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await controller.deletePriceList(
          context: context, id: item.id);
      if (!mounted) return;
      if (success) {
        NotifySnackBar.show('Deleted successfully', SnackBarType.Success);
      } else {
        NotifySnackBar.show('Failed to delete');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<PriceListController, BranchController>(
      builder: (context, controller, branchController, _) {
        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: CustomAppBar(
            title: 'Price List',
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
                    value: branchController.branches.any(
                            (b) => b.id == controller.selectedBranchId)
                        ? controller.selectedBranchId
                        : null,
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
                      return branchController.branches.map((branch) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.store_rounded,
                                size: 16,
                                color: AppColors.primaryBlueColor),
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
                      controller.setSelectedBranchId(value);
                      controller.fetchPriceLists(context: context);
                    },
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
                  onPressed: () => _showAddDialog(controller),
                  backgroundColor: AppColors.primaryBlueColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
          body: _buildPriceListContent(controller),
        );
      },
    );
  }

  Widget _buildPriceListContent(PriceListController controller) {
    if (controller.isPriceListLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.priceLists.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.price_change_outlined,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No price lists found',
              style: TextStyle(
                  fontSize: 14, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap + to add a new price list',
              style: TextStyle(
                  fontSize: 12, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: controller.priceLists.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = controller.priceLists[index];
        return _buildPriceListCard(controller, item);
      },
    );
  }

  Widget _buildPriceListCard(
      PriceListController controller, PriceListItem item) {
    final isIncrement = item.priceListType.toLowerCase() == 'increment';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isIncrement
                ? Colors.green.shade50
                : Colors.red.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isIncrement
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            color: isIncrement
                ? Colors.green.shade600
                : Colors.red.shade600,
            size: 22,
          ),
        ),
        title: Text(
          item.priceListName,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black87),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isIncrement
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.priceListType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isIncrement
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.adjustmentType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.purple.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.adjustmentType == 'Percentage'
                        ? '${item.adjustmentValue}%'
                        : '${item.adjustmentValue}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isIncrement
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.baseValue,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item.baseValueType,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete_outline_rounded,
              color: Colors.red.shade400, size: 22),
          onPressed: () => _confirmDelete(controller, item),
        ),
      ),
    );
  }
}
