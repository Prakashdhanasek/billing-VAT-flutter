import 'dart:io';

import 'package:accounting_flutter/model/response_model/master_reponse_model/categories_response_model.dart';
import 'package:accounting_flutter/services/transliteration_service.dart';
import 'package:accounting_flutter/views/master_screens/manufacturer_screen/model/get_all_manufactures_model.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Unit model for dropdown
class UnitOption {
  final String displayName;
  final String value;

  const UnitOption(this.displayName, this.value);
}

class AddItemController extends ChangeNotifier {
  // Form key
  final formKey = GlobalKey<FormState>();

  // Text controllers
  final TextEditingController itemNameController = TextEditingController();
  final TextEditingController barcodeController = TextEditingController();
  final TextEditingController hsnCodeController = TextEditingController();
  final TextEditingController netWeightController = TextEditingController();
  final TextEditingController rackController = TextEditingController();
  final TextEditingController purchaseRateController = TextEditingController(text: '0');
  final TextEditingController salesRateController = TextEditingController(text: '0');
  final TextEditingController mrpController = TextEditingController(text: '0');
  final TextEditingController stockController = TextEditingController(text: '0');
  final TextEditingController baseUnitController = TextEditingController();

  // Map of branchId -> TextEditingController for regional names
  final Map<int, TextEditingController> regionalNameControllers = {};

  // Variant controllers
  List<Map<String, TextEditingController>> variantControllers = [];

  // Tax options
  final List<double> taxOptions = [0, 0.25, 3, 5, 12, 18, 28, 40];
  double _selectedTax = 0;
  double get selectedTax => _selectedTax;
  set selectedTax(double value) {
    _selectedTax = value;
    notifyListeners();
  }

