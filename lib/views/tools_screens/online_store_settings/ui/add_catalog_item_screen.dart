import 'dart:convert';
import 'dart:io';

import 'package:accounting_flutter/model/response_model/master_reponse_model/get_branch_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/item_list_response.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_catalog_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/custom_text_fields.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class AddCatalogItemScreen extends StatefulWidget {
  const AddCatalogItemScreen({super.key});

  @override
  State<AddCatalogItemScreen> createState() => _AddCatalogItemScreenState();
}

class _AddCatalogItemScreenState extends State<AddCatalogItemScreen> {
  final _formKey = GlobalKey<FormState>();

  // Branch selection
  int? _selectedBranchId;
  List<GetBranchResponseModel> _branches = [];

  // Item selection
  ItemsResponseModel? _selectedItem;

  // Controllers
  final _onlineNameController = TextEditingController();
  final _shortDescController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _onlinePriceController = TextEditingController();
  final _onlineMrpController = TextEditingController();
  final _unitLabelController = TextEditingController();
  final _displayOrderController = TextEditingController(text: '1');
  final _availableQtyController = TextEditingController(text: '0');
  bool _isAvailable = true;

  // Images
  final List<File> _imageFiles = [];
  final ImagePicker _imagePicker = ImagePicker();

  // Highlights
  final List<Map<String, dynamic>> _highlights = [];

