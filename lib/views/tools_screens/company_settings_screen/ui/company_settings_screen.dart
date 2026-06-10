import 'dart:io';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/controller/company_settings_controller.dart';
import 'package:accounting_flutter/views/tools_screens/company_settings_screen/model/GetBranchDetails_model.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:accounting_flutter/views/Store_creation/model/GetRegionalLanguage_model.dart';
import 'package:accounting_flutter/services/offline_manager.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class CompanySettingScreen extends StatefulWidget {
  const CompanySettingScreen({super.key});

  @override
  State<CompanySettingScreen> createState() => _CompanySettingScreenState();
}



class _CompanySettingScreenState extends State<CompanySettingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Store Info Form controllers
  final _storeFormKey = GlobalKey<FormState>();
  final _branchFormKey = GlobalKey<FormState>();
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _gstinController = TextEditingController();

  String? _selectedBusinessType;

  // Branch controllers - will be populated dynamically
  List<Map<String, dynamic>> _branchControllers = [];

  // User module
  String? _userModuleName;

  // Logo
  File? _selectedLogo;
  String? _existingLogoUrl;
  int? _storeId;
  String? _adminId;

  final List<String> _businessTypes = [
    'Retail',
    'Wholesale',
    'Manufacturing',
    'Service',
    'Restaurant',
    'Healthcare',
    'Education',
    'Other',
  ];

  final List<String> _branchTypes = [
    'Retail',
    'Wholesale',
    'Warehouse',
    'Outlet',
    'Franchise',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      // rebuild when tab changes (to update FAB)
      if (mounted) setState(() {});
    });

    // Fetch store details on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserModule();
      _fetchStoreDetails();
      _fetchBranchDetails();
      _fetchRegionalLanguages();
    });
  }

  Future<void> _loadUserModule() async {
    final moduleName = await SecureStorage.getUserModuleName();
    setState(() {
      _userModuleName = moduleName;
    });
  }

  Future<void> _fetchRegionalLanguages() async {
    final storeController = Provider.of<StoreController>(context, listen: false);
    await storeController.fetchRegionalLanguage(context: context);
  }

  Future<void> _fetchStoreDetails() async {
    final controller = Provider.of<CompanySettingsController>(context, listen: false);
    await controller.fetchStoreDetails(context: context);

    if (controller.getStoreDetails.isNotEmpty) {
      final store = controller.getStoreDetails.first;
      setState(() {
        _storeId = store.id;
        _adminId = store.adminId;
        _storeNameController.text = store.storeName ?? '';
        _phoneController.text = store.phone ?? '';
        _emailController.text = store.email ?? '';
        _addressController.text = store.address ?? '';
        _cityController.text = store.city ?? '';
        _stateController.text = store.state ?? '';
        _gstinController.text = store.gstin ?? '';
        _selectedBusinessType = (store.businessType != null && _businessTypes.contains(store.businessType))
            ? store.businessType
            : null;
        _existingLogoUrl = store.logo;
      });
    }
  }

  Future<void> _pickLogo() async {
    final ImagePicker picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt, color: AppColors.primaryBlueColor),
                title: Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedLogo = File(image.path);
                    });
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library, color: AppColors.primaryBlueColor),
                title: Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedLogo = File(image.path);
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateStore() async {
    if (!_storeFormKey.currentState!.validate()) {
      return;
    }

    if (_storeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Store data not loaded'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final controller = Provider.of<CompanySettingsController>(context, listen: false);
    await controller.updateStore(
      context: context,
      id: _storeId!,
      storeName: _storeNameController.text,
      businessType: _selectedBusinessType ?? '',
      phone: _phoneController.text,
      email: _emailController.text,
      address: _addressController.text,
      city: _cityController.text,
      state: _stateController.text,
      gstin: _gstinController.text,
      logo: _selectedLogo,
    );

    if (controller.errorMessage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Store updated successfully!'),
          backgroundColor: AppColors.primaryBlueColor,
        ),
      );
      // Refresh store details
      _selectedLogo = null;
      await _fetchStoreDetails();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update store'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _fetchBranchDetails() async {
    final controller = Provider.of<CompanySettingsController>(context, listen: false);
    await controller.fetchBranchDetails(context: context);

    // Initialize branch controllers
    if (controller.getBranchDetails.isNotEmpty &&
        controller.getBranchDetails.first.branches != null) {
      _initializeBranchControllers(controller.getBranchDetails.first.branches!);
    }
  }

  void _initializeBranchControllers(List<Branch> branches) {
    // Dispose old controllers
    for (var branchData in _branchControllers) {
      (branchData['branchName'] as TextEditingController).dispose();
      (branchData['address'] as TextEditingController).dispose();
      (branchData['city'] as TextEditingController).dispose();
      (branchData['state'] as TextEditingController).dispose();
      (branchData['pincode'] as TextEditingController).dispose();
      (branchData['invoicePrefix'] as TextEditingController).dispose();
      (branchData['invoiceLastNumber'] as TextEditingController).dispose();
      (branchData['localSalesInvoicePrefix'] as TextEditingController).dispose();
      (branchData['localSalesInvoiceLastNumber'] as TextEditingController).dispose();
      (branchData['tableCount'] as TextEditingController).dispose();
    }

    _branchControllers = branches.map((branch) {
      return {
        'id': branch.id,
        'branchName': TextEditingController(text: branch.branchName ?? ''),
        'branchType': branch.branchType ?? 'Retail',
        'status': branch.status ?? 'Active',
        'address': TextEditingController(text: branch.address ?? ''),
        'city': TextEditingController(text: branch.city ?? ''),
        'state': TextEditingController(text: branch.state ?? ''),
        'pincode': TextEditingController(text: branch.pincode ?? ''),
        'invoicePrefix': TextEditingController(text: branch.invoicePrefix ?? ''),
        'invoiceLastNumber': TextEditingController(text: (branch.invoiceLastNumber ?? 0).toString()),
        'localSalesInvoicePrefix': TextEditingController(text: branch.localSalesInvoicePrefix ?? ''),
        'localSalesInvoiceLastNumber': TextEditingController(text: (branch.localSalesInvoiceLastNumber ?? 0).toString()),
        'tableCount': TextEditingController(text: (branch.tableCount ?? 0).toString()),
        'regionalLanguage': branch.regionalLanguage,
      };
    }).toList();

    setState(() {});
  }

  Future<void> _updateBranches() async {
    if (_branchControllers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No branches to update'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_branchFormKey.currentState!.validate()) {
      return;
    }

    final branches = _branchControllers.map((branchData) {
      return {
        'id': branchData['id'],
        'branchName': (branchData['branchName'] as TextEditingController).text,
        'branchType': branchData['branchType'],
        'status': branchData['status'],
        'address': (branchData['address'] as TextEditingController).text,
        'city': (branchData['city'] as TextEditingController).text,
        'state': (branchData['state'] as TextEditingController).text,
        'pincode': (branchData['pincode'] as TextEditingController).text,
        'invoicePrefix': (branchData['invoicePrefix'] as TextEditingController).text,
        'invoiceLastNumber': int.tryParse((branchData['invoiceLastNumber'] as TextEditingController).text) ?? 0,
        'localSalesInvoicePrefix': (branchData['localSalesInvoicePrefix'] as TextEditingController).text,
        'localSalesInvoiceLastNumber': int.tryParse((branchData['localSalesInvoiceLastNumber'] as TextEditingController).text) ?? 0,
        'tableCount': int.tryParse((branchData['tableCount'] as TextEditingController).text) ?? 0,
        'regionalLanguage': branchData['regionalLanguage'],
      };
    }).toList();

    final controller = Provider.of<CompanySettingsController>(context, listen: false);
    await controller.updateBulkBranch(
      context: context,
      branches: branches,
    );

    if (controller.errorMessage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Branches updated successfully!'),
          backgroundColor: AppColors.primaryBlueColor,
        ),
      );
      // Refresh branch details
      await _fetchBranchDetails();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update branches'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _storeNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _gstinController.dispose();
    // Dispose branch controllers
    for (var branchData in _branchControllers) {
      (branchData['branchName'] as TextEditingController).dispose();
      (branchData['address'] as TextEditingController).dispose();
      (branchData['city'] as TextEditingController).dispose();
      (branchData['state'] as TextEditingController).dispose();
      (branchData['pincode'] as TextEditingController).dispose();
      (branchData['invoicePrefix'] as TextEditingController).dispose();
      (branchData['invoiceLastNumber'] as TextEditingController).dispose();
      (branchData['localSalesInvoicePrefix'] as TextEditingController).dispose();
      (branchData['localSalesInvoiceLastNumber'] as TextEditingController).dispose();
      (branchData['tableCount'] as TextEditingController).dispose();
    }
    super.dispose();
  }

  bool _isTablet(BuildContext context) =>
      MediaQuery.of(context).size.shortestSide >= 600;

  bool _isLandscape(BuildContext context) =>
      MediaQuery.of(context).orientation == Orientation.landscape;

  // ── Extracted card widgets for responsive composition ──────────────────────

  Widget _buildLogoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickLogo,
            child: Stack(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primaryBlueColor.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _selectedLogo != null
                        ? Image.file(
                            _selectedLogo!,
                            fit: BoxFit.cover,
                            width: 100,
                            height: 100,
                          )
                        : _existingLogoUrl != null &&
                                _existingLogoUrl!.isNotEmpty
                            ? (_existingLogoUrl!.startsWith('/data/') ||
                                    _existingLogoUrl!.startsWith('/storage/') ||
                                    _existingLogoUrl!.contains('/cache/') ||
                                    _existingLogoUrl!.contains('/app_flutter/'))
                                ? Image.file(
                                    File(_existingLogoUrl!),
                                    fit: BoxFit.cover,
                                    width: 100,
                                    height: 100,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Icon(
                                      Icons.store_rounded,
                                      size: 40,
                                      color: AppColors.primaryBlueColor
                                          .withOpacity(0.5),
                                    ),
                                  )
                                : Image.network(
                                    _existingLogoUrl!.startsWith('http')
                                        ? _existingLogoUrl!
                                        : '${ApiEndpoint.baseUrl}$_existingLogoUrl',
                                    fit: BoxFit.cover,
                                    width: 100,
                                    height: 100,
                                    errorBuilder: (context, error, stackTrace) =>
                                        Icon(
                                      Icons.store_rounded,
                                      size: 40,
                                      color: AppColors.primaryBlueColor
                                          .withOpacity(0.5),
                                    ),
                                  )
                            : Icon(
                                Icons.store_rounded,
                                size: 40,
                                color:
                                    AppColors.primaryBlueColor.withOpacity(0.5),
                              ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Company Logo',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to upload or change',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoCard({required bool isTablet}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.primaryBlueColor,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Basic Information',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildTextField(
            label: 'Company Name',
            hint: 'Enter Company name',
            controller: _storeNameController,
            isRequired: true,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Company name is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _buildDropdownField(
                    label: 'Business Type',
                    hint: 'Select business type',
                    value: _selectedBusinessType,
                    items: _businessTypes,
                    onChanged: (value) =>
                        setState(() => _selectedBusinessType = value),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    label: 'GSTIN',
                    hint: 'Enter GSTIN number',
                    controller: _gstinController,
                    validator: (value) {
                      if (value != null &&
                          value.isNotEmpty &&
                          !RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}[Z]{1}[A-Z\d]{1}$')
                              .hasMatch(value.toUpperCase())) {
                        return 'Enter a valid GSTIN (e.g, 22AAAAA0000A1Z5)';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            )
          else ...[
            _buildDropdownField(
              label: 'Business Type',
              hint: 'Select business type',
              value: _selectedBusinessType,
              items: _businessTypes,
              onChanged: (value) =>
                  setState(() => _selectedBusinessType = value),
            ),
            const SizedBox(height: 16),
            _buildTextField(
              label: 'GSTIN',
              hint: 'Enter GSTIN number',
              controller: _gstinController,
              validator: (value) {
                if (value != null &&
                    value.isNotEmpty &&
                    !RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}[Z]{1}[A-Z\d]{1}$')
                        .hasMatch(value.toUpperCase())) {
                  return 'Enter a valid GSTIN (e.g, 22AAAAA0000A1Z5)';
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContactCard({required bool isTablet}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.contact_phone_rounded,
                  size: 18,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Contact Details',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: 'Phone Number',
                    hint: 'Enter phone number',
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value != null &&
                          value.isNotEmpty &&
                          value.length != 10) {
                        return 'Phone number must be 10 digits';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    label: 'Email',
                    hint: 'Enter email address',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value != null &&
                          value.isNotEmpty &&
                          !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                              .hasMatch(value)) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            )
          else ...[
            _buildTextField(
              label: 'Phone Number',
              hint: 'Enter phone number',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value != null && value.isNotEmpty && value.length != 10) {
                  return 'Phone number must be 10 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextField(
              label: 'Email',
              hint: 'Enter email address',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value != null &&
                    value.isNotEmpty &&
                    !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(value)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }

  // ── Branch grid for tablet ─────────────────────────────────────────────────
  Widget _buildBranchGrid() {
    final List<Widget> rows = [];
    for (int i = 0; i < _branchControllers.length; i += 2) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildBranchCardWithControllers(i)),
            const SizedBox(width: 16),
            if (i + 1 < _branchControllers.length)
              Expanded(child: _buildBranchCardWithControllers(i + 1))
            else
              const Expanded(child: SizedBox()),
          ],
        ),
      );
      if (i + 2 < _branchControllers.length) {
        rows.add(const SizedBox(height: 16));
      }
    }
    return Column(children: rows);
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    final bool isStoreTab = _tabController.index == 0;
    final bool isTablet = _isTablet(context);

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: CustomAppBar(
        title: 'Company Settings',
        centerTitle: true,
        showBackButton: true,
        callback: () {
          Provider.of<NavigationController>(context, listen: false).clearSubMenu();
        },
      ),
      body: Column(
        children: [
          // Tab Header with shadow
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(
              vertical: isTablet ? 16 : 12,
              horizontal: width * 0.04,
            ),
            child: Container(
              height: isTablet ? 52 : 44,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                splashFactory: NoSplash.splashFactory,
                overlayColor: WidgetStateProperty.all(Colors.transparent),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey.shade600,
                labelStyle: TextStyle(fontSize: isTablet ? 15 : 13, fontWeight: FontWeight.w600),
                unselectedLabelStyle: TextStyle(fontSize: isTablet ? 15 : 13, fontWeight: FontWeight.w500),
                indicator: BoxDecoration(
                  color: AppColors.primaryBlueColor,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlueColor.withOpacity(0.3),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                tabs: const [
                  Tab(text: "Company Info"),
                  Tab(text: "Shop Info"),
                ],
              ),
            ),
          ),
          
          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStoreInformationTab(),
                _buildBranchInformationTab(),
              ],
            ),
          ),
        ],
      ),
      
      // Bottom Save Button
      bottomNavigationBar: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 32 : 16,
          vertical: isTablet ? 16 : 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: GestureDetector(
            onTap: () {
              if (isStoreTab) {
                _updateStore();
              } else {
                _updateBranches();
              }
            },
            child: Container(
              height: isTablet ? 56 : 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryBlueColor, AppColors.primaryBlueColor.withOpacity(0.85)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlueColor.withOpacity(0.3),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save_rounded, color: Colors.white, size: isTablet ? 22 : 20),
                  SizedBox(width: 8),
                  Text(
                    isStoreTab ? 'Save Company Info' : 'Save Shop Info',
                    style: TextStyle(
                      fontSize: isTablet ? 17 : 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreInformationTab() {
    final isTablet = _isTablet(context);
    final isLandscape = _isLandscape(context);
    final padding = isTablet ? 24.0 : 16.0;

    // Tablet landscape: logo panel on left, form panels on right
    if (isTablet && isLandscape) {
      return Form(
        key: _storeFormKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left: Logo
            SizedBox(
              width: 300,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(padding),
                child: _buildLogoCard(),
              ),
            ),
            // Right: Form cards
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(0, padding, padding, padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBasicInfoCard(isTablet: true),
                    const SizedBox(height: 16),
                    _buildContactCard(isTablet: true),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Tablet portrait: logo + basic info side by side in top row
    // Mobile: stacked single column
    return Form(
      key: _storeFormKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isTablet)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: _buildLogoCard()),
                  const SizedBox(width: 16),
                  Expanded(flex: 3, child: _buildBasicInfoCard(isTablet: true)),
                ],
              )
            else ...[
              _buildLogoCard(),
              const SizedBox(height: 16),
              _buildBasicInfoCard(isTablet: false),
            ],
            const SizedBox(height: 16),
            _buildContactCard(isTablet: isTablet),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBranchInformationTab() {
    if (_branchControllers.isEmpty) {
      return Consumer<CompanySettingsController>(
        builder: (context, controller, child) {
          final branchDetails = controller.getBranchDetails;

          if (branchDetails.isEmpty || branchDetails.first.branches == null || branchDetails.first.branches!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.store_mall_directory_outlined,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No branches found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add branches from the admin panel',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            );
          }

          return Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryBlueColor,
            ),
          );
        },
      );
    }

    return Form(
      key: _branchFormKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
      padding: EdgeInsets.all(_isTablet(context) ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branch count header + Add Shop button
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.store_rounded,
                      size: 16,
                      color: AppColors.primaryBlueColor,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '${_branchControllers.length} Shop${_branchControllers.length > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlueColor,
                      ),
                    ),
                  ],
                ),
              ),
              Spacer(),
              if (!OfflineManager.isOffline)
              GestureDetector(
                onTap: _showAddShopDialog,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlueColor.withOpacity(0.3),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Add Shop',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),

          // Tablet: 2-column grid | Mobile: single column
          if (_isTablet(context))
            _buildBranchGrid()
          else
            for (int i = 0; i < _branchControllers.length; i++) ...[
              _buildBranchCardWithControllers(i),
              if (i < _branchControllers.length - 1) SizedBox(height: 16),
            ],
          SizedBox(height: 20),
        ],
      ),
    ),
    );
  }

  Widget _buildBranchCardWithControllers(int index) {
    final branchData = _branchControllers[index];
    final isActive = branchData['status'] == 'Active';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branch Header
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryBlueColor.withOpacity(0.08),
                  AppColors.primaryBlueColor.withOpacity(0.02),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.store_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shop ${index + 1}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryTextColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        (branchData['branchName'] as TextEditingController).text.isNotEmpty
                            ? (branchData['branchName'] as TextEditingController).text
                            : 'Unnamed Branch',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive ? Colors.green.shade400 : Colors.red.shade400,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive ? Colors.green : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isActive ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Branch Fields
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                _buildTextField(
                  label: 'Address',
                  hint: 'Enter address',
                  controller: branchData['address'] as TextEditingController,
                  maxLines: 2,
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'City',
                        hint: 'Enter city',
                        controller: branchData['branchName'] as TextEditingController,
                        isRequired: true,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'City is required';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'State',
                        hint: 'Enter state',
                        controller: branchData['state'] as TextEditingController,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                _buildTextField(
                  label: 'Pincode',
                  hint: 'Enter pincode',
                  controller: branchData['pincode'] as TextEditingController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value != null && value.isNotEmpty && value.length != 6) {
                      return 'Pincode must be 6 digits';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Invoice Prefix',
                        hint: 'e.g., INV',
                        controller: branchData['invoicePrefix'] as TextEditingController,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'Invoice Last Number',
                        hint: 'e.g., 0',
                        controller: branchData['invoiceLastNumber'] as TextEditingController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Local Sales Prefix',
                        hint: 'e.g., LINV',
                        controller: branchData['localSalesInvoicePrefix'] as TextEditingController,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'Local Sales Invoice No',
                        hint: 'e.g., 0',
                        controller: branchData['localSalesInvoiceLastNumber'] as TextEditingController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                if (_userModuleName == 'kitchen_order_ticket') ...[
                  SizedBox(height: 14),
                  _buildTextField(
                    label: 'Table Count',
                    hint: 'e.g., 10',
                    controller: branchData['tableCount'] as TextEditingController,
                    keyboardType: TextInputType.number,
                  ),
                ],
                SizedBox(height: 14),
                Consumer<StoreController>(
                  builder: (context, storeController, child) {
                    final languages = storeController.getAllRegionalLanguage;
                    final langItems = languages.map((lang) => lang.name ?? '').where((name) => name.isNotEmpty).toList();
                    final currentLang = branchData['regionalLanguage'];
                    if (OfflineManager.isOffline && langItems.isEmpty) {
                      return GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Regional Language selection is not available in offline mode'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        },
                        child: AbsorbPointer(
                          child: _buildDropdownField(
                            label: 'Regional Language',
                            hint: currentLang != null && currentLang.toString().isNotEmpty
                                ? currentLang.toString()
                                : 'Not available offline',
                            value: null,
                            items: [],
                            onChanged: (_) {},
                          ),
                        ),
                      );
                    }
                    return _buildDropdownField(
                      label: 'Regional Language',
                      hint: 'Select language',
                      value: (currentLang != null && currentLang.toString().isNotEmpty && langItems.contains(currentLang)) ? currentLang : null,
                      items: langItems,
                      onChanged: (value) {
                        setState(() {
                          _branchControllers[index]['regionalLanguage'] = value;
                        });
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Advanced-filter-style field decoration for the Add Shop sheet ──────────
  InputDecoration _filterFieldDecoration({
    required String label,
    required String hint,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintText: hint,
      hintStyle: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
      labelStyle: appTextStyle(12, FontWeight.w600, AppColors.primaryBlueColor),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: Colors.grey.shade400)
          : null,
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }

  Widget _filterSectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: appTextStyle(12, FontWeight.w600, AppColors.mediumGrey),
        ),
      ],
    );
  }

  void _showAddShopDialog() {
    final addShopFormKey = GlobalKey<FormState>();
    final shopCityController = TextEditingController();
    final shopAddressController = TextEditingController();
    final shopStateController = TextEditingController();
    final shopPincodeController = TextEditingController();
    final shopInvoicePrefixController = TextEditingController();
    final shopInvoiceLastNumberController = TextEditingController();
    final shopLocalSalesInvoicePrefixController = TextEditingController();
    final shopLocalSalesInvoiceLastNumberController = TextEditingController();
    final shopTableCountController = TextEditingController();
    String? selectedRegionalLanguage;
    String selectedStatus = 'Active';

    // ── Save handler shared across mobile & tablet ─────────────────────────
    Future<void> doSave(BuildContext sheetCtx, StateSetter setModalState) async {
      if (!addShopFormKey.currentState!.validate()) return;
      final controller =
          Provider.of<CompanySettingsController>(sheetCtx, listen: false);
      final success = await controller.createBranch(
        context: sheetCtx,
        storeId: _storeId ?? 0,
        adminId: _adminId ?? '',
        branchName: shopCityController.text.trim(),
        status: selectedStatus,
        address: shopAddressController.text.trim(),
        state: shopStateController.text.trim(),
        pincode: shopPincodeController.text.trim(),
        regionalLanguage: selectedRegionalLanguage ?? '',
        invoicePrefix: shopInvoicePrefixController.text.trim(),
        invoiceLastNumber:
            int.tryParse(shopInvoiceLastNumberController.text.trim()) ?? 0,
        localSalesInvoicePrefix: shopLocalSalesInvoicePrefixController.text.trim(),
        localSalesInvoiceLastNumber:
            int.tryParse(shopLocalSalesInvoiceLastNumberController.text.trim()) ?? 0,
        tableCount:
            int.tryParse(shopTableCountController.text.trim()) ?? 0,
      );
      if (success) {
        Navigator.pop(sheetCtx);
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(
            content: const Text('Shop added successfully!'),
            backgroundColor: AppColors.primaryBlueColor,
          ),
        );
        await _fetchBranchDetails();
      } else {
        ScaffoldMessenger.of(sheetCtx).showSnackBar(
          const SnackBar(
            content: Text('Failed to add shop'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    // ── Builds all form fields (used in both layouts) ──────────────────────
    Widget buildFields(
        StateSetter setModalState, List<GetRegionalLanguage> languages) {
      final langItems = languages
          .map((l) => l.name ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
      final safeSelectedLang = (selectedRegionalLanguage != null &&
              langItems.contains(selectedRegionalLanguage))
          ? selectedRegionalLanguage
          : null;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Location ────────────────────────────────────────────────────
          _filterSectionLabel('Location'),
          const SizedBox(height: 10),
          TextFormField(
            controller: shopCityController,
            style:
                appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'City is required' : null,
            decoration: _filterFieldDecoration(
              label: 'City *',
              hint: 'Enter city',
              prefixIcon: Icons.location_city_outlined,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: shopAddressController,
            maxLines: 2,
            style:
                appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
            decoration: _filterFieldDecoration(
              label: 'Address',
              hint: 'Enter full address',
              prefixIcon: Icons.place_outlined,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: shopStateController,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  decoration: _filterFieldDecoration(
                    label: 'State',
                    hint: 'Enter state',
                    prefixIcon: Icons.map_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: shopPincodeController,
                  keyboardType: TextInputType.number,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  validator: (v) {
                    if (v != null && v.isNotEmpty && v.length != 6) {
                      return 'Must be 6 digits';
                    }
                    return null;
                  },
                  decoration: _filterFieldDecoration(
                    label: 'Pincode',
                    hint: '6-digit code',
                    prefixIcon: Icons.pin_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Invoice ─────────────────────────────────────────────────────
          _filterSectionLabel('Invoice Settings'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: shopInvoicePrefixController,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  decoration: _filterFieldDecoration(
                    label: 'Invoice Prefix',
                    hint: 'e.g. INV',
                    prefixIcon: Icons.receipt_long_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: shopInvoiceLastNumberController,
                  keyboardType: TextInputType.number,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  decoration: _filterFieldDecoration(
                    label: 'Last Number',
                    hint: 'e.g. 0',
                    prefixIcon: Icons.tag_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: shopLocalSalesInvoicePrefixController,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  decoration: _filterFieldDecoration(
                    label: 'Local Sales Prefix',
                    hint: 'e.g. LINV',
                    prefixIcon: Icons.receipt_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: shopLocalSalesInvoiceLastNumberController,
                  keyboardType: TextInputType.number,
                  style: appTextStyle(
                      13, FontWeight.w500, AppColors.primaryTextColor),
                  decoration: _filterFieldDecoration(
                    label: 'Local Sales Invoice No',
                    hint: 'e.g. 0',
                    prefixIcon: Icons.tag_outlined,
                  ),
                ),
              ),
            ],
          ),
          if (_userModuleName == 'kitchen_order_ticket') ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: shopTableCountController,
              keyboardType: TextInputType.number,
              style: appTextStyle(
                  13, FontWeight.w500, AppColors.primaryTextColor),
              decoration: _filterFieldDecoration(
                label: 'Table Count',
                hint: 'e.g. 10',
                prefixIcon: Icons.table_restaurant_outlined,
              ),
            ),
          ],
          const SizedBox(height: 20),

          // ── Preferences ─────────────────────────────────────────────────
          _filterSectionLabel('Preferences'),
          const SizedBox(height: 10),
          OfflineManager.isOffline && langItems.isEmpty
              ? GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Regional Language selection is not available in offline mode'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  },
                  child: AbsorbPointer(
                    child: DropdownButtonFormField<String>(
                      value: null,
                      dropdownColor: Colors.white,
                      isExpanded: true,
                      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                      icon: Icon(Icons.keyboard_arrow_down_rounded,
                          color: Colors.grey.shade400, size: 20),
                      items: const [],
                      onChanged: null,
                      decoration: _filterFieldDecoration(
                        label: 'Regional Language',
                        hint: 'Not available offline',
                        prefixIcon: Icons.language_outlined,
                      ),
                    ),
                  ),
                )
              : DropdownButtonFormField<String>(
                  value: safeSelectedLang,
                  dropdownColor: Colors.white,
                  isExpanded: true,
                  style:
                      appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey.shade400, size: 20),
                  items: langItems
                      .map((lang) => DropdownMenuItem(
                            value: lang,
                            child: Text(lang, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (value) =>
                      setModalState(() => selectedRegionalLanguage = value),
                  decoration: _filterFieldDecoration(
                    label: 'Regional Language',
                    hint: 'Select language',
                    prefixIcon: Icons.language_outlined,
                  ),
                ),
          const SizedBox(height: 4),
        ],
      );
    }

    // ── Footer buttons shared across layouts ───────────────────────────────
    Widget buildFooter(
        BuildContext sheetCtx, StateSetter setModalState, bool isTablet) {
      return Container(
        padding:
            EdgeInsets.fromLTRB(isTablet ? 24 : 20, 12, isTablet ? 24 : 20, isTablet ? 20 : 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade100)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    addShopFormKey.currentState?.reset();
                    setModalState(() {
                      shopCityController.clear();
                      shopAddressController.clear();
                      shopStateController.clear();
                      shopPincodeController.clear();
                      shopInvoicePrefixController.clear();
                      shopInvoiceLastNumberController.clear();
                      shopLocalSalesInvoicePrefixController.clear();
                      shopLocalSalesInvoiceLastNumberController.clear();
                      shopTableCountController.clear();
                      selectedRegionalLanguage = null;
                    });
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlueColor,
                    side: BorderSide(
                        color: AppColors.primaryBlueColor.withOpacity(0.6)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => doSave(sheetCtx, setModalState),
                  icon: const Icon(Icons.add_business_rounded,
                      size: 16, color: Colors.white),
                  label: const Text('Add Shop'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ── Header ─────────────────────────────────────────────────────────────
    Widget buildHeader(BuildContext sheetCtx, bool isTablet) {
      return Container(
        padding: EdgeInsets.fromLTRB(
            isTablet ? 24 : 20, isTablet ? 20 : 14, isTablet ? 12 : 8, isTablet ? 16 : 0),
        decoration: isTablet
            ? BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
              )
            : null,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.add_business_rounded,
                  color: AppColors.primaryBlueColor, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Add New Shop',
              style: appTextStyle(17, FontWeight.w700, AppColors.primaryTextColor),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => Navigator.pop(sheetCtx),
              icon:
                  Icon(Icons.close_rounded, color: Colors.grey.shade500, size: 22),
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      );
    }

    // ── Show as Dialog on tablet, bottom sheet on mobile ──────────────────
    final isTablet = _isTablet(context);
    final isLandscape = _isLandscape(context);

    if (isTablet) {
      showDialog(
        context: context,
        builder: (sheetCtx) => StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return Consumer<StoreController>(
              builder: (_, storeController, __) {
                final languages = storeController.getAllRegionalLanguage;
                final double maxW = isLandscape ? 680.0 : 560.0;
                final double maxH =
                    isLandscape ? MediaQuery.of(sheetCtx).size.height * 0.88
                                : MediaQuery.of(sheetCtx).size.height * 0.80;

                return Dialog(
                  backgroundColor: Colors.transparent,
                  insetPadding: EdgeInsets.symmetric(
                    horizontal: isLandscape ? 60 : 40,
                    vertical: isLandscape ? 20 : 40,
                  ),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(maxWidth: maxW, maxHeight: maxH),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 30,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          buildHeader(sheetCtx, true),
                          Flexible(
                            child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 16, 24, 8),
                              child: Form(
                                key: addShopFormKey,
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                child: buildFields(setModalState, languages),
                              ),
                            ),
                          ),
                          buildFooter(sheetCtx, setModalState, true),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) => StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            final mq = MediaQuery.of(sheetCtx);
            return Consumer<StoreController>(
              builder: (_, storeController, __) {
                final languages = storeController.getAllRegionalLanguage;
                return Material(
                  color: Colors.transparent,
                  child: Container(
                    constraints:
                        BoxConstraints(maxHeight: mq.size.height * 0.88),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag handle
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        buildHeader(sheetCtx, false),
                        Divider(height: 20, color: Colors.grey.shade100),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                                20, 4, 20, mq.viewInsets.bottom + 8),
                            child: Form(
                              key: addShopFormKey,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              child: buildFields(setModalState, languages),
                            ),
                          ),
                        ),
                        buildFooter(sheetCtx, setModalState, false),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    }
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool isRequired = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        label: isRequired
            ? Text.rich(
                TextSpan(
                  text: label,
                  style: appTextStyle(14, FontWeight.w500, AppColors.primaryBlueColor),
                  children: [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            : null,
        labelText: isRequired ? null : label,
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
    bool isRequired = false,
  }) {
    // Ensure value exists in items list to avoid DropdownButton assertion error
    final safeValue = (value != null && items.contains(value)) ? value : null;
    return DropdownButtonFormField<String>(
      value: safeValue,
      dropdownColor: Colors.white,
      style: appTextStyle(13, FontWeight.w500, AppColors.primaryTextColor),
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
        label: isRequired
            ? Text.rich(
                TextSpan(
                  text: label,
                  style: appTextStyle(14, FontWeight.w500, AppColors.primaryBlueColor),
                  children: [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            : null,
        labelText: isRequired ? null : label,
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