  // Unit options
  final List<UnitOption> unitOptions = const [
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
  UnitOption? get selectedUnit => _selectedUnit;
  set selectedUnit(UnitOption? value) {
    _selectedUnit = value;
    notifyListeners();
  }

  // Categories
  List<CategoriesResponseModel> _categories = [];
  List<CategoriesResponseModel> get categories => _categories;
  set categories(List<CategoriesResponseModel> value) {
    _categories = value;
    notifyListeners();
  }

  CategoriesResponseModel? _selectedCategory;
  CategoriesResponseModel? get selectedCategory => _selectedCategory;
  set selectedCategory(CategoriesResponseModel? value) {
    _selectedCategory = value;
    notifyListeners();
  }

  // Manufacturer
  GetAllManufacture? _selectedManufacturer;
  GetAllManufacture? get selectedManufacturer => _selectedManufacturer;
  set selectedManufacturer(GetAllManufacture? value) {
    _selectedManufacturer = value;
    notifyListeners();
  }

  // Item class: 0-General, 1-Raw, 2-Service
  int _selectedItemClass = 0;
  int get selectedItemClass => _selectedItemClass;
  set selectedItemClass(int value) {
    _selectedItemClass = value;
    notifyListeners();
  }

  // Loading states
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  set isLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  bool _isInitialLoading = true;
  bool get isInitialLoading => _isInitialLoading;
  set isInitialLoading(bool value) {
    _isInitialLoading = value;
    notifyListeners();
  }

  // Image
  File? _selectedImage;
  File? get selectedImage => _selectedImage;
  set selectedImage(File? value) {
    _selectedImage = value;
    notifyListeners();
  }

  final ImagePicker imagePicker = ImagePicker();

  // Branch selection
  List<int> _selectedBranchIds = [];
  List<int> get selectedBranchIds => _selectedBranchIds;
  set selectedBranchIds(List<int> value) {
    _selectedBranchIds = value;
    notifyListeners();
  }

  bool _selectAllBranches = false;
  bool get selectAllBranches => _selectAllBranches;
  set selectAllBranches(bool value) {
    _selectAllBranches = value;
    notifyListeners();
  }

  // Inclusive flags
  bool _salesInclusive = true;
  bool get salesInclusive => _salesInclusive;
  set salesInclusive(bool value) {
    _salesInclusive = value;
    notifyListeners();
  }

  bool _purchaseInclusive = true;
  bool get purchaseInclusive => _purchaseInclusive;
  set purchaseInclusive(bool value) {
    _purchaseInclusive = value;
    notifyListeners();
  }

  // Variant related state
  int _selectedVariantType = 0; // 0-none, 1-qty, 2-feature
  int get selectedVariantType => _selectedVariantType;
  set selectedVariantType(int value) {
    _selectedVariantType = value;
    // Reset hasVariants when None is selected, auto-enable for Qty/Feature
    if (value == 0) {
      _hasVariants = false;
      // Clear variants
      for (var variantMap in variantControllers) {
        for (var controller in variantMap.values) {
          controller.dispose();
        }
      }
      variantControllers.clear();
    } else {
      // Auto-enable hasVariants for Qty or Feature
      _hasVariants = true;
    }
    notifyListeners();
  }

  bool _hasVariants = false;
  bool get hasVariants => _hasVariants;
  set hasVariants(bool value) {
    _hasVariants = value;
    if (!value) {
      // Clear variants when disabled
      for (var variantMap in variantControllers) {
        for (var controller in variantMap.values) {
          controller.dispose();
        }
      }
      variantControllers.clear();
    }
    notifyListeners();
  }

  // Transliteration
  final TransliterationService transliterationService = TransliterationService();
  bool _isTranslating = false;
  bool get isTranslating => _isTranslating;

  // Show variant type from General Settings
  bool _showVariantType = false;
  bool get showVariantType => _showVariantType;
  set showVariantType(bool value) {
    _showVariantType = value;
    notifyListeners();
  }

  void resetData() {
    _selectedTax = 0;
    _selectedUnit = null;
    _categories = [];
    _selectedCategory = null;
    _selectedManufacturer = null;
    _selectedItemClass = 0;
    _isLoading = false;
    _isInitialLoading = true;
    _selectedImage = null;
    _selectedBranchIds = [];
    _selectAllBranches = false;
    _salesInclusive = true;
    _purchaseInclusive = true;
    _selectedVariantType = 0;
    _hasVariants = false;
    _isTranslating = false;
    _showVariantType = false;
    notifyListeners();
  }

  // Add a new variant
  void addVariant(BuildContext context) {
    // Validate that the last variant is properly filled before adding a new one
    if (variantControllers.isNotEmpty) {
      final lastVariant = variantControllers.last;
      final name = lastVariant['name']?.text.trim() ?? '';

      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill in the variant name before adding another'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // For Feature variant (type 2), also check saleRate and mrp
      if (_selectedVariantType == 2) {
        final saleRate = double.tryParse(lastVariant['saleRate']?.text ?? '0') ?? 0;
        final mrp = double.tryParse(lastVariant['mrp']?.text ?? '0') ?? 0;

        if (saleRate <= 0 || mrp <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please fill in Sale Rate and MRP before adding another variant'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      // For Qty variant (type 1), check multiplier
      if (_selectedVariantType == 1) {
        final multiplier = double.tryParse(lastVariant['multiplier']?.text ?? '0') ?? 0;

        if (multiplier <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please fill in a valid multiplier before adding another variant'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
    }

    final multiplierController = TextEditingController(text: '1');
    final priceController = TextEditingController(
      text: _selectedVariantType == 2 ? '0' : salesRateController.text,
    );
    final saleRateController = TextEditingController(text: '0');

    if (_selectedVariantType == 1) {
      // Qty type: price = parent salesRate * multiplier
      multiplierController.addListener(() {
        _calculateVariantPrice(multiplierController, priceController);
      });
    } else if (_selectedVariantType == 2) {
      // Feature type: price = multiplier * variant saleRate
      void calcFeaturePrice() {
        final multiplier = double.tryParse(multiplierController.text) ?? 0;
        final saleRate = double.tryParse(saleRateController.text) ?? 0;
        priceController.text = (multiplier * saleRate).toStringAsFixed(2);
      }

      multiplierController.addListener(calcFeaturePrice);
      saleRateController.addListener(calcFeaturePrice);
    }

    variantControllers.add({
      'name': TextEditingController(),
      'multiplier': multiplierController,
      'price': priceController,
      'mrp': TextEditingController(text: '0'),
      'saleRate': saleRateController,
      'purchaseRate': TextEditingController(text: '0'),
      'tax': TextEditingController(text: _selectedTax.toString()),
      'stock': TextEditingController(text: '0'),
      'barcode': TextEditingController(),
    });
    notifyListeners();
  }

  // Calculate variant price based on salesRate * multiplier
  void _calculateVariantPrice(
    TextEditingController multiplierController,
    TextEditingController priceController,
  ) {
    final salesRate = double.tryParse(salesRateController.text) ?? 0;
    final multiplier = double.tryParse(multiplierController.text) ?? 0;
    final calculatedPrice = salesRate * multiplier;
    priceController.text = calculatedPrice.toStringAsFixed(2);
  }

  // Remove a variant at index
  void removeVariant(int index) {
    final variantMap = variantControllers[index];
    for (var controller in variantMap.values) {
      controller.dispose();
    }
    variantControllers.removeAt(index);
    notifyListeners();
  }

  void incrementValue(TextEditingController controller) {
    final currentValue = int.tryParse(controller.text) ?? 0;
    controller.text = (currentValue + 1).toString();
  }

  void decrementValue(TextEditingController controller) {
    final currentValue = int.tryParse(controller.text) ?? 0;
    if (currentValue > 0) {
      controller.text = (currentValue - 1).toString();
    }
  }

  // Pick image from gallery
  Future<void> pickImageFromGallery(BuildContext context) async {
    try {
      final XFile? pickedFile = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        selectedImage = File(pickedFile.path);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
      );
    }
  }

  // Pick image from camera
  Future<void> pickImageFromCamera(BuildContext context) async {
    try {
      final XFile? pickedFile = await imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        selectedImage = File(pickedFile.path);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to capture image: ${e.toString()}')),
      );
    }
  }

  // Show image source picker (gallery or camera)
  void showImageSourcePicker(BuildContext context) {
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
                Text(
                  'Select Image Source',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.photo_library_outlined, color: Colors.blue),
                  ),
                  title: const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: const Text('Choose from gallery', style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(ctx);
                    pickImageFromGallery(context);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt_outlined, color: Colors.green),
                  ),
                  title: const Text('Camera', style: TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: const Text('Take a photo', style: TextStyle(fontSize: 12)),
                  onTap: () {
                    Navigator.pop(ctx);
                    pickImageFromCamera(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void removeImage() {
    selectedImage = null;
  }

  // Transliterate item name to regional language
  Future<void> translateItemName(String itemName, List<dynamic> branches) async {
    if (itemName.isEmpty || _isTranslating) return;

    _isTranslating = true;

    for (var entry in regionalNameControllers.entries) {
      final branchId = entry.key;
      final controller = entry.value;

      // Find the branch and its regional language
      final branch = branches.firstWhere(
        (b) => b.id == branchId,
        orElse: () => branches.first,
      );

      final regionalLanguage = branch.regionalLanguage ?? '';

      if (transliterationService.isSupported(regionalLanguage)) {
        try {
          final transliteration = await transliterationService.transliterate(
            itemName,
            regionalLanguage,
          );
          controller.text = transliteration;
        } catch (e) {
          // If transliteration fails, use the original item name
          controller.text = itemName;
        }
      } else {
        // If no transliteration needed, use item name
        controller.text = itemName;
      }
    }

    _isTranslating = false;
    notifyListeners();
  }

  // Create/update regional name controllers for selected branches
  void updateRegionalNameControllers(List<int> branchIds) {
    final currentBranchIds = branchIds.toSet();

    // Remove controllers for deselected branches
    regionalNameControllers.keys
        .where((id) => !currentBranchIds.contains(id))
        .toList()
        .forEach((id) {
      regionalNameControllers[id]?.dispose();
      regionalNameControllers.remove(id);
    });

    // Add controllers for newly selected branches
    for (var branchId in branchIds) {
      if (!regionalNameControllers.containsKey(branchId)) {
        regionalNameControllers[branchId] = TextEditingController(
          text: itemNameController.text.trim(),
        );
      }
    }
    notifyListeners();
  }

  // Toggle branch selection
  void toggleBranch(int branchId) {
    if (_selectedBranchIds.contains(branchId)) {
      _selectedBranchIds.remove(branchId);
    } else {
      _selectedBranchIds.add(branchId);
    }
    notifyListeners();
  }

  // Validate form before submission
  String? validateForm() {
    if (!formKey.currentState!.validate()) {
      return 'Please fill all required fields';
    }

    if (_selectedBranchIds.isEmpty) {
      return 'Please select at least one branch';
    }

    // Validate variants if hasVariants is enabled
    if (_hasVariants && variantControllers.isNotEmpty) {
      for (int i = 0; i < variantControllers.length; i++) {
        final variant = variantControllers[i];
        final name = variant['name']?.text.trim() ?? '';

        if (name.isEmpty) {
          return 'Variant ${i + 1}: Please enter variant name';
        }

        // For Feature variant (type 2), validate saleRate and mrp
        if (_selectedVariantType == 2) {
          final saleRate = double.tryParse(variant['saleRate']?.text ?? '0') ?? 0;
          final mrp = double.tryParse(variant['mrp']?.text ?? '0') ?? 0;

          if (saleRate <= 0 || mrp <= 0) {
            return 'Variant ${i + 1}: Sale Rate and MRP must be greater than 0';
          }
        }

        // For Qty variant (type 1), validate multiplier
        if (_selectedVariantType == 1) {
          final multiplier = double.tryParse(variant['multiplier']?.text ?? '0') ?? 0;

          if (multiplier <= 0) {
            return 'Variant ${i + 1}: Multiplier must be greater than 0';
          }
        }
      }
    }

    return null;
  }

  // Reset form
  void resetForm() {
    itemNameController.clear();
    barcodeController.clear();
    hsnCodeController.clear();
    netWeightController.clear();
    rackController.clear();
    purchaseRateController.text = '0';
    salesRateController.text = '0';
    mrpController.text = '0';
    stockController.text = '0';
    baseUnitController.clear();

    for (var controller in regionalNameControllers.values) {
      controller.dispose();
    }
    regionalNameControllers.clear();

    for (var variantMap in variantControllers) {
      for (var controller in variantMap.values) {
        controller.dispose();
      }
    }
    variantControllers.clear();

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
    _selectedVariantType = 0;
    _hasVariants = false;

    notifyListeners();
  }

  @override
  void dispose() {
    itemNameController.dispose();
    barcodeController.dispose();
    hsnCodeController.dispose();
    netWeightController.dispose();
    rackController.dispose();
    purchaseRateController.dispose();
    salesRateController.dispose();
    mrpController.dispose();
    stockController.dispose();
    baseUnitController.dispose();

    for (var controller in regionalNameControllers.values) {
      controller.dispose();
    }
    regionalNameControllers.clear();

    for (var variantMap in variantControllers) {
      for (var controller in variantMap.values) {
        controller.dispose();
      }
    }
    variantControllers.clear();

    super.dispose();
  }
}
