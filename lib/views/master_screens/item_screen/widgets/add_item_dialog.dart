import 'dart:io';

import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/services/transliteration_service.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/controller/manufacture_controller.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:accounting_flutter/views/tools_screens/General_Settings/controller/General_Settings_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/add_item_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/add_item_request_model.dart';
import 'package:accounting_flutter/views/purchase_screens/purchase_entry_screen/model/pos_category_model.dart';
import 'package:accounting_flutter/views/master_screens/item_screen/controller/items_controller.dart';
import 'package:accounting_flutter/views/master_screens/category_screen/controller/category_controller.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';

class AddItemDialog extends StatefulWidget {
  const AddItemDialog({super.key});

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _itemNameController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _hsnCodeController = TextEditingController();
  final TextEditingController _sacCodeController = TextEditingController();
  // Map of branchId -> TextEditingController for regional names
  final Map<int, TextEditingController> _regionalNameControllers = {};
  final TextEditingController _netWeightController = TextEditingController();
  final TextEditingController _rackController = TextEditingController();
  final TextEditingController _purchaseRateController = TextEditingController(
    text: '0',
  );
  final TextEditingController _salesRateController = TextEditingController(
    text: '0',
  );
  final TextEditingController _mrpController = TextEditingController(text: '0');
  final TextEditingController _stockController = TextEditingController(
    text: '0',
  );
  double _selectedTax = 0;
  final List<double> _taxOptions = [0, 0.25, 3, 5, 12, 18, 28, 40];

  // Unit options
  final List<UnitOption> _unitOptions = const [
    UnitOption('Kilogram - KG', 'kg'),
    UnitOption('Gram - G', 'g'),
    UnitOption('Litre - L', 'l'),
    UnitOption('Millilitre - ML', 'ml'),
    UnitOption('Piece - PCS', 'pcs'),
    UnitOption('Box - BOX', 'box'),
    UnitOption('Pack - PACK', 'pack'),
    UnitOption('Dozen - DZN', 'dzn'),
    UnitOption('Meter - M', 'm'),
    UnitOption('Centimeter - CM', 'cm'),
    UnitOption('Inch - IN', 'in'),
    UnitOption('Foot - FT', 'ft'),
    UnitOption('Square Meter - SQM', 'sqm'),
    UnitOption('Square Foot - SQFT', 'sqft'),
    UnitOption('Bottles - BTL', 'btl'),
    UnitOption('Rolls - ROLL', 'roll'),
    UnitOption('Numbers - NOS', 'nos'),
    UnitOption('Pairs - PRS', 'prs'),
    UnitOption('Cans - CAN', 'can'),
    UnitOption('Bundles - BDL', 'bdl'),
  ];
  UnitOption? _selectedUnit;

  List<PosCategory> _categories = [];
  PosCategory? _selectedCategory;
  GetAllManufacture? _selectedManufacturer;
  int _selectedItemClass = 0; // 0-General, 1-Raw, 2-Service
  bool _isLoading = false;
  File? _selectedImage;
  final ImagePicker _imagePicker = ImagePicker();
  List<int> _selectedBranchIds = [];
  bool _selectAllBranches = false;
  bool _salesInclusive = true;
  bool _purchaseInclusive = true;
  bool _isActive = true;
  bool _serialNumberAvailable = false;

  // Section expand/collapse state
  bool _additionalDetailsExpanded = false;
  bool _barcodeImageExpanded = false;

  // Variant related state
  int _selectedVariantType = 0; // 0-none, 1-qty, 2-feature
  final TextEditingController _baseUnitController = TextEditingController();
  bool _hasVariants = false;
  List<Map<String, TextEditingController>> _variantControllers = [];

  // Rental related state
  bool _alsoRental = false;
  bool _isKotModule = false;
  final TextEditingController _rentalRateController = TextEditingController(text: '0');

  // Transliteration service instance
  final TransliterationService _transliterationService =
      TransliterationService();
  // Track branch language codes for transliteration
  // Track if transliteration is in progress
  bool _isTranslating = false;

  // Show variant type from General Settings
  bool _showVariantType = false;

  // Tracks calcQtyValues listeners added to parent controllers (salesRate / mrp)
  // so they can be removed when a variant is deleted or the form is reset.
  final List<VoidCallback?> _variantQtyListeners = [];

