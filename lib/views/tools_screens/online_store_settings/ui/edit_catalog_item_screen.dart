import 'dart:convert';
import 'dart:io';

import 'package:accounting_flutter/model/response_model/master_reponse_model/item_response_model.dart';
import 'package:accounting_flutter/model/response_model/online_catalog_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_catalog_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/custom_text_fields.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class EditCatalogItemScreen extends StatefulWidget {
  final OnlineCatalogItem item;
  final int branchId;

  const EditCatalogItemScreen({
    super.key,
    required this.item,
    required this.branchId,
  });

  @override
  State<EditCatalogItemScreen> createState() => _EditCatalogItemScreenState();
}

class _EditCatalogItemScreenState extends State<EditCatalogItemScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _onlineNameController;
  late final TextEditingController _shortDescController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _onlinePriceController;
  late final TextEditingController _onlineMrpController;
  late final TextEditingController _unitLabelController;
  late final TextEditingController _displayOrderController;
  late final TextEditingController _availableQtyController;
  late bool _isAvailable;

  // Images
  final List<File> _newImageFiles = [];
  late List<CatalogImage> _existingImages;
  final ImagePicker _imagePicker = ImagePicker();

  // Highlights
  late List<Map<String, dynamic>> _highlights;

  // Variants
  late List<Map<String, dynamic>> _variants;

  Map<String, String> _imageHeaders = {};

  @override
  void initState() {
    super.initState();
    _loadAuthHeaders();
    final item = widget.item;
    _onlineNameController = TextEditingController(text: item.onlineName ?? item.itemName ?? '');
    _shortDescController = TextEditingController(text: item.shortDescription ?? '');
    _descriptionController = TextEditingController(text: item.description ?? '');
    _onlinePriceController = TextEditingController(text: item.onlinePrice?.toString() ?? '');
    _onlineMrpController = TextEditingController(text: item.onlineMrp?.toString() ?? '');
    _unitLabelController = TextEditingController(text: item.unitLabel ?? '');
    _displayOrderController = TextEditingController(text: (item.displayOrder ?? 1).toString());
    _availableQtyController = TextEditingController(text: (item.onlineAvailableQty ?? 0).toString());
    _isAvailable = item.isAvailable ?? true;

    _existingImages = List.from(item.images ?? []);

    _highlights = (item.highlights ?? []).map((h) => <String, dynamic>{
      'key': h.key ?? '',
      'value': h.value ?? '',
      'displayOrder': h.displayOrder ?? 0,
    }).toList();

    _variants = (item.variants ?? []).map((v) => <String, dynamic>{
      'id': v.id,
      'itemVariantId': v.itemVariantId ?? 0,
      'variantName': v.variantName,
      'onlinePrice': v.onlinePrice ?? 0.0,
      'onlineMrp': v.onlineMrp ?? 0.0,
      'unitLabel': v.unitLabel ?? '',
      'isAvailable': v.isAvailable ?? true,
      'displayOrder': v.displayOrder ?? 0,
    }).toList();
  }

  Future<void> _loadAuthHeaders() async {
    final token = await SecureStorage.getAccessToken();
    if (token != null && mounted) {
      setState(() {
        _imageHeaders = {'Authorization': 'Bearer $token'};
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
      appBar: CustomAppBar(title: 'Edit Catalog Item'),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 20),
              _buildVariantsSection(),
              const SizedBox(height: 24),
              CustomButton(
                title: 'Update Item',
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
        if (_existingImages.isEmpty && _newImageFiles.isEmpty)
          Text(
            'No images',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          )
        else
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                // Existing images
                ..._existingImages.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final img = entry.value;
                  return _buildExistingImageTile(img, idx);
                }),
                // New images
                ..._newImageFiles.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final file = entry.value;
                  return _buildNewImageTile(file, idx);
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildExistingImageTile(CatalogImage img, int idx) {
    Widget imageWidget;
    final url = img.imageUrl ?? '';
    if (url.startsWith('data:image')) {
      try {
        final base64Str = url.split(',').last;
        final bytes = base64Decode(base64Str);
        imageWidget = Image.memory(bytes, fit: BoxFit.cover, width: 100, height: 100);
      } catch (_) {
        imageWidget = Container(
          width: 100,
          height: 100,
          color: AppColors.fieldColor,
          child: Icon(Icons.broken_image, color: AppColors.hintTextColor),
        );
      }
    } else {
      final fullUrl = url.startsWith('http') ? url : '${ApiEndpoint.baseUrl}$url';
      imageWidget = Image.network(fullUrl, headers: _imageHeaders, fit: BoxFit.cover, width: 100, height: 100,
        errorBuilder: (_, __, ___) => Container(
          width: 100,
          height: 100,
          color: AppColors.fieldColor,
          child: Icon(Icons.broken_image, color: AppColors.hintTextColor),
        ),
      );
    }

    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          width: 100,
          height: 100,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: imageWidget,
        ),
        Positioned(
          top: 4,
          right: 14,
          child: GestureDetector(
            onTap: () => setState(() => _existingImages.removeAt(idx)),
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
  }

  Widget _buildNewImageTile(File file, int idx) {
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            image: DecorationImage(
              image: FileImage(file),
              fit: BoxFit.cover,
            ),
          ),
        ),
        Positioned(
          top: 4,
          right: 14,
          child: GestureDetector(
            onTap: () => setState(() => _newImageFiles.removeAt(idx)),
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
                    setState(() => _newImageFiles.add(File(image.path)));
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
                    setState(() => _newImageFiles.add(File(image.path)));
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
            'No highlights',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          )
        else
          ..._highlights.asMap().entries.map((entry) {
            final idx = entry.key;
            final h = entry.value;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: () => _showEditHighlightDialog(idx),
              title: Text(
                '${h['key']}: ${h['value']}',
                style: appTextStyle(13, FontWeight.w400, AppColors.darkGrey),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: AppColors.primaryBlueColor, size: 20),
                    onPressed: () => _showEditHighlightDialog(idx),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: AppColors.redColor, size: 20),
                    onPressed: () => setState(() => _highlights.removeAt(idx)),
                  ),
                ],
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
                  _highlights.add(<String, dynamic>{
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

  void _showEditHighlightDialog(int idx) {
    final h = _highlights[idx];
    final keyController = TextEditingController(text: h['key']);
    final valueController = TextEditingController(text: h['value']);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Edit Highlight',
            style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyController,
              decoration: const InputDecoration(
                labelText: 'Key',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueController,
              decoration: const InputDecoration(
                labelText: 'Value',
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
                  _highlights[idx]['key'] = keyController.text;
                  _highlights[idx]['value'] = valueController.text;
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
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
            'No variants',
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
                '${v['variantName'] ?? 'Variant'} - ₹${v['onlinePrice']}',
                style: appTextStyle(13, FontWeight.w500, AppColors.darkGrey),
              ),
              subtitle: Text(
                v['unitLabel'] ?? '',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit_outlined, color: AppColors.primaryBlueColor, size: 20),
                    onPressed: () => _showEditVariantDialog(idx),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: AppColors.redColor, size: 20),
                    onPressed: () => setState(() => _variants.removeAt(idx)),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _showAddVariantDialog() async {
    List<ItemVariantResponse> itemVariants = [];

    try {
      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.getItems}/${widget.item.itemId}',
        requiresAuth: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        final item = ItemsResponseModel.fromJson(response);
        itemVariants = item.variants ?? [];
      }
    } catch (_) {}

    if (!mounted) return;

    final variantIdCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final mrpCtrl = TextEditingController();
    final unitCtrl = TextEditingController();
    bool available = true;

    // Filter out variants already added
    final existingVariantIds = _variants
        .map((v) => v['itemVariantId'] as int?)
        .whereType<int>()
        .toSet();
    final availableVariants = itemVariants
        .where((v) => !existingVariantIds.contains(v.id))
        .toList();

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
                if (availableVariants.isNotEmpty) ...[
                  DropdownButtonFormField<ItemVariantResponse>(
                    decoration: const InputDecoration(
                      labelText: 'Select Variant',
                      border: OutlineInputBorder(),
                    ),
                    items: availableVariants.map((v) {
                      return DropdownMenuItem<ItemVariantResponse>(
                        value: v,
                        child: Text(
                          '${v.name ?? 'Variant ${v.id}'} - ₹${v.saleRate ?? v.price ?? 0}',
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
                if (availableVariants.isEmpty)
                  TextField(
                    controller: variantIdCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Item Variant ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (availableVariants.isEmpty)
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
                    hintText: 'e.g. 1kg',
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
                    _variants.add(<String, dynamic>{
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

  void _showEditVariantDialog(int idx) {
    final v = _variants[idx];
    final nameCtrl = TextEditingController(text: v['variantName'] ?? '');
    final priceCtrl = TextEditingController(text: v['onlinePrice']?.toString() ?? '');
    final mrpCtrl = TextEditingController(text: v['onlineMrp']?.toString() ?? '');
    final unitCtrl = TextEditingController(text: v['unitLabel'] ?? '');
    bool available = v['isAvailable'] ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Edit Variant',
              style: appTextStyle(16, FontWeight.w600, AppColors.primaryTextColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Variant Name',
                    hintText: 'e.g. 500g',
                    border: OutlineInputBorder(),
                  ),
                ),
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
                if (nameCtrl.text.isNotEmpty && priceCtrl.text.isNotEmpty) {
                  setState(() {
                    _variants[idx]['variantName'] = nameCtrl.text;
                    _variants[idx]['onlinePrice'] = double.tryParse(priceCtrl.text) ?? 0;
                    _variants[idx]['onlineMrp'] = double.tryParse(mrpCtrl.text) ?? 0;
                    _variants[idx]['unitLabel'] = unitCtrl.text;
                    _variants[idx]['isAvailable'] = available;
                  });
                }
                Navigator.pop(ctx);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  // --- Submit ---
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<OnlineCatalogController>();

    // 1. Delete removed images
    final originalImageIds = (widget.item.images ?? []).map((img) => img.id).toSet();
    final remainingImageIds = _existingImages.map((img) => img.id).toSet();
    final deletedImageIds = originalImageIds.difference(remainingImageIds);

    for (final imageId in deletedImageIds) {
      if (imageId != null) {
        await controller.deleteImage(
          context: context,
          imageId: imageId,
          showLoader: false,
        );
      }
    }

    // 2. Upload new images
    if (_newImageFiles.isNotEmpty && mounted) {
      final formData = FormData();
      for (int i = 0; i < _newImageFiles.length; i++) {
        final file = _newImageFiles[i];
        final fileName = file.path.split(Platform.pathSeparator).last;
        formData.files.add(MapEntry(
          'images',
          await MultipartFile.fromFile(file.path, filename: fileName),
        ));
      }
      await controller.uploadImages(
        context: context,
        catalogItemId: widget.item.id!,
        formData: formData,
        showLoader: false,
      );
    }

    // 3. Update item fields
    final body = <String, dynamic>{
      'onlineName': _onlineNameController.text.trim(),
      'shortDescription': _shortDescController.text.trim(),
      'description': _descriptionController.text.trim(),
      'onlinePrice': double.tryParse(_onlinePriceController.text) ?? 0,
      'onlineMrp': double.tryParse(_onlineMrpController.text) ?? 0,
      'unitLabel': _unitLabelController.text.trim(),
      'displayOrder': int.tryParse(_displayOrderController.text) ?? 1,
      'isAvailable': _isAvailable,
      'onlineAvailableQty': int.tryParse(_availableQtyController.text) ?? 0,
    };

    final success = await controller.updateCatalogItem(
      context: context,
      itemId: widget.item.id!,
      branchId: widget.branchId,
      body: body,
    );

    // 4. Update variants via dedicated endpoint
    if (success && mounted && _variants.isNotEmpty) {
      await controller.updateVariants(
        context: context,
        itemId: widget.item.id!,
        branchId: widget.branchId,
        variants: _variants.map((v) => <String, dynamic>{
          'itemVariantId': v['itemVariantId'],
          'onlinePrice': v['onlinePrice'],
          'onlineMrp': v['onlineMrp'],
          'unitLabel': v['unitLabel'],
          'isAvailable': v['isAvailable'],
          'displayOrder': v['displayOrder'],
        }).toList(),
      );
    }

    // 5. Update highlights via dedicated endpoint
    if (success && mounted) {
      await controller.updateHighlights(
        context: context,
        itemId: widget.item.id!,
        branchId: widget.branchId,
        highlights: _highlights,
      );
    }

    if (success && mounted) {
      Navigator.pop(context);
    }
  }
}