  // Variants
  final List<Map<String, dynamic>> _variants = [];

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    final branchController = context.read<BranchController>();
    if (branchController.branches.isEmpty) {
      await branchController.getBranches(context: context);
    }
    if (mounted) {
      setState(() {
        _branches = branchController.branches;
        if (_branches.isNotEmpty && _selectedBranchId == null) {
          _selectedBranchId = _branches.first.id;
        }
      });
    }
  }

  @override
  void dispose() {
    _onlineNameController.dispose();
    _shortDescController.dispose();
    _descriptionController.dispose();
    _onlinePriceController.dispose();
    _onlineMrpController.dispose();
    _unitLabelController.dispose();
    _displayOrderController.dispose();
    _availableQtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: 'Add Catalog Item'),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBranchDropdown(),
              const SizedBox(height: 16),
              _buildItemPicker(),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _onlineNameController,
                isHeading: true,
                headingTitle: 'Online Name',
                hintText: 'Display name for online catalog',
                isMandatory: true,
                validator: (val) =>
                    val == null || val.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _shortDescController,
                isHeading: true,
                headingTitle: 'Short Description',
                hintText: 'Brief description',
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: _descriptionController,
                isHeading: true,
                headingTitle: 'Description',
                hintText: 'Detailed description',
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _onlinePriceController,
                      isHeading: true,
                      headingTitle: 'Online Price',
                      hintText: '0.00',
                      type: TextInputType.number,
                      isMandatory: true,
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _onlineMrpController,
                      isHeading: true,
                      headingTitle: 'Online MRP',
                      hintText: '0.00',
                      type: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _unitLabelController,
                      isHeading: true,
                      headingTitle: 'Unit Label',
                      hintText: 'e.g. ₹4/100 g',
                      isMandatory: true,
                      validator: (val) =>
                          val == null || val.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      controller: _displayOrderController,
                      isHeading: true,
                      headingTitle: 'Display Order',
                      hintText: '1',
                      type: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildAvailabilitySwitch(),
              const SizedBox(height: 20),
              _buildImagesSection(),
              const SizedBox(height: 20),
              _buildHighlightsSection(),
              if (_selectedItem?.hasVariants == true) ...[
                const SizedBox(height: 20),
                _buildVariantsSection(),
              ],
              const SizedBox(height: 24),
              CustomButton(
                title: 'Add to Catalog',
                onTap: _submitForm,
                backgroundColor: AppColors.primaryBlueColor,
                textColor: AppColors.whiteColor,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Branch',
              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
            ),
            Text(' *', style: appTextStyle(14, FontWeight.w500, Colors.red)),
          ],
        ),
        const SizedBox(height: 6),
        _branches.isEmpty
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.hintTextColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Loading branches...',
                  style: appTextStyle(14, FontWeight.w400, AppColors.hintTextColor),
                ),
              )
            : DropdownButtonFormField<int>(
                value: _selectedBranchId,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                items: _branches.map((branch) {
                  return DropdownMenuItem<int>(
                    value: branch.id,
                    child: Text(
                      branch.branchName ?? 'Branch ${branch.id}',
                      style: appTextStyle(
                          14, FontWeight.w400, AppColors.primaryTextColor),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _selectedBranchId = val;
                    // Reset selected item when branch changes to avoid cross-branch item selection.
                    _selectedItem = null;
                  });
                },
                validator: (val) => val == null ? 'Please select a branch' : null,
              ),
      ],
    );
  }

  Widget _buildItemPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Select Item',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            Text(' *', style: appTextStyle(14, FontWeight.w600, AppColors.redColor)),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _showItemPickerDialog,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fieldColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Text(
              _selectedItem != null
                  ? '${_selectedItem!.itemName} (${_selectedItem!.categoryName ?? 'No Category'})'
                  : 'Tap to select an item',
              style: appTextStyle(
                14,
                FontWeight.w400,
                _selectedItem != null
                    ? AppColors.primaryTextColor
                    : AppColors.hintTextColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showItemPickerDialog() async {
    final itemsController = context.read<ItemsController>();

    if (_selectedBranchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a branch first')),
      );
      return;
    }

    // Always fetch items for the currently selected branch.
    await itemsController.setBranch(_selectedBranchId, context: context);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return _ItemSearchSheet(
          itemsController: itemsController,
          selectedBranchId: _selectedBranchId,
          onItemSelected: (item) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              setState(() {
                _selectedItem = item;
                _onlineNameController.text = item.itemName ?? '';
                _onlinePriceController.text =
                    item.salesRate?.toString() ?? '';
                _onlineMrpController.text =
                    item.mrp?.toString() ?? '';
                _unitLabelController.text = item.unit ?? '';
                _variants.clear();
                _highlights.clear();
              });
            });
          },
        );
      },
    );
  }

  Widget _buildAvailabilitySwitch() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Available',
          style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
        ),
        Switch(
          value: _isAvailable,
          activeColor: AppColors.primaryBlueColor,
          onChanged: (val) => setState(() => _isAvailable = val),
        ),
      ],
    );
  }

  // --- Images Section ---
  Widget _buildImagesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Images',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            IconButton(
              onPressed: _showImagePickerOptions,
              icon: Icon(Icons.add_circle_outline,
                  color: AppColors.primaryBlueColor),
            ),
          ],
        ),
        if (_imageFiles.isEmpty)
          Text(
            'No images added',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          )
        else
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _imageFiles.length,
              itemBuilder: (_, idx) {
                return Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: FileImage(_imageFiles[idx]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 14,
                      child: GestureDetector(
                        onTap: () => setState(() => _imageFiles.removeAt(idx)),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close, size: 16, color: AppColors.redColor),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt, color: AppColors.primaryBlueColor),
                title: const Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final XFile? image = await _imagePicker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() => _imageFiles.add(File(image.path)));
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library, color: AppColors.primaryBlueColor),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final XFile? image = await _imagePicker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() => _imageFiles.add(File(image.path)));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Highlights Section ---
  Widget _buildHighlightsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Highlights',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            IconButton(
              onPressed: _showAddHighlightDialog,
              icon: Icon(Icons.add_circle_outline,
                  color: AppColors.primaryBlueColor),
            ),
          ],
        ),
        if (_highlights.isEmpty)
          Text(
            'No highlights added',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          )
        else
          ..._highlights.asMap().entries.map((entry) {
            final idx = entry.key;
            final h = entry.value;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${h['key']}: ${h['value']}',
                style: appTextStyle(13, FontWeight.w400, AppColors.darkGrey),
              ),
              trailing: IconButton(
                icon: Icon(Icons.delete_outline, color: AppColors.redColor, size: 20),
                onPressed: () => setState(() => _highlights.removeAt(idx)),
              ),
            );
          }),
      ],
    );
  }

  void _showAddHighlightDialog() {
    final keyController = TextEditingController();
    final valueController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Add Highlight',
            style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'Key',
                hintText: 'e.g. Pack Size',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueController,
              decoration: const InputDecoration(
                labelText: 'Value',
                hintText: 'e.g. 1 kg',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (keyController.text.isNotEmpty && valueController.text.isNotEmpty) {
                setState(() {
                  _highlights.add({
                    'key': keyController.text,
                    'value': valueController.text,
                    'displayOrder': _highlights.length,
                  });
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // --- Variants Section ---
  Widget _buildVariantsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Variants',
              style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
            ),
            IconButton(
              onPressed: _showAddVariantDialog,
              icon: Icon(Icons.add_circle_outline,
                  color: AppColors.primaryBlueColor),
            ),
          ],
        ),
        if (_variants.isEmpty)
          Text(
            'No variants added',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          )
        else
          ..._variants.asMap().entries.map((entry) {
            final idx = entry.key;
            final v = entry.value;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${v['variantName'] ?? 'Variant #${v['itemVariantId']}'} - ₹${v['onlinePrice']}',
                style: appTextStyle(13, FontWeight.w500, AppColors.darkGrey),
              ),
              subtitle: Text(
                v['unitLabel'] ?? '',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              trailing: IconButton(
                icon: Icon(Icons.delete_outline, color: AppColors.redColor, size: 20),
                onPressed: () => setState(() => _variants.removeAt(idx)),
              ),
            );
          }),
      ],
    );
  }

  void _showAddVariantDialog() {
    final variantIdCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final mrpCtrl = TextEditingController();
    final unitCtrl = TextEditingController();
    bool available = true;

    // Get variants from selected item
    final itemVariants = _selectedItem?.variants ?? [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Add Variant',
              style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (itemVariants.isNotEmpty) ...[
                  DropdownButtonFormField<ItemVariantResponse>(
                    decoration: const InputDecoration(
                      labelText: 'Select Variant',
                      border: OutlineInputBorder(),
                    ),
                    items: itemVariants.map((v) {
                      return DropdownMenuItem<ItemVariantResponse>(
                        value: v,
                        child: Text(
                          '${v.name ?? 'Variant ${v.id}'}  -  ₹${v.saleRate ?? v.price ?? 0}',
                          style: appTextStyle(13, FontWeight.w400, AppColors.primaryTextColor),
                        ),
                      );
                    }).toList(),
                    onChanged: (variant) {
                      if (variant != null) {
                        setDialogState(() {
                          variantIdCtrl.text = variant.id?.toString() ?? '';
                          priceCtrl.text = (variant.saleRate ?? variant.price ?? 0).toString();
                          mrpCtrl.text = (variant.mrp ?? 0).toString();
                          unitCtrl.text = variant.name ?? '';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                if (itemVariants.isEmpty)
                  TextField(
                    controller: variantIdCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Item Variant ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (itemVariants.isEmpty)
                  const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Online Price',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mrpCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Online MRP',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unit Label',
                    hintText: 'e.g. ₹6/100 g',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Available'),
                    Switch(
                      value: available,
                      activeColor: AppColors.primaryBlueColor,
                      onChanged: (v) => setDialogState(() => available = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (variantIdCtrl.text.isNotEmpty && priceCtrl.text.isNotEmpty) {
                  setState(() {
                    _variants.add({
                      'itemVariantId': int.tryParse(variantIdCtrl.text) ?? 0,
                      'variantName': unitCtrl.text.isNotEmpty ? unitCtrl.text : null,
                      'onlinePrice': double.tryParse(priceCtrl.text) ?? 0,
                      'onlineMrp': double.tryParse(mrpCtrl.text) ?? 0,
                      'unitLabel': unitCtrl.text,
                      'isAvailable': available,
                      'displayOrder': _variants.length,
                    });
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  // --- Submit ---
  Future<void> _submitForm() async {
    if (_selectedItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an item')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_selectedBranchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a branch')),
      );
      return;
    }
    final branchId = _selectedBranchId!;

    final body = <String, dynamic>{
      'itemId': _selectedItem!.id,
      'categoryId': _selectedItem!.categoryId,
      'onlineName': _onlineNameController.text.trim(),
      'shortDescription': _shortDescController.text.trim(),
      'description': _descriptionController.text.trim(),
      'onlinePrice': double.tryParse(_onlinePriceController.text) ?? 0,
      'onlineMrp': double.tryParse(_onlineMrpController.text) ?? 0,
      'unitLabel': _unitLabelController.text.trim(),
      'displayOrder': int.tryParse(_displayOrderController.text) ?? 1,
      'isAvailable': _isAvailable,
      'onlineAvailableQty': int.tryParse(_availableQtyController.text) ?? 0,
      'highlights': _highlights,
      'variants': _variants,
    };

    final controller = context.read<OnlineCatalogController>();
    final catalogItemId = await controller.addCatalogItem(
      context: context,
      branchId: branchId,
      body: body,
    );

    // Upload images if item was created successfully
    if (catalogItemId != null && _imageFiles.isNotEmpty && mounted) {
      final formData = FormData();
      for (int i = 0; i < _imageFiles.length; i++) {
        final file = _imageFiles[i];
        final fileName = file.path.split(Platform.pathSeparator).last;
        formData.files.add(MapEntry(
          'images',
          await MultipartFile.fromFile(file.path, filename: fileName),
        ));
      }
      await controller.uploadImages(
        context: context,
        catalogItemId: catalogItemId,
        formData: formData,
      );
    }

    if (catalogItemId != null && mounted) {
      Navigator.pop(context);
    }
  }
}

/// Stateful bottom sheet widget for searching items via API
class _ItemSearchSheet extends StatefulWidget {
  final ItemsController itemsController;
  final int? selectedBranchId;
  final void Function(ItemsResponseModel item) onItemSelected;

  const _ItemSearchSheet({
    required this.itemsController,
    required this.selectedBranchId,
    required this.onItemSelected,
  });

  @override
  State<_ItemSearchSheet> createState() => _ItemSearchSheetState();
}

class _ItemSearchSheetState extends State<_ItemSearchSheet> {
  final _searchController = TextEditingController();
  List<ItemsResponseModel> _results = [];
  bool _isSearching = false;

  bool get _isTypingSearch => _searchController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _results = _filterBySelectedBranch(widget.itemsController.allItems);
    widget.itemsController.addListener(_syncItemsFromController);
  }

  @override
  void dispose() {
    widget.itemsController.removeListener(_syncItemsFromController);
    _searchController.dispose();
    super.dispose();
  }

  void _syncItemsFromController() {
    if (!mounted || _isTypingSearch) return;
    setState(() {
      _results = _filterBySelectedBranch(widget.itemsController.allItems);
    });
  }

  Future<void> _loadMoreIfNeeded(ScrollController scrollController) async {
    if (_isTypingSearch || _isSearching) return;
    if (!widget.itemsController.hasNextPage || widget.itemsController.isLoadingMore) {
      return;
    }

    if (scrollController.position.pixels >=
        scrollController.position.maxScrollExtent - 120) {
      await widget.itemsController.loadMoreItems(context: context);
      if (!mounted) return;
      setState(() {
        _results = _filterBySelectedBranch(widget.itemsController.allItems);
      });
    }
  }

  List<ItemsResponseModel> _filterBySelectedBranch(List<ItemsResponseModel> items) {
    final selectedBranchId = widget.selectedBranchId;
    if (selectedBranchId == null) return items;
    return items.where((item) {
      final itemBranchId = item.branchId?.toInt();
      return itemBranchId == selectedBranchId;
    }).toList();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      // Reset to initial items (already loaded)
      if (mounted) {
        setState(() {
          _results = _filterBySelectedBranch(widget.itemsController.allItems);
          _isSearching = false;
        });
      }
      return;
    }

    setState(() => _isSearching = true);

    try {
      final apiProvider = ApiProvider();
      final branchQuery = widget.selectedBranchId != null
        ? '&branchId=${widget.selectedBranchId}'
        : '';
      final url =
        '${ApiEndpoint.getItems}?page=1&pageSize=50&search=${Uri.encodeComponent(query.trim())}$branchQuery';
      final response = await apiProvider.get(url, requiresAuth: true);

      if (response != null && mounted) {
        final paginatedResponse = ItemListResponse.fromJson(
          response is Map<String, dynamic>
              ? response
              : jsonDecode(jsonEncode(response)),
        );
        // Deduplicate by item name (variants cause same item to appear multiple times)
        final seen = <String>{};
        final uniqueItems = paginatedResponse.data.where((item) {
          final name = (item.itemName ?? '').toLowerCase();
          if (seen.contains(name)) return false;
          seen.add(name);
          return true;
        }).toList();
        setState(() {
          _results = _filterBySelectedBranch(uniqueItems);
          _isSearching = false;
        });
      } else if (mounted) {
        setState(() => _isSearching = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollController) {
        return Container(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hintTextColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search items...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _performSearch('');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12),
                ),
                onSubmitted: _performSearch,
                textInputAction: TextInputAction.search,
                onChanged: (val) {
                  setState(() {});
                  // Auto search after 2+ characters
                  if (val.length >= 2) {
                    _performSearch(val);
                  }
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _isSearching
                    ? const Center(child: CircularProgressIndicator())
                    : _results.isEmpty
                        ? Center(
                            child: Text(
                              'No items found',
                              style: appTextStyle(
                                  14, FontWeight.w400, AppColors.mediumGrey),
                            ),
                          )
                        : NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification.metrics.axis == Axis.vertical) {
                                _loadMoreIfNeeded(scrollController);
                              }
                              return false;
                            },
                            child: ListView.builder(
                              controller: scrollController,
                              itemCount: _results.length +
                                  (!_isTypingSearch &&
                                          widget.itemsController.isLoadingMore
                                      ? 1
                                      : 0),
                              itemBuilder: (_, index) {
                                if (index >= _results.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Center(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.5),
                                      ),
                                    ),
                                  );
                                }

                                final item = _results[index];
                                return ListTile(
                                  title: Text(
                                    item.itemName ?? '',
                                    style: appTextStyle(14, FontWeight.w500,
                                        AppColors.primaryTextColor),
                                  ),
                                  subtitle: Text(
                                    item.categoryName ?? 'No Category',
                                    style: appTextStyle(
                                        12, FontWeight.w400, AppColors.mediumGrey),
                                  ),
                                  trailing: Text(
                                    '₹${item.salesRate?.toStringAsFixed(2) ?? '0.00'}',
                                    style: appTextStyle(13, FontWeight.w600,
                                        AppColors.primaryBlueColor),
                                  ),
                                  onTap: () {
                                    Navigator.pop(context);
                                    widget.onItemSelected(item);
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
      },
    );
  }
}