  // Show transliteration suggestions dialog
  Future<void> _showSuggestionsDialog(
    int branchId,
    String regionalLanguage,
    TextEditingController controller,
  ) async {
    final itemName = _itemNameController.text.trim();
    if (itemName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please enter item name first')));
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlueColor),
      ),
    );

    try {
      final suggestions = await _transliterationService.getSuggestions(
        itemName,
        regionalLanguage,
      );

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (suggestions.isEmpty ||
          (suggestions.length == 1 && suggestions.first == itemName)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('No suggestions available')));
        return;
      }

      // Show suggestions dialog
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Select Transliteration',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: suggestions.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(
                    suggestions[index],
                    style: appTextStyle(
                      15,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  onTap: () {
                    controller.text = suggestions[index];
                    Navigator.pop(context);
                  },
                  tileColor: index == 0
                      ? AppColors.primaryBlueColor.withOpacity(0.1)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to get suggestions')));
      }
    }
  }

  // Track initial data loading state
  bool _isInitialLoading = true;

  @override
  void initState() {
    super.initState();
    // Load all data after the build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  // Load all initial data (branches, manufacturers, categories)
  Future<void> _loadInitialData() async {
    setState(() {
      _isInitialLoading = true;
    });

    try {
      // Load all data in parallel
      await Future.wait([
        context.read<BranchController>().getBranches(context: context),
        context.read<ManufactureController>().fetchAllManufacturer(
          context: context,
        ),
        context.read<GeneralSettingsController>().fetchGeneralSettings(
          context: context,
        ),
        _loadCategories(),
      ]);

      // Auto-select default manufacturer after all data loaded
      _autoSelectDefaultManufacturer();

      // Auto-select the first branch
      final branches = context.read<BranchController>().branches;
      if (branches.isNotEmpty && _selectedBranchIds.isEmpty) {
        _selectedBranchIds = [branches.first.id!];
      }

      // Check if KOT module
      final moduleName = await SecureStorage.getUserModuleName();
      _isKotModule = moduleName == 'kitchen_order_ticket';

      // Get showVariantType from General Settings
      final generalSettings = context
          .read<GeneralSettingsController>()
          .getGeneralSettings;
      if (generalSettings.isNotEmpty) {
        // Match the selected branch, fall back to any branch with the setting enabled
        final selectedBranchId = _selectedBranchIds.isNotEmpty ? _selectedBranchIds.first : null;
        final matchedSettings = selectedBranchId != null
            ? generalSettings.where((s) => s.branchId == selectedBranchId).firstOrNull
            : null;
        _showVariantType = (matchedSettings ?? generalSettings.first).showVariantType ?? false;
        // Also check if any branch has showVariantType enabled
        if (!_showVariantType) {
          _showVariantType = generalSettings.any((s) => s.showVariantType == true);
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isInitialLoading = false;
        });
      }
    }
  }

  // Transliterate item name to regional language (Manglish style)
  Future<void> _translateItemName(String itemName) async {
    if (itemName.isEmpty || _isTranslating) return;

    _isTranslating = true;

    final branchController = context.read<BranchController>();
    final branches = branchController.branches;

    for (var entry in _regionalNameControllers.entries) {
      final branchId = entry.key;
      final controller = entry.value;

      // Find the branch and its regional language
      final branch = branches.firstWhere(
        (b) => b.id == branchId,
        orElse: () => branches.first,
      );

      final regionalLanguage = branch.regionalLanguage ?? '';

      if (_transliterationService.isSupported(regionalLanguage)) {
        try {
          final transliteration = await _transliterationService.transliterate(
            itemName,
            regionalLanguage,
          );
          if (mounted) {
            controller.text = transliteration;
          }
        } catch (e) {
          // If transliteration fails, use the original item name
          if (mounted) {
            controller.text = itemName;
          }
        }
      } else {
        // If no transliteration needed, use item name
        controller.text = itemName;
      }
    }

    _isTranslating = false;
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _barcodeController.dispose();
    _hsnCodeController.dispose();
    _sacCodeController.dispose();
    // Dispose all regional name controllers
    for (var controller in _regionalNameControllers.values) {
      controller.dispose();
    }
    _regionalNameControllers.clear();
    _netWeightController.dispose();
    _rackController.dispose();
    _purchaseRateController.dispose();
    _salesRateController.dispose();
    _mrpController.dispose();
    _stockController.dispose();
    _baseUnitController.dispose();
    // Dispose variant controllers
    for (final listener in _variantQtyListeners) {
      if (listener != null) {
        _salesRateController.removeListener(listener);
        _mrpController.removeListener(listener);
      }
    }
    _variantQtyListeners.clear();
    for (var variantMap in _variantControllers) {
      for (var controller in variantMap.values) {
        controller.dispose();
      }
    }
    _variantControllers.clear();
    super.dispose();
  }

  // Add a new variant
  void _addVariant() {
    // Validate that the last variant is properly filled before adding a new one
    if (_variantControllers.isNotEmpty) {
      final lastVariant = _variantControllers.last;
      final name = lastVariant['name']?.text.trim() ?? '';

      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fill in the variant name before adding another',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // For Feature variant (type 2), also check saleRate and mrp
      if (_selectedVariantType == 2) {
        final saleRate =
            double.tryParse(lastVariant['saleRate']?.text ?? '0') ?? 0;
        final mrp = double.tryParse(lastVariant['mrp']?.text ?? '0') ?? 0;

        if (saleRate <= 0 || mrp <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please fill in Sale Rate and MRP before adding another variant',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      // For Qty variant (type 1), check multiplier
      if (_selectedVariantType == 1) {
        final multiplier =
            double.tryParse(lastVariant['multiplier']?.text ?? '0') ?? 0;

        if (multiplier <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Please fill in a valid multiplier before adding another variant',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
    }

    final multiplierController = TextEditingController(text: '1');
    final priceController = TextEditingController(
      text: _selectedVariantType == 2 ? '0' : _salesRateController.text,
    );
    final saleRateController = TextEditingController(text: '0');

    final mrpController = TextEditingController(text: '0');

    VoidCallback? parentQtyListener;
    if (_selectedVariantType == 1) {
      // Qty type: price = parent salesRate * multiplier, mrp = parent mrp * multiplier
      void calcQtyValues() {
        _calculateVariantPrice(multiplierController, priceController);
        _calculateVariantMrp(multiplierController, mrpController);
      }
      parentQtyListener = calcQtyValues;
      multiplierController.addListener(calcQtyValues);
      // Also listen to parent salesRate and mrp changes for automatic recalculation
      _salesRateController.addListener(calcQtyValues);
      _mrpController.addListener(calcQtyValues);
      // Calculate initial values
      calcQtyValues();
    } else if (_selectedVariantType == 2) {
      // Feature type: price = multiplier * variant saleRate
      void calcFeaturePrice() {
        final multiplier = double.tryParse(multiplierController.text) ?? 0;
        final saleRate = double.tryParse(saleRateController.text) ?? 0;
        priceController.text = (multiplier * saleRate).toStringAsFixed(2);
      }

      multiplierController.addListener(calcFeaturePrice);
      saleRateController.addListener(calcFeaturePrice);
      // Calculate initial values
      calcFeaturePrice();
    }

    _variantQtyListeners.add(parentQtyListener);
    setState(() {
      _variantControllers.add({
        'name': TextEditingController(),
        'multiplier': multiplierController,
        'price': priceController,
        'mrp': mrpController,
        'saleRate': saleRateController,
        'purchaseRate': TextEditingController(text: '0'),
        'tax': TextEditingController(text: _selectedTax.toString()),
        'stock': TextEditingController(text: '0'),
        'barcode': TextEditingController(),
        'rentalRate': TextEditingController(text: '0'),
      });
    });
  }

  // Calculate variant price based on salesRate * multiplier
  void _calculateVariantPrice(
    TextEditingController multiplierController,
    TextEditingController priceController,
  ) {
    final salesRate = double.tryParse(_salesRateController.text) ?? 0;
    final multiplier = double.tryParse(multiplierController.text) ?? 0;
    final calculatedPrice = salesRate * multiplier;
    priceController.text = calculatedPrice.toStringAsFixed(2);
  }

  // Calculate variant MRP based on parent MRP * multiplier
  void _calculateVariantMrp(
    TextEditingController multiplierController,
    TextEditingController mrpController,
  ) {
    final baseMrp = double.tryParse(_mrpController.text) ?? 0;
    final multiplier = double.tryParse(multiplierController.text) ?? 0;
    final calculatedMrp = baseMrp * multiplier;
    mrpController.text = calculatedMrp.toStringAsFixed(2);
  }

  // Remove a variant at index
  void _removeVariant(int index) {
    // Remove parent listeners before disposing controllers to prevent
    // "used after being disposed" errors when parent rate fields change.
    if (index < _variantQtyListeners.length) {
      final listener = _variantQtyListeners[index];
      if (listener != null) {
        _salesRateController.removeListener(listener);
        _mrpController.removeListener(listener);
      }
      _variantQtyListeners.removeAt(index);
    }
    setState(() {
      final variantMap = _variantControllers[index];
      for (var controller in variantMap.values) {
        controller.dispose();
      }
      _variantControllers.removeAt(index);
    });
  }

  void _incrementValue(TextEditingController controller) {
    final currentValue = int.tryParse(controller.text) ?? 0;
    controller.text = (currentValue + 1).toString();
  }

  void _decrementValue(TextEditingController controller) {
    final currentValue = int.tryParse(controller.text) ?? 0;
    if (currentValue > 0) {
      controller.text = (currentValue - 1).toString();
    }
  }

  Future<void> _loadCategories() async {
    final controller = Provider.of<ItemsController>(context, listen: false);
    final categories = await controller.getCategories(context: context, forceRefresh: true);
    _categories = categories.where((c) => c.categoryCode != 'ALL').toList();
    final defaultCategory = categories
        .where((c) => c.categoryName?.toLowerCase() == 'default')
        .firstOrNull;
    if (defaultCategory != null) {
      _selectedCategory = defaultCategory;
    }
  }

  void _autoSelectDefaultManufacturer() {
    final manufactureController = Provider.of<ManufactureController>(
      context,
      listen: false,
    );
    final manufacturers = manufactureController.getAllManufacture;
    // Auto-select manufacturer with name "Default"
    final defaultManufacturer = manufacturers
        .where((m) => m.name?.toLowerCase() == 'default')
        .firstOrNull;
    if (defaultManufacturer != null && _selectedManufacturer == null) {
      setState(() {
        _selectedManufacturer = defaultManufacturer;
      });
    }
  }

  void _pickImage() {
    final addItemController = context.read<AddItemController>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                AppText(
                  text: 'Select Image Source',
                  style: appTextStyle(
                    16,
                    FontWeight.w600,
                    AppColors.primaryTextColor,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  title: AppText(
                    text: 'Gallery',
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  subtitle: AppText(
                    text: 'Choose from gallery',
                    style: appTextStyle(
                      12,
                      FontWeight.w400,
                      AppColors.hintTextColor,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      final XFile? pickedFile = await _imagePicker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1024,
                        maxHeight: 1024,
                        imageQuality: 85,
                      );
                      if (pickedFile != null) {
                        setState(() {
                          _selectedImage = File(pickedFile.path);
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Failed to pick image: ${e.toString()}',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.green,
                    ),
                  ),
                  title: AppText(
                    text: 'Camera',
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                  subtitle: AppText(
                    text: 'Take a photo',
                    style: appTextStyle(
                      12,
                      FontWeight.w400,
                      AppColors.hintTextColor,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      final XFile? pickedFile = await _imagePicker.pickImage(
                        source: ImageSource.camera,
                        maxWidth: 1024,
                        maxHeight: 1024,
                        imageQuality: 85,
                      );
                      if (pickedFile != null) {
                        setState(() {
                          _selectedImage = File(pickedFile.path);
                        });
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Failed to capture image: ${e.toString()}',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  // Quick add category dialog
  void _showQuickAddCategoryDialog() {
    final categoryNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.whiteColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: AppText(
            text: 'Quick Add Category',
            style: appTextStyle(
              16,
              FontWeight.w600,
              AppColors.primaryTextColor,
            ),
          ),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: TextFormField(
              controller: categoryNameController,
              autofocus: true,
              cursorColor: AppColors.primaryBlueColor,
              decoration: InputDecoration(
                labelText: 'Category Name',
                labelStyle: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryBlueColor,
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: 'Enter category name',
                hintStyle: appTextStyle(
                  12,
                  FontWeight.w500,
                  AppColors.hintTextColor,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.borderColor,
                    width: 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.primaryBlueColor,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              style: appTextStyle(
                14,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Category name is required';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: AppText(
                text: 'Cancel',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryBlueColor,
                ),
              ),
            ),
            Consumer<CategoryController>(
              builder: (context, categoryProvider, child) {
                return ElevatedButton(
                  onPressed: categoryProvider.isLoading
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          await categoryProvider.addCategory(
                            context: context,
                            categoryName: categoryNameController.text.trim(),
                          );

                          if (categoryProvider.errorMessage == null) {
                            NotifySnackBar.show(
                              'Category added successfully',
                              SnackBarType.Success,
                            );
                            Navigator.pop(dialogContext);
                            // Reload categories and auto-select the new one
                            final categories =
                                await Provider.of<ItemsController>(
                                  context,
                                  listen: false,
                                ).getCategories(context: context, forceRefresh: true);
                            setState(() {
                              _categories = categories.where((c) => c.categoryCode != 'ALL').toList();
                              // Select the newly added category (last one)
                              final newCategory = categories
                                  .where(
                                    (c) =>
                                        c.categoryName?.toLowerCase() ==
                                        categoryNameController.text
                                            .trim()
                                            .toLowerCase(),
                                  )
                                  .firstOrNull;
                              if (newCategory != null) {
                                _selectedCategory = newCategory;
                              }
                            });
                          } else {
                            Navigator.pop(dialogContext);
                            NotifySnackBar.show(
                              categoryProvider.errorMessage!,
                              SnackBarType.Fail,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                  ),
                  child: categoryProvider.isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : AppText(
                          text: 'Add',
                          style: appTextStyle(
                            14,
                            FontWeight.w600,
                            Colors.white,
                          ),
                        ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _submitForm() async {
    // Explicit snackbar validations for clear user feedback
    if (_itemNameController.text.trim().isEmpty) {
      NotifySnackBar.show('Please enter item name');
      return;
    }

    if (_selectedCategory == null) {
      NotifySnackBar.show('Please select category');
      return;
    }

    if (_selectedVariantType != 2) {
      final salesRate =
          double.tryParse(_salesRateController.text.trim()) ?? 0;
      if (salesRate <= 0) {
        NotifySnackBar.show('Please enter a sale Rate value greater than 0');
        return;
      }
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedBranchIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select at least one branch')),
      );
      return;
    }

    // Validate variants if hasVariants is enabled
    if (_hasVariants && _variantControllers.isNotEmpty) {
      for (int i = 0; i < _variantControllers.length; i++) {
        final variant = _variantControllers[i];
        final name = variant['name']?.text.trim() ?? '';

        if (name.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Variant ${i + 1}: Please enter variant name'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // For Feature variant (type 2), validate saleRate and mrp
        if (_selectedVariantType == 2) {
          final saleRate =
              double.tryParse(variant['saleRate']?.text ?? '0') ?? 0;
          final mrp = double.tryParse(variant['mrp']?.text ?? '0') ?? 0;

          if (saleRate <= 0 || mrp <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Variant ${i + 1}: Sale Rate and MRP must be greater than 0',
                ),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }
        }

        // For Qty variant (type 1), validate multiplier
        if (_selectedVariantType == 1) {
          final multiplier =
              double.tryParse(variant['multiplier']?.text ?? '0') ?? 0;

          if (multiplier <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Variant ${i + 1}: Multiplier must be greater than 0',
                ),
                backgroundColor: Colors.red,
              ),
            );
            return;
          }
        }
      }
    }

    setState(() {
      _isLoading = true;
    });

    // Collect regional names from controllers in the order of selected branch IDs
    final List<String> regionalNames = _selectedBranchIds
        .map(
          (branchId) => _regionalNameControllers[branchId]?.text.trim() ?? '',
        )
        .toList();

    final request = AddItemsRequestModel(
      itemName: _itemNameController.text.trim(),
      barcode: _barcodeController.text.trim(),
      hsnCode: _hsnCodeController.text.trim(),
      sacCode: _sacCodeController.text.trim(),
      regionalNames: regionalNames,
      categoryId: _selectedCategory!.id,
      manufacturerId: _selectedManufacturer?.id,
      itemClass: _selectedItemClass,
      // For Feature variant (type 2): parent-level rates/stock are 0
      purchaseRate: _selectedVariantType == 2
          ? 0
          : (double.tryParse(_purchaseRateController.text) ?? 0),
      salesRate: _selectedVariantType == 2
          ? 0
          : (double.tryParse(_salesRateController.text) ?? 0),
      mrp: _selectedVariantType == 2
          ? 0
          : (double.tryParse(_mrpController.text) ?? 0),
      stock: _selectedVariantType == 2
          ? 0
          : (double.tryParse(_stockController.text) ?? 0),
      tax: _selectedTax,
      salesInclusive: _salesInclusive,
      purchaseInclusive: _purchaseInclusive,
      unit: _selectedUnit?.value,
      netWeight: double.tryParse(_netWeightController.text),
      rack: _rackController.text.trim(),
      isActive: _isActive,
      branchIds: _selectedBranchIds,
      variantType: _selectedVariantType,
      // For Feature variant (type 2) and None (type 0): baseUnit is null
      baseUnit:
          _selectedVariantType == 1 &&
              _baseUnitController.text.trim().isNotEmpty
          ? _baseUnitController.text.trim()
          : null,
      hasVariants: _hasVariants,
        serialNumberAvailable: _selectedVariantType == 1 ? false : _serialNumberAvailable,
        serialNumbers: null,
      variants: _hasVariants && _variantControllers.isNotEmpty
          ? _variantControllers.asMap().entries.map((entry) {
              final index = entry.key;
              final controllers = entry.value;
              final multiplier =
                  double.tryParse(controllers['multiplier']?.text ?? '0') ?? 0;
              final variantPrice =
                  double.tryParse(controllers['price']?.text ?? '0') ?? 0;
              final basePurchaseRate =
                  double.tryParse(_purchaseRateController.text) ?? 0;
              final baseMrp = double.tryParse(_mrpController.text) ?? 0;
              return ItemVariant(
                name: controllers['name']?.text.trim(),
                multiplier: multiplier,
                price: _selectedVariantType == 2
                    ? double.tryParse(controllers['price']?.text ?? '0')
                    : variantPrice,
                mrp: _selectedVariantType == 2
                    ? double.tryParse(controllers['mrp']?.text ?? '0')
                    : double.tryParse(controllers['mrp']?.text ?? '0') ?? (baseMrp * multiplier),
                saleRate: _selectedVariantType == 2
                    ? double.tryParse(controllers['saleRate']?.text ?? '0')
                    : variantPrice,
                purchaseRate: _selectedVariantType == 2
                    ? double.tryParse(controllers['purchaseRate']?.text ?? '0')
                    : (basePurchaseRate * multiplier),
                tax: _selectedVariantType == 2
                    ? double.tryParse(controllers['tax']?.text ?? '0')
                    : _selectedTax,
                stock: double.tryParse(controllers['stock']?.text ?? '0') ?? 0,
                barcode: controllers['barcode']?.text.trim(),
                sortOrder: index + 1,
                rentalRate: _alsoRental
                    ? (double.tryParse(controllers['rentalRate']?.text ?? '0') ?? 0)
                    : null,
              );
            }).toList()
          : null,
      alsoRental: _alsoRental,
      rentalRate: _alsoRental && _selectedVariantType == 0
          ? (double.tryParse(_rentalRateController.text) ?? 0)
          : null,
    );

    final controller = Provider.of<ItemsController>(context, listen: false);
    final success = await controller.addItem(
      context: context,
      items: request,
      imageFile: _selectedImage,
    );

    if (success) {
      _resetForm();
    }

    setState(() {
      _isLoading = false;
    });
  }

  /// Clears all fields and re-selects the initial auto-fetched defaults.
  void _resetForm() {
    // Clear text controllers
    _itemNameController.clear();
    _barcodeController.clear();
    _hsnCodeController.clear();
    _sacCodeController.clear();
    _netWeightController.clear();
    _rackController.clear();
    _purchaseRateController.text = '0';
    _salesRateController.text = '0';
    _mrpController.text = '0';
    _stockController.text = '0';
    _baseUnitController.clear();

    // Dispose and clear regional name controllers
    for (var c in _regionalNameControllers.values) {
      c.dispose();
    }
    _regionalNameControllers.clear();

    // Dispose and clear variant controllers
    for (final listener in _variantQtyListeners) {
      if (listener != null) {
        _salesRateController.removeListener(listener);
        _mrpController.removeListener(listener);
      }
    }
    _variantQtyListeners.clear();
    for (var variantMap in _variantControllers) {
      for (var c in variantMap.values) {
        c.dispose();
      }
    }
    _variantControllers.clear();

    // Reset dropdown / toggle state
    _selectedTax = 0;
    _selectedUnit = null;
    _selectedCategory = null;
    _selectedManufacturer = null;
    _selectedItemClass = 0;
    _selectedImage = null;
    _selectedBranchIds = [];
    _selectAllBranches = false;
    _salesInclusive = true;
    _purchaseInclusive = true;
    _isActive = true;
    _serialNumberAvailable = false;
    _selectedVariantType = 0;
    _hasVariants = false;
    _additionalDetailsExpanded = false;
    _barcodeImageExpanded = false;

    // Re-apply initial auto-fetched defaults
    // Auto-select first branch
    final branches = context.read<BranchController>().branches;
    if (branches.isNotEmpty) {
      _selectedBranchIds = [branches.first.id!];
    }

    // Auto-select default category
    final defaultCategory = _categories
        .where((c) => c.categoryName?.toLowerCase() == 'default')
        .firstOrNull;
    if (defaultCategory != null) {
      _selectedCategory = defaultCategory;
    }

    // Auto-select default manufacturer
    _autoSelectDefaultManufacturer();

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final height = mediaQuery.size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        backgroundColor: AppColors.whiteColor,
        centerTitle: true,
        title: "Add Item",
        showBackButton: true,
      ),
      body: _isInitialLoading
          ? SizedBox.shrink()
          : SingleChildScrollView(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: width * 0.05,
                    vertical: height * 0.02,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ─── BASIC INFO (Always visible) ───
                      _buildBranchDropdown(),
                      SizedBox(height: height * 0.018),
                      TextFormField(
                        controller: _itemNameController,
                        cursorColor: AppColors.primaryBlueColor,
                        decoration: InputDecoration(
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.borderColor,
                              width: 1,
                            ),
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Item Name',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              Text(
                                ' *',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          hintText: 'Enter Item Name',
                          hintStyle: appTextStyle(
                            12,
                            FontWeight.w500,
                            AppColors.hintTextColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: AppColors.primaryBlueColor,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        style: appTextStyle(
                          15,
                          FontWeight.w500,
                          AppColors.primaryTextColor,
                        ),
                        validator: (value) => null,
                      ),
                      SizedBox(height: height * 0.018),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child:
                                DropdownButtonFormField<
                                  PosCategory
                                >(
                                  value: _selectedCategory,
                                  dropdownColor: AppColors.whiteColor,
                                  items: _categories
                                      .map(
                                        (category) =>
                                            DropdownMenuItem<
                                              PosCategory
                                            >(
                                              value: category,
                                              child: AppText(
                                                text:
                                                    category.categoryName ??
                                                    'Unknown',
                                                style: appTextStyle(
                                                  14,
                                                  FontWeight.w500,
                                                  AppColors.primaryTextColor,
                                                ),
                                              ),
                                            ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCategory = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: AppColors.borderColor,
                                        width: 1,
                                      ),
                                    ),
                                    labelText: 'Category',
                                    labelStyle: appTextStyle(
                                      13,
                                      FontWeight.w500,
                                      AppColors.primaryBlueColor,
                                    ),
                                    hintText: "Select Category",
                                    floatingLabelBehavior:
                                        FloatingLabelBehavior.always,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: AppColors.primaryBlueColor,
                                        width: 2,
                                      ),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                          ),
                          SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showQuickAddCategoryDialog,
                            child: Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor.withOpacity(
                                  0.1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppColors.primaryBlueColor,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.add_shopping_cart_rounded,
                                color: AppColors.primaryBlueColor,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // ─── PRICING & STOCK (Always visible) ───
                      SizedBox(height: height * 0.025),
                      // Variant Type Dropdown
                      _buildVariantTypeDropdown(),
                      SizedBox(height: height * 0.018),
                      // Also Rental Toggle
                      if (!_isKotModule) ...[
                        _buildAlsoRentalSwitch(),
                        SizedBox(height: height * 0.018),
                      ],
                      // When variant type is Qty: show Base Unit, Purchase/Sales/MRP, Has Variants
                      if (_selectedVariantType == 1) ...[
                        // Base Unit
                        _buildOptionalTextField(
                          'Base Unit',
                          _baseUnitController,
                          'Enter Base Unit',
                        ),
                        SizedBox(height: height * 0.018),
                        _numberField(
                          'Purchase Rate',
                          _purchaseRateController,
                          isRequired: false,
                        ),
                        SizedBox(height: height * 0.018),
                        _numberField('Sales Rate', _salesRateController),
                        SizedBox(height: height * 0.018),
                        _numberField('MRP', _mrpController, isRequired: false),
                        SizedBox(height: height * 0.018),
                        _buildHasVariantsSwitch(),
                        // Variants List (only shown when hasVariants is true)
                        if (_hasVariants) ...[
                          SizedBox(height: height * 0.018),
                          _buildVariantsList(),
                        ],
                        SizedBox(height: height * 0.018),
                        _numberField(
                          'Stock',
                          _stockController,
                          isRequired: false,
                        ),
                      ] else if (_selectedVariantType == 2) ...[
                        // Feature: Base Unit + Has Variants (no Purchase/Sales/MRP - those are per variant)
                        _buildOptionalTextField(
                          'Base Unit',
                          _baseUnitController,
                          'Enter Base Unit',
                        ),
                        SizedBox(height: height * 0.018),
                        _buildHasVariantsSwitch(),
                        // Variants List (only shown when hasVariants is true)
                        if (_hasVariants) ...[
                          SizedBox(height: height * 0.018),
                          _buildVariantsList(),
                        ],
                      ] else ...[
                        _numberField(
                          'Purchase Rate',
                          _purchaseRateController,
                          isRequired: false,
                        ),
                        SizedBox(height: height * 0.018),
                        _numberField('Sales Rate', _salesRateController),
                        SizedBox(height: height * 0.018),
                        _numberField('MRP', _mrpController, isRequired: false),
                        SizedBox(height: height * 0.018),
                        if (_alsoRental) ...[
                          _numberField('Rental Rate', _rentalRateController, isRequired: false),
                          SizedBox(height: height * 0.018),
                        ],
                        _numberField(
                          'Stock',
                          _stockController,
                          isRequired: false,
                        ),
                      ],
                      SizedBox(height: height * 0.018),
                      _buildTaxDropdown(),
                      SizedBox(height: height * 0.018),

                      // Sales Inclusive / Purchase Inclusive Switches
                      AppText(
                        text: 'GST Inclusion Type',
                        style: appTextStyle(
                          13,
                          FontWeight.w500,
                          AppColors.primaryBlueColor,
                        ),
                      ),
                      _buildInclusiveSwitches(),

                      // ─── STATUS TOGGLE ───
                      SizedBox(height: height * 0.01),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.borderColor,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _isActive
                                      ? Icons.check_circle_outline
                                      : Icons.cancel_outlined,
                                  color: _isActive ? Colors.green : Colors.red,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                AppText(
                                  text: 'Status',
                                  style: appTextStyle(
                                    13,
                                    FontWeight.w600,
                                    AppColors.primaryTextColor,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isActive
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.red.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: AppText(
                                    text: _isActive ? 'Active' : 'Inactive',
                                    style: appTextStyle(
                                      11,
                                      FontWeight.w600,
                                      _isActive
                                          ? Colors.green[700]!
                                          : Colors.red[700]!,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _isActive,
                              activeColor: Colors.green,
                              onChanged: (value) {
                                setState(() {
                                  _isActive = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_selectedVariantType != 1 && !_isKotModule) ...[                        
                      SizedBox(height: height * 0.01),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.borderColor,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _serialNumberAvailable
                                      ? Icons.toggle_on_outlined
                                      : Icons.toggle_off_outlined,
                                  color: _serialNumberAvailable
                                      ? Colors.green
                                      : Colors.grey,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                AppText(
                                  text: 'Serial Number',
                                  style: appTextStyle(
                                    13,
                                    FontWeight.w600,
                                    AppColors.primaryTextColor,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _serialNumberAvailable
                                        ? Colors.green.withOpacity(0.1)
                                        : Colors.grey.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: AppText(
                                    text: _serialNumberAvailable ? 'ON' : 'OFF',
                                    style: appTextStyle(
                                      11,
                                      FontWeight.w600,
                                      _serialNumberAvailable
                                          ? Colors.green[700]!
                                          : Colors.grey[700]!,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _serialNumberAvailable,
                              activeColor: Colors.green,
                              onChanged: (value) {
                                setState(() {
                                  _serialNumberAvailable = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      ], // end if (_selectedVariantType != 1)
                      // ─── ADDITIONAL DETAILS (Collapsed by default) ───
                      SizedBox(height: height * 0.02),
                      _buildSectionHeader(
                        title: 'Additional Details',
                        icon: Icons.tune_rounded,
                        isExpanded: _additionalDetailsExpanded,
                        subtitle: 'Item class, manufacturer, HSN, unit, etc.',
                        onTap: () {
                          setState(() {
                            _additionalDetailsExpanded =
                                !_additionalDetailsExpanded;
                          });
                        },
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Column(
                            children: [
                              // Item Class Dropdown
                              _buildItemClassDropdown(),
                              SizedBox(height: height * 0.018),
                              // Manufacturer Dropdown
                              _buildManufacturerDropdown(),
                              SizedBox(height: height * 0.018),
                              // HSN Code
                              _buildOptionalTextField(
                                'HSN Code',
                                _hsnCodeController,
                                'Enter HSN Code',
                                validator: (value) {
                                  if (value != null && value.trim().isNotEmpty) {
                                    if (value.length < 6 || value.length > 8) {
                                      return 'HSN Code must be 6-8 characters';
                                    }
                                    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                                      return 'HSN Code must contain only digits';
                                    }
                                  }
                                  return null;
                                },
                              ),
                              SizedBox(height: height * 0.018),
                              // SAC Code (only when Also Rental is enabled)
                              if (_alsoRental) ...[
                                _buildOptionalTextField(
                                  'SAC Code',
                                  _sacCodeController,
                                  'Enter SAC Code',
                                ),
                                SizedBox(height: height * 0.018),
                              ],
                              // Regional Names (Dynamic based on selected branches)
                              _buildRegionalNameFields(),
                              SizedBox(height: height * 0.018),
                              // Unit Dropdown
                              _buildUnitDropdown(),
                              SizedBox(height: height * 0.018),
                              // Net Weight
                              _buildOptionalNumberField(
                                'Net Weight',
                                _netWeightController,
                                'Enter Net Weight',
                              ),
                              SizedBox(height: height * 0.018),
                              // Rack
                              _buildOptionalTextField(
                                'Rack',
                                _rackController,
                                'Enter Rack Location',
                              ),
                            ],
                          ),
                        ),
                        crossFadeState: _additionalDetailsExpanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 250),
                      ),

                      // ─── BARCODE & IMAGE (Collapsed by default) ───
                      SizedBox(height: height * 0.015),
                      _buildSectionHeader(
                        title: 'Barcode & Image',
                        icon: Icons.qr_code_rounded,
                        isExpanded: _barcodeImageExpanded,
                        subtitle: 'Add barcode and product image',
                        onTap: () {
                          setState(() {
                            _barcodeImageExpanded = !_barcodeImageExpanded;
                          });
                        },
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: _barcodeController,
                                cursorColor: AppColors.primaryBlueColor,
                                decoration: InputDecoration(
                                  labelText: 'Barcode',
                                  floatingLabelBehavior:
                                      FloatingLabelBehavior.always,
                                  labelStyle: appTextStyle(
                                    13,
                                    FontWeight.w500,
                                    AppColors.primaryBlueColor,
                                  ),
                                  hintText: 'Enter Barcode (Optional)',
                                  hintStyle: appTextStyle(
                                    12,
                                    FontWeight.w500,
                                    AppColors.hintTextColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: AppColors.borderColor,
                                      width: 1,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: AppColors.primaryBlueColor,
                                      width: 2,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                              SizedBox(height: height * 0.018),
                              // Image picker section
                              AppText(
                                text: 'Item Image (Optional)',
                                style: appTextStyle(
                                  13,
                                  FontWeight.w500,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              SizedBox(height: height * 0.01),
                              GestureDetector(
                                onTap: _pickImage,
                                child: Container(
                                  height: height * 0.15,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: AppColors.borderColor,
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    color: Colors.white,
                                  ),
                                  child: _selectedImage != null
                                      ? Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.file(
                                                _selectedImage!,
                                                width: double.infinity,
                                                height: double.infinity,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              top: 8,
                                              right: 8,
                                              child: GestureDetector(
                                                onTap: _removeImage,
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.close,
                                                    color: Colors.white,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons
                                                  .add_photo_alternate_outlined,
                                              size: 48,
                                              color: AppColors.primaryBlueColor
                                                  .withOpacity(0.5),
                                            ),
                                            SizedBox(height: height * 0.01),
                                            AppText(
                                              text: 'Tap to add image',
                                              style: appTextStyle(
                                                14,
                                                FontWeight.w500,
                                                AppColors.hintTextColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        crossFadeState: _barcodeImageExpanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        duration: const Duration(milliseconds: 250),
                      ),

                      // ─── SUBMIT BUTTONS ───
                      SizedBox(height: height * 0.03),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppColors.primaryBlueColor,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: AppText(
                                text: 'Cancel',
                                style: appTextStyle(
                                  16,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: width * 0.04),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryBlueColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: _isLoading
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : AppText(
                                      text: 'Add Item',
                                      style: appTextStyle(
                                        16,
                                        FontWeight.w600,
                                        Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.01),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    bool isRequired = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      cursorColor: AppColors.primaryBlueColor,
      onTap: () {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      },
      validator: (value) => null,
      decoration: InputDecoration(
        label: isRequired
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                  Text(' *', style: TextStyle(color: Colors.red, fontSize: 13)),
                ],
              )
            : null,
        labelText: isRequired ? null : label,
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        suffixIcon: SizedBox(
          width: 36,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: () => _incrementValue(controller),
                child: Icon(
                  Icons.arrow_drop_up,
                  color: AppColors.primaryBlueColor,
                  size: 22,
                ),
              ),
              InkWell(
                onTap: () => _decrementValue(controller),
                child: Icon(
                  Icons.arrow_drop_down,
                  color: AppColors.primaryBlueColor,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaxDropdown() {
    return DropdownButtonFormField<double>(
      value: _selectedTax,
      dropdownColor: AppColors.whiteColor,
      items: _taxOptions
          .map(
            (tax) => DropdownMenuItem<double>(
              value: tax,
              child: AppText(
                text: '${tax}%',
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedTax = value ?? 0;
        });
      },
      decoration: InputDecoration(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tax',
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
            ),
            Text(' *', style: TextStyle(color: Colors.red, fontSize: 13)),
          ],
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: "Select Tax",
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  //branch list dropdown
  Widget _buildBranchDropdown() {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;
        final isLoading = branchController.isLoading;

        // Show loading state
        if (isLoading) {
          return _buildTextField(
            label: 'Branch',
            hint: 'Loading branches...',
            controller: TextEditingController(),
            readOnly: true,
            isRequired: true,
            suffixIcon: Padding(
              padding: const EdgeInsets.all(12.0),
              child: SizedBox.shrink(),
            ),
            validator: (value) => null,
          );
        }

        // Show empty state
        if (branches.isEmpty) {
          return _buildTextField(
            label: 'Branch',
            hint: 'No branches available',
            controller: TextEditingController(),
            readOnly: true,
            isRequired: true,
            validator: (value) => 'No branches available',
          );
        }

        // If only 1 branch, auto-select it and hide the selector
        if (branches.length == 1) {
          if (_selectedBranchIds.isEmpty ||
              !_selectedBranchIds.contains(branches.first.id)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _selectedBranchIds = [branches.first.id!];
              });
            });
          }
          return const SizedBox.shrink();
        }

        // Show multi-select button with selected branches
        return FormField<List<int>>(
          validator: (value) {
            if (_selectedBranchIds.isEmpty) {
              return 'Please select at least one branch';
            }
            return null;
          },
          builder: (FormFieldState<List<int>> field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showBranchSelectionDialog(branches),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Branches',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          Text(
                            ' *',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              Colors.red,
                            ),
                          ),
                        ],
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: 'Select Branches',
                      hintStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: field.hasError
                              ? Colors.red
                              : Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: field.hasError
                              ? Colors.red
                              : AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                    child: _selectedBranchIds.isEmpty
                        ? Text(
                            'Select Branches',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.hintTextColor,
                            ),
                          )
                        : Text(
                            _selectedBranchIds.length == branches.length
                                ? 'All Branches'
                                : '${_selectedBranchIds.length} branch${_selectedBranchIds.length > 1 ? 'es' : ''} selected',
                            style: appTextStyle(
                              13,
                              FontWeight.w500,
                              AppColors.primaryTextColor,
                            ),
                          ),
                  ),
                ),
                if (field.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                    child: Text(
                      field.errorText ?? '',
                      style: appTextStyle(12, FontWeight.w400, Colors.red),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  // Build dynamic regional name fields based on selected branches
  Widget _buildRegionalNameFields() {
    return Consumer<BranchController>(
      builder: (context, branchController, child) {
        final branches = branchController.branches;

        // Get selected branches with regional language
        final selectedBranches = branches
            .where((branch) => _selectedBranchIds.contains(branch.id))
            .where(
              (branch) =>
                  branch.regionalLanguage != null &&
                  branch.regionalLanguage!.isNotEmpty,
            )
            .toList();

        // If no branches selected or no regional languages, show nothing
        if (selectedBranches.isEmpty) {
          return const SizedBox.shrink();
        }

        // Create controllers for new branches and remove controllers for deselected branches
        final currentBranchIds = selectedBranches.map((b) => b.id!).toSet();

        // Remove controllers for deselected branches
        _regionalNameControllers.keys
            .where((id) => !currentBranchIds.contains(id))
            .toList()
            .forEach((id) {
              _regionalNameControllers[id]?.dispose();
              _regionalNameControllers.remove(id);
            });

        // Add controllers for newly selected branches with item name as default value
        for (var branch in selectedBranches) {
          if (!_regionalNameControllers.containsKey(branch.id)) {
            _regionalNameControllers[branch.id!] = TextEditingController(
              text: _itemNameController
                  .text, // Auto-fill with item name initially
            );
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  text: 'Regional Names',
                  style: appTextStyle(
                    13,
                    FontWeight.w500,
                    AppColors.primaryBlueColor,
                  ),
                ),
                // Translate button
                GestureDetector(
                  onTap: _isTranslating || _itemNameController.text.isEmpty
                      ? null
                      : () => _translateItemName(_itemNameController.text),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _isTranslating || _itemNameController.text.isEmpty
                          ? Colors.grey.shade300
                          : AppColors.primaryBlueColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isTranslating)
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        else
                          Icon(Icons.translate, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        AppText(
                          text: _isTranslating ? 'Translating...' : 'Translate',
                          style: appTextStyle(
                            11,
                            FontWeight.w600,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            ...selectedBranches.map((branch) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: TextFormField(
                  controller: _regionalNameControllers[branch.id],
                  cursorColor: AppColors.primaryBlueColor,
                  decoration: InputDecoration(
                    labelText:
                        '${branch.branchName} (${branch.regionalLanguage})',
                    labelStyle: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    hintText:
                        'Enter regional name in ${branch.regionalLanguage}',
                    hintStyle: appTextStyle(
                      12,
                      FontWeight.w500,
                      AppColors.hintTextColor,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: AppColors.borderColor,
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: AppColors.primaryBlueColor,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        Icons.list_alt,
                        color: AppColors.primaryBlueColor,
                        size: 20,
                      ),
                      tooltip: 'Show suggestions',
                      onPressed: () => _showSuggestionsDialog(
                        branch.id!,
                        branch.regionalLanguage ?? '',
                        _regionalNameControllers[branch.id]!,
                      ),
                    ),
                  ),
                  style: appTextStyle(
                    15,
                    FontWeight.w500,
                    AppColors.primaryTextColor,
                  ),
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  //text field builder for branch dropdown loading and empty state
  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    bool readOnly = false,
    bool isRequired = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    int? maxLength,
  }) {
    List<TextInputFormatter>? inputFormatters;

    if (keyboardType == TextInputType.number) {
      inputFormatters = [FilteringTextInputFormatter.digitsOnly];
    }

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      readOnly: readOnly,
      validator: validator,
      cursorColor: AppColors.primaryBlueColor,
      onTap: () {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      },
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      decoration: InputDecoration(
        label: isRequired
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                  Text(
                    ' *',
                    style: appTextStyle(13, FontWeight.w500, Colors.red),
                  ),
                ],
              )
            : null,
        labelText: !isRequired ? label : null,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  // Show branch selection dialog with checkboxes
  void _showBranchSelectionDialog(dynamic branches) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              backgroundColor: AppColors.whiteColor,
              title: AppText(
                text: 'Select Branches',
                style: appTextStyle(
                  16,
                  FontWeight.w700,
                  AppColors.primaryTextColor,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // All Branches checkbox
                    CheckboxListTile(
                      activeColor: AppColors.primaryBlueColor,
                      title: AppText(
                        text: 'All Branches',
                        style: appTextStyle(
                          14,
                          FontWeight.w600,
                          AppColors.primaryTextColor,
                        ),
                      ),
                      value: _selectAllBranches,
                      onChanged: (bool? value) {
                        setState(() {
                          _selectAllBranches = value ?? false;
                          if (_selectAllBranches) {
                            _selectedBranchIds = branches
                                .map<int>((b) => b.id as int)
                                .toList();
                          } else {
                            _selectedBranchIds = [];
                          }
                        });
                        this.setState(() {});
                      },
                    ),
                    Divider(color: AppColors.lightGrey),
                    // Individual branches
                    ...branches.map<Widget>((branch) {
                      return CheckboxListTile(
                        activeColor: AppColors.primaryBlueColor,
                        title: AppText(
                          text: branch.branchName ?? 'Unknown Branch',
                          style: appTextStyle(
                            14,
                            FontWeight.w500,
                            AppColors.primaryTextColor,
                          ),
                        ),
                        value: _selectedBranchIds.contains(branch.id),
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              _selectedBranchIds.add(branch.id);
                            } else {
                              _selectedBranchIds.remove(branch.id);
                            }
                            // Update "All Branches" checkbox state
                            _selectAllBranches =
                                _selectedBranchIds.length == branches.length;
                          });
                          this.setState(() {});
                        },
                      );
                    }).toList(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: AppText(
                    text: 'Done',
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      AppColors.primaryBlueColor,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Item Class Dropdown
  Widget _buildItemClassDropdown() {
    final itemClassOptions = [
      {'value': 0, 'label': 'General'},
      {'value': 1, 'label': 'Raw'},
      {'value': 2, 'label': 'Service'},
    ];

    return DropdownButtonFormField<int>(
      value: _selectedItemClass,
      dropdownColor: AppColors.whiteColor,
      items: itemClassOptions
          .map(
            (option) => DropdownMenuItem<int>(
              value: option['value'] as int,
              child: AppText(
                text: option['label'] as String,
                style: appTextStyle(
                  14,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedItemClass = value ?? 0;
        });
      },
      decoration: InputDecoration(
        labelText: 'Item Class',
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Select Item Class',
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  // Manufacturer Dropdown
  Widget _buildManufacturerDropdown() {
    return Consumer<ManufactureController>(
      builder: (context, controller, child) {
        final manufacturers = controller.getAllManufacture;
        final isLoading = controller.isLoading;

        if (isLoading) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: 'Manufacturer',
              labelStyle: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: 'Loading manufacturers...',
              hintStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.hintTextColor,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.borderColor, width: 1),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            child: AppText(
              text: 'Loading...',
              style: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
            ),
          );
        }

        return DropdownButtonFormField<GetAllManufacture>(
          value: _selectedManufacturer,
          dropdownColor: AppColors.whiteColor,
          items: manufacturers
              .map(
                (manufacturer) => DropdownMenuItem<GetAllManufacture>(
                  value: manufacturer,
                  child: AppText(
                    text: manufacturer.name ?? 'Unknown',
                    style: appTextStyle(
                      14,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedManufacturer = value;
            });
          },
          decoration: InputDecoration(
            labelText: 'Manufacturer',
            labelStyle: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryBlueColor,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: 'Select Manufacturer (Optional)',
            hintStyle: appTextStyle(
              12,
              FontWeight.w500,
              AppColors.hintTextColor,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.borderColor, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: AppColors.primaryBlueColor,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
          ),
        );
      },
    );
  }

  // Unit Dropdown
  Widget _buildUnitDropdown() {
    return DropdownButtonFormField<UnitOption>(
      value: _selectedUnit,
      dropdownColor: Colors.white,
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
      items: _unitOptions
          .map(
            (unit) => DropdownMenuItem<UnitOption>(
              value: unit,
              child: AppText(
                text: unit.displayName,
                style: appTextStyle(
                  13,
                  FontWeight.w500,
                  AppColors.primaryTextColor,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedUnit = value;
        });
      },
      decoration: InputDecoration(
        labelText: 'Select Unit',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: 'Select unit',
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        labelStyle: appTextStyle(
          14,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  // Optional Text Field
  Widget _buildOptionalTextField(
    String label,
    TextEditingController controller,
    String hint, {
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      cursorColor: AppColors.primaryBlueColor,
      validator: validator,
      onTap: () {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      },
      decoration: InputDecoration(
        labelText: label,
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      style: appTextStyle(15, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  // Optional Number Field
  Widget _buildOptionalNumberField(
    String label,
    TextEditingController controller,
    String hint,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: true),
      cursorColor: AppColors.primaryBlueColor,
      onTap: () {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      },
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      decoration: InputDecoration(
        labelText: label,
        labelStyle: appTextStyle(
          13,
          FontWeight.w500,
          AppColors.primaryBlueColor,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.hintTextColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      style: appTextStyle(15, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  // Inclusive Switches
  Widget _buildInclusiveSwitches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(
              text: 'Sales Inclusive',
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
            ),
            Transform.scale(
              scale: 0.81,
              child: Switch(
                value: _salesInclusive,
                onChanged: (value) {
                  setState(() {
                    _salesInclusive = value;
                  });
                },
                activeTrackColor: AppColors.primaryBlueColor,
                activeColor: Colors.white,
                inactiveTrackColor: const Color(0xFFE5E7EB),
                inactiveThumbColor: const Color(0xFFD1D5DB),
                trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.transparent;
                  }
                  return const Color(0xFFD1D5DB);
                }),
                trackOutlineWidth: WidgetStateProperty.all(1.5),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(
              text: 'Purchase Inclusive',
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
            ),
            Transform.scale(
              scale: 0.81,
              child: Switch(
                value: _purchaseInclusive,
                onChanged: (value) {
                  setState(() {
                    _purchaseInclusive = value;
                  });
                },
                activeTrackColor: AppColors.primaryBlueColor,
                activeColor: Colors.white,
                inactiveTrackColor: const Color(0xFFE5E7EB),
                inactiveThumbColor: const Color(0xFFD1D5DB),
                trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.transparent;
                  }
                  return const Color(0xFFD1D5DB);
                }),
                trackOutlineWidth: WidgetStateProperty.all(1.5),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Variant Type Radio Buttons
  Widget _buildVariantTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: 'Variant Type',
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
        ),
        SizedBox(height: 8),
        _buildVariantTypeRadio(
          value: 0,
          title: 'None',
          subtitle: 'Single stock on item',
        ),
        // Show Qty and Feature variants only if showVariantType is true
        if (_showVariantType) ...[
          _buildVariantTypeRadio(
            value: 1,
            title: 'Qty',
            subtitle: 'Shared parent stock',
          ),
          _buildVariantTypeRadio(
            value: 2,
            title: 'Feature',
            subtitle: 'Separate stock per variants',
          ),
        ],
      ],
    );
  }

  Widget _buildVariantTypeRadio({
    required int value,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedVariantType == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedVariantType = value;
          if (value == 0) {
            _hasVariants = false;
            for (var variantMap in _variantControllers) {
              for (var controller in variantMap.values) {
                controller.dispose();
              }
            }
            _variantControllers.clear();
          } else {
            _hasVariants = true;
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : AppColors.borderColor,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: isSelected
              ? AppColors.primaryBlueColor.withOpacity(0.05)
              : Colors.white,
        ),
        child: Row(
          children: [
            Radio<int>(
              value: value,
              groupValue: _selectedVariantType,
              onChanged: (val) {
                setState(() {
                  _selectedVariantType = val ?? 0;
                  if (val == 0) {
                    _hasVariants = false;
                    for (var variantMap in _variantControllers) {
                      for (var controller in variantMap.values) {
                        controller.dispose();
                      }
                    }
                    _variantControllers.clear();
                  } else {
                    _hasVariants = true;
                  }
                });
              },
              activeColor: AppColors.primaryBlueColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: title,
                    style: appTextStyle(
                      14,
                      FontWeight.w600,
                      isSelected
                          ? AppColors.primaryBlueColor
                          : AppColors.primaryTextColor,
                    ),
                  ),
                  AppText(
                    text: subtitle,
                    style: appTextStyle(
                      11,
                      FontWeight.w400,
                      AppColors.hintTextColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Has Variants Switch
  // Also Rental Switch
  Widget _buildAlsoRentalSwitch() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: 'Also Rental',
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
        ),
        Transform.scale(
          scale: 0.81,
          child: Switch(
            value: _alsoRental,
            onChanged: (value) {
              setState(() {
                _alsoRental = value;
              });
            },
            activeTrackColor: AppColors.primaryBlueColor,
            activeColor: Colors.white,
            inactiveTrackColor: const Color(0xFFE5E7EB),
            inactiveThumbColor: const Color(0xFFD1D5DB),
            trackOutlineColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.transparent;
              }
              return const Color(0xFFD1D5DB);
            }),
            trackOutlineWidth: WidgetStateProperty.all(1.5),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  Widget _buildHasVariantsSwitch() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          text: 'Has Variants',
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
        ),
        Transform.scale(
          scale: 0.81,
          child: Switch(
            value: _hasVariants,
            onChanged: (value) {
              setState(() {
                _hasVariants = value;
                if (!value) {
                  // Clear variants when disabled
                  for (var variantMap in _variantControllers) {
                    for (var controller in variantMap.values) {
                      controller.dispose();
                    }
                  }
                  _variantControllers.clear();
                }
              });
            },
            activeTrackColor: AppColors.primaryBlueColor,
            activeColor: Colors.white,
            inactiveTrackColor: const Color(0xFFE5E7EB),
            inactiveThumbColor: const Color(0xFFD1D5DB),
            trackOutlineColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return Colors.transparent;
              }
              return const Color(0xFFD1D5DB);
            }),
            trackOutlineWidth: WidgetStateProperty.all(1.5),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  // Variants List Widget
  Widget _buildVariantsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: 'Variants',
          style: appTextStyle(13, FontWeight.w500, AppColors.primaryBlueColor),
        ),
        SizedBox(height: 12),
        if (_variantControllers.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: AppText(
                text: 'No variants added. Click "Add Variant" to add one.',
                style: appTextStyle(
                  12,
                  FontWeight.w400,
                  AppColors.hintTextColor,
                ),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: _variantControllers.length,
            itemBuilder: (context, index) {
              return _buildVariantCard(index);
            },
          ),
        SizedBox(height: 12),
        GestureDetector(
          onTap: _addVariant,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 14, color: Colors.white),
                SizedBox(width: 4),
                AppText(
                  text: 'Add Variant',
                  style: appTextStyle(11, FontWeight.w600, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Section Header with expand/collapse
  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isExpanded
              ? AppColors.primaryBlueColor.withOpacity(0.06)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isExpanded
                ? AppColors.primaryBlueColor.withOpacity(0.3)
                : AppColors.borderColor,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isExpanded
                    ? AppColors.primaryBlueColor.withOpacity(0.12)
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: isExpanded
                    ? AppColors.primaryBlueColor
                    : AppColors.hintTextColor,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: title,
                    style: appTextStyle(
                      13,
                      FontWeight.w600,
                      isExpanded
                          ? AppColors.primaryBlueColor
                          : AppColors.primaryTextColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 2),
                    AppText(
                      text: subtitle,
                      style: appTextStyle(
                        10,
                        FontWeight.w400,
                        AppColors.hintTextColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: isExpanded
                    ? AppColors.primaryBlueColor
                    : AppColors.hintTextColor,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Variant Card with fields
  Widget _buildVariantCard(int index) {
    final controllers = _variantControllers[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderColor),
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade50,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText(
                text: 'Variant ${index + 1}',
                style: appTextStyle(
                  13,
                  FontWeight.w600,
                  AppColors.primaryTextColor,
                ),
              ),
              GestureDetector(
                onTap: () => _removeVariant(index),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, color: Colors.red, size: 18),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          // Variant Name
          TextFormField(
            controller: controllers['name'],
            cursorColor: AppColors.primaryBlueColor,
            onTap: () {
              final c = controllers['name']!;
              c.selection = TextSelection(
                baseOffset: 0,
                extentOffset: c.text.length,
              );
            },
            decoration: InputDecoration(
              labelText: 'Name',
              labelStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: 'Enter variant name',
              hintStyle: appTextStyle(
                11,
                FontWeight.w500,
                AppColors.hintTextColor,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.borderColor, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: AppColors.primaryBlueColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
          SizedBox(height: 10),
          if (_selectedVariantType == 1) ...[
            // Qty variant layout: Name → Multiplier | Price → MRP | Shared Stock → Barcode
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers['multiplier'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['multiplier']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Multiplier',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '1',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: controllers['price'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['price']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Price',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            // Row 2: MRP (auto-calculated, editable) | Shared Stock info
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers['mrp'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['mrp']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'MRP',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primaryBlueColor.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 16,
                          color: AppColors.primaryBlueColor,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(
                                text: 'Shared Stock',
                                style: appTextStyle(
                                  11,
                                  FontWeight.w600,
                                  AppColors.primaryBlueColor,
                                ),
                              ),
                              AppText(
                                text: 'Parent stock ÷ multiplier',
                                style: appTextStyle(
                                  9,
                                  FontWeight.w400,
                                  AppColors.hintTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ] else
            if (_selectedVariantType == 2) ...[
              // Feature variant layout: Multiplier | Purchase Rate → Sale Rate | MRP → Stock | Price → Barcode
              // Row 1: Multiplier | Purchase Rate
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers['multiplier'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['multiplier']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Multiplier',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '1',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: controllers['purchaseRate'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['purchaseRate']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Purchase Rate',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            // Row 2: Sale Rate | MRP
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers['saleRate'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['saleRate']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Sale Rate',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: controllers['mrp'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['mrp']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'MRP',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            // Row 3: Stock | Price
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controllers['stock'],
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    onTap: () {
                      final c = controllers['stock']!;
                      c.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: c.text.length,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Stock',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: controllers['price'],
                    readOnly: true,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: AppColors.primaryBlueColor,
                    decoration: InputDecoration(
                      labelText: 'Price (auto)',
                      labelStyle: appTextStyle(
                        12,
                        FontWeight.w500,
                        AppColors.primaryBlueColor,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: '0',
                      hintStyle: appTextStyle(
                        11,
                        FontWeight.w500,
                        AppColors.hintTextColor,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.borderColor,
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: AppColors.primaryBlueColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    style: appTextStyle(
                      13,
                      FontWeight.w500,
                      AppColors.primaryTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 10),
          // Barcode - always at bottom
          TextFormField(
            controller: controllers['barcode'],
            cursorColor: AppColors.primaryBlueColor,
            onTap: () {
              final c = controllers['barcode']!;
              c.selection = TextSelection(
                baseOffset: 0,
                extentOffset: c.text.length,
              );
            },
            decoration: InputDecoration(
              labelText: 'Barcode',
              labelStyle: appTextStyle(
                12,
                FontWeight.w500,
                AppColors.primaryBlueColor,
              ),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: 'Optional',
              hintStyle: appTextStyle(
                11,
                FontWeight.w500,
                AppColors.hintTextColor,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: AppColors.borderColor, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: AppColors.primaryBlueColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
          // Rental Rate - shown when alsoRental is enabled
          if (_alsoRental) ...[
            SizedBox(height: 10),
            TextFormField(
              controller: controllers['rentalRate'],
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              cursorColor: AppColors.primaryBlueColor,
              onTap: () {
                final c = controllers['rentalRate']!;
                c.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: c.text.length,
                );
              },
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: 'Rental Rate',
                labelStyle: appTextStyle(
                  12,
                  FontWeight.w500,
                  AppColors.primaryBlueColor,
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: '0',
                hintStyle: appTextStyle(
                  11,
                  FontWeight.w500,
                  AppColors.hintTextColor,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: AppColors.borderColor, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: AppColors.primaryBlueColor,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              style: appTextStyle(
                13,
                FontWeight.w500,
                AppColors.primaryTextColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
