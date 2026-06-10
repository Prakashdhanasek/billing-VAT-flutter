import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/utils/app_colors.dart';

class DefaultSettingsScreen extends StatefulWidget {
  const DefaultSettingsScreen({super.key});

  @override
  State<DefaultSettingsScreen> createState() => _DefaultSettingsScreenState();
}

class _DefaultSettingsScreenState extends State<DefaultSettingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  //on off switch
  bool _isSwitchOn1 = false;
  bool _isSwitchOn2 = false;
  bool _isSwitchOn3 = false;
  bool _isSwitchOn4 = false;

  // Form controllers
  final TextEditingController _codePrefixController = TextEditingController();
  final TextEditingController _nextNumberController = TextEditingController();
  final TextEditingController _defaultTaxRateController =TextEditingController();
  final TextEditingController _priceTypeController = TextEditingController();
  final TextEditingController _hsnCodeController =TextEditingController();
  final TextEditingController _minimumStockLevelController =TextEditingController();
  final TextEditingController _maximumStockLevelController =TextEditingController();





  // Dropdown selections
  String? _selectedCategory;
  String? _selectedManufacturer;
  String? _selectedUnit;


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    // Initialize with demo data
    _codePrefixController.text = 'HSN-15255';
    _nextNumberController.text = '#4552';
    _defaultTaxRateController.text = '18%';
    _priceTypeController.text = 'Tax Exclusive';
    _hsnCodeController.text = 'HSN1234';
    _minimumStockLevelController.text = '50';
    _maximumStockLevelController.text = '500';

    
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codePrefixController.dispose();
    _nextNumberController.dispose();
    _defaultTaxRateController.dispose();
    _priceTypeController.dispose();
    _hsnCodeController.dispose();
    _minimumStockLevelController.dispose();
    _maximumStockLevelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: CustomAppBar(
        centerTitle: true,
        title: 'Default Settings',
        showBackButton: true,
      ),
      bottomSheet: Container(
        height: height * 0.1,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: width * 0.05,
            vertical: height * 0.02,
          ),
          child: ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Settings saved successfully!',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: AppColors.primaryBlueColor,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.symmetric(vertical: 16),
              minimumSize: Size(double.infinity, 50),
            ),
            child: Text(
              'Save Changes',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(width * 0.04),
                decoration: BoxDecoration(
                  color: AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TabBar(
                      padding: EdgeInsets.zero,
                      labelPadding: EdgeInsets.symmetric(horizontal: 12),
                      indicatorPadding: EdgeInsets.zero,
                      tabAlignment: TabAlignment.start,
                      controller: _tabController,
                      isScrollable: true,
                      labelColor: AppColors.primaryBlueColor,
                      unselectedLabelColor: Colors.grey[600],
                      indicatorColor: AppColors.primaryBlueColor,
                      labelStyle: appTextStyle(
                        14,
                        FontWeight.w600,
                        AppColors.primaryBlueColor,
                      ),
                      unselectedLabelStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                      tabs: [
                        Tab(text: 'Printer Configuration'),
                        Tab(text: 'Tax Settings'),
                        Tab(text: 'Category & Manufacturer Defaults'),
                        Tab(text: 'HSN & Stock Settings'),
                      ],
                      dividerColor: Colors.white,
                    ),
                    SizedBox(height: height * 0.02),
                    Container(
                      height: height * 0.6, // Adjust height as needed
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          printerConfigurationTab(),
                          taxSettingsTab(),
                          categoryManufacturerDefaultsTab(),
                          hSNStockSettingsTab(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget printerConfigurationTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(
              label: 'Code Prefix ',
              hint: 'Enter Code Prefix',
              controller: _codePrefixController,
            ),
            SizedBox(height: 16),
            _buildTextField(
              label: 'Next Number ',
              hint: 'Enter Next Number ',
              controller: _nextNumberController,
              keyboardType: TextInputType.phone,
            ),
            SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Auto Generate Item Codes",
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.blackColor,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Automatically create item codes for every new item.",
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          1.2,
                          null,
                          TextOverflow.ellipsis,
                        ),
                        maxLines: 2,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.81,
                      child: Switch(
                        value: _isSwitchOn1,
                        onChanged: (value) {
                          setState(() {
                            _isSwitchOn1 = value;
                          });
                        },

                        // ON state
                        activeTrackColor: AppColors.primaryBlueColor,
                        activeColor: Colors.white,

                        // OFF state
                        inactiveTrackColor: const Color(0xFFE5E7EB),
                        inactiveThumbColor: const Color(0xFFD1D5DB),

                        //  Border color control
                        trackOutlineColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return Colors.transparent; // no border when ON
                          }
                          return AppColors.lightGrey; // OFF border color
                        }),

                        trackOutlineWidth: WidgetStateProperty.all(1.5),

                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            Divider(color: AppColors.lightGrey),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Use Barcode as Item Code",
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.blackColor,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Copy barcode to item code field",
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          1.2,
                          null,
                          TextOverflow.ellipsis,
                        ),
                        maxLines: 2,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.81,
                      child: Switch(
                        value: _isSwitchOn2,
                        onChanged: (value) {
                          setState(() {
                            _isSwitchOn2 = value;
                          });
                        },

                        // ON state
                        activeTrackColor: AppColors.primaryBlueColor,
                        activeColor: Colors.white,

                        // OFF state
                        inactiveTrackColor: const Color(0xFFE5E7EB),
                        inactiveThumbColor: const Color(0xFFD1D5DB),

                        //  Border color control
                        trackOutlineColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return Colors.transparent; // no border when ON
                          }
                          return AppColors.lightGrey; // OFF border color
                        }),

                        trackOutlineWidth: WidgetStateProperty.all(1.5),

                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget taxSettingsTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(
              label: 'Default Tax Rate ',
              hint: 'Enter Default Tax Rate ',
              controller: _defaultTaxRateController,
            ),
            SizedBox(height: 16),
            _buildTextField(
              label: 'Price Type ',
              hint: 'Enter Price Type ',
              controller: _priceTypeController,
            ),
            SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Apply Tax on MRP",
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.blackColor,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Calculate tax from MRP instead of rate.",
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          1.2,
                          null,
                          TextOverflow.ellipsis,
                        ),
                        maxLines: 2,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.81,
                      child: Switch(
                        value: _isSwitchOn3,
                        onChanged: (value) {
                          setState(() {
                            _isSwitchOn3 = value;
                          });
                        },

                        // ON state
                        activeTrackColor: AppColors.primaryBlueColor,
                        activeColor: Colors.white,

                        // OFF state
                        inactiveTrackColor: const Color(0xFFE5E7EB),
                        inactiveThumbColor: const Color(0xFFD1D5DB),

                        //  Border color control
                        trackOutlineColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return Colors.transparent; // no border when ON
                          }
                          return AppColors.lightGrey; // OFF border color
                        }),

                        trackOutlineWidth: WidgetStateProperty.all(1.5),

                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget categoryManufacturerDefaultsTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDropdownField(
              label: 'Default Category',
              hint: 'Select  Category',
              value: _selectedCategory,
              items: [
                'Electronics',
                'Food',
                'Beauty products',
                'Clothing',
                'Stationery',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
            ),
            SizedBox(height: 16),
           _buildDropdownField(
              label: 'Default Manufacturer',
              hint: 'Select  Manufacturer',
              value: _selectedManufacturer,
              items: [
                'Smart Tech',
                'Best Foods',
                'Joyful toys',
                'AB Clothing',
                'Safa Stationery',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedManufacturer = value;
                });
              },
            ),
            SizedBox(height: 16),
            _buildDropdownField(
              label: 'Default Unit',
              hint: 'Select  Unit',
              value: _selectedUnit,
              items: [
                'Pieces (Pcs)',
                'Kilograms (Kg)',
                'Liters (L)',
                'Boxes (Box)',
                'Meters (Mtr)',
               
              ],
              onChanged: (value) {
                setState(() {
                  _selectedUnit = value;
                });
              },
            ),
           
          ],
        ),
      ),
    );
  }

  Widget hSNStockSettingsTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(
              label: 'Default HSN Code',
              hint: 'Enter HSN Code',
              controller: _hsnCodeController,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 16),
            _buildTextField(
              label: 'Minimum Stock Level ',
              hint: 'Enter Minimum Stock Level ',
              controller: _minimumStockLevelController,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 16),
            _buildTextField(
              label: 'Maximum Stock Level ',
              hint: 'Enter Maximum Stock Level ',
              controller: _maximumStockLevelController,
              keyboardType: TextInputType.number,
            ),
             SizedBox(height: 16),

               Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Allow Negative Stock",
                  style: appTextStyle(
                    14,
                    FontWeight.w500,
                    AppColors.blackColor,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Sell items even when stock is zero.",
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                          1.2,
                          null,
                          TextOverflow.ellipsis,
                        ),
                        maxLines: 2,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.81,
                      child: Switch(
                        value: _isSwitchOn4,
                        onChanged: (value) {
                          setState(() {
                            _isSwitchOn4 = value;
                          });
                        },

                        // ON state
                        activeTrackColor: AppColors.primaryBlueColor,
                        activeColor: Colors.white,

                        // OFF state
                        inactiveTrackColor: const Color(0xFFE5E7EB),
                        inactiveThumbColor: const Color(0xFFD1D5DB),

                        //  Border color control
                        trackOutlineColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (states.contains(WidgetState.selected)) {
                            return Colors.transparent; // no border when ON
                          }
                          return AppColors.lightGrey; // OFF border color
                        }),

                        trackOutlineWidth: WidgetStateProperty.all(1.5),

                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ],
            ),

          
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: maxLines > 1 ? 16 : 12,
        ),
        filled: true,
        fillColor: Colors.white,
      ),
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      dropdownColor: Colors.white,
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: AppText(
            text: item,
            style: appTextStyle(
              13,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w500, AppColors.mediumGrey),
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
}
