import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:accounting_flutter/model/response_model/delivery_area_model.dart';
import 'package:accounting_flutter/model/response_model/online_store_settings_model.dart';
import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/controller/navigation_controller.dart';
import 'package:accounting_flutter/views/tools_screens/online_store_settings/controller/online_store_settings_controller.dart';
import 'package:accounting_flutter/views/users_screens/administractor_screen/controller/branch_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/custom_text_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'delivery_areas_map_screen.dart';

class OnlineStoreSettingsScreen extends StatefulWidget {
  const OnlineStoreSettingsScreen({super.key});

  @override
  State<OnlineStoreSettingsScreen> createState() =>
      _OnlineStoreSettingsScreenState();
}

class _OnlineStoreSettingsScreenState extends State<OnlineStoreSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _minOrderController = TextEditingController();
  final TextEditingController _openTimeController = TextEditingController();
  final TextEditingController _closeTimeController = TextEditingController();
  final TextEditingController _deliveryMinutesController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isOnlineStoreEnabled = false;
  bool _acceptCOD = true;
  bool _acceptOnlinePayment = true;
  bool _showOnlinePaymentMessage = false;
  bool _autoAcceptOrders = false;

  File? _selectedBannerImage;
  String? _existingBannerUrl;

  int? _branchId;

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
    // Default to stored branch
    final branchIdStr = await SecureStorage.getBranchId();
    _branchId = int.tryParse(branchIdStr ?? '1') ?? 1;
    if (mounted) {
      setState(() {});
      _loadSettings();
    }
  }

  Future<void> _loadSettings() async {
    if (_branchId == null) return;

    if (mounted) {
      final controller = context.read<OnlineStoreSettingsController>();
      await controller.fetchSettings(
            context: context,
            branchId: _branchId!,
          );
      await controller.fetchDeliveryAreas(branchId: _branchId!);
      _populateFields();
    }
  }

  void _populateFields() {
    final settings = context.read<OnlineStoreSettingsController>().settings;
    if (settings != null) {
      setState(() {
        _isOnlineStoreEnabled = settings.isOnlineStoreEnabled ?? false;
        _acceptCOD = settings.acceptCOD ?? true;
        _acceptOnlinePayment = settings.acceptOnlinePayment ?? true;
        _autoAcceptOrders = settings.autoAcceptOrders ?? false;
        _minOrderController.text =
            (settings.minimumOrderAmount ?? 0).toStringAsFixed(0);
        _openTimeController.text = _formatTimeDisplay(settings.storeOpenTime);
        _closeTimeController.text = _formatTimeDisplay(settings.storeCloseTime);
        _deliveryMinutesController.text =
            (settings.estimatedDeliveryMinutes ?? 30).toString();
        _descriptionController.text = settings.storeDescription ?? '';
        _phoneController.text = settings.contactPhoneNumber ?? '';
        _existingBannerUrl = settings.bannerImageUrl;
      });
    }
  }

  String _formatTimeDisplay(String? time) {
    if (time == null || time.isEmpty) return '';
    // Input format: "09:00:00" -> display "09:00 AM"
    try {
      final parts = time.split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      final period = hour >= 12 ? 'PM' : 'AM';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      return '${hour.toString().padLeft(2, '0')}:$minute $period';
    } catch (_) {
      return time;
    }
  }

  String _formatTimeForApi(String displayTime) {
    // "09:00 AM" -> "09:00:00"
    try {
      final parts = displayTime.split(' ');
      final timeParts = parts[0].split(':');
      int hour = int.parse(timeParts[0]);
      final minute = timeParts[1];
      final period = parts.length > 1 ? parts[1] : 'AM';

      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;

      return '${hour.toString().padLeft(2, '0')}:$minute:00';
    } catch (_) {
      return displayTime;
    }
  }

  Future<void> _pickBannerImage() async {
    final ImagePicker picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt,
                    color: AppColors.primaryBlueColor),
                title: const Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedBannerImage = File(image.path);
                    });
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.photo_library,
                    color: AppColors.primaryBlueColor),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final XFile? image = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                  );
                  if (image != null) {
                    setState(() {
                      _selectedBannerImage = File(image.path);
                    });
                  }
                },
              ),
              if (_selectedBannerImage != null || _existingBannerUrl != null)
                ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('Remove Banner',
                      style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedBannerImage = null;
                      _existingBannerUrl = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  static const String _placesApiKey = 'AIzaSyAhG-Z0jAA2yK5L6FaTZcp45Z1u3gw2ZE0';

  Future<List<Map<String, String>>> _searchPlaces(String query) async {
    if (query.isEmpty) return [];
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json'
      '?input=${Uri.encodeComponent(query)}'
      '&types=(regions)'
      '&components=country:in'
      '&key=$_placesApiKey',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final predictions = data['predictions'] as List? ?? [];
        return predictions
            .map<Map<String, String>>((p) => {
                  'description': p['description'] as String? ?? '',
                  'place_id': p['place_id'] as String? ?? '',
                  'main_text':
                      p['structured_formatting']?['main_text'] as String? ?? '',
                })
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, double>?> _getPlaceDetails(String placeId) async {
    if (placeId.isEmpty) return null;
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json'
      '?place_id=$placeId'
      '&fields=geometry'
      '&key=$_placesApiKey',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final location = data['result']?['geometry']?['location'];
        if (location != null) {
          return {
            'lat': (location['lat'] as num).toDouble(),
            'lng': (location['lng'] as num).toDouble(),
          };
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _showAddDeliveryAreaSheet() async {
    final areaSearchController = TextEditingController();
    final deliveryChargeController = TextEditingController();
    final handlingFeeController = TextEditingController(text: '0');
    final estMinutesController = TextEditingController(text: '30');
    final minOrderController = TextEditingController(text: '0');
    final radiusController = TextEditingController(text: '5');
    bool isActive = true;
    String? selectedAreaName;
    double? selectedLat;
    double? selectedLng;
    List<Map<String, String>> placeSuggestions = [];
    bool isSearching = false;
    bool isSheetActive = true;
    Timer? debounceTimer;
    final formKey = GlobalKey<FormState>();
    List<String> selectedDeliveryTypes = [];
    bool showCourierMessage = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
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
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: 'Add Delivery Area',
                    style: appTextStyle(
                        16, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: 'Area',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: areaSearchController,
                    decoration: InputDecoration(
                      hintText: 'Search area...',
                      hintStyle: appTextStyle(
                          12, FontWeight.w500, AppColors.hintTextColor),
                      prefixIcon: Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primaryBlueColor,
                        size: 20,
                      ),
                      suffixIcon: isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              ),
                            )
                          : (selectedAreaName != null
                              ? IconButton(
                                  icon: Icon(Icons.clear,
                                      size: 18,
                                      color: AppColors.mediumGrey),
                                  onPressed: () {
                                    setSheetState(() {
                                      selectedAreaName = null;
                                      areaSearchController.clear();
                                      placeSuggestions = [];
                                    });
                                  },
                                )
                              : null),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                            color: AppColors.primaryBlueColor, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      filled: true,
                      fillColor: AppColors.fieldColor,
                    ),
                    onChanged: (value) {
                      if (selectedAreaName != null) {
                        setSheetState(() {
                          selectedAreaName = null;
                        });
                      }
                      debounceTimer?.cancel();
                      if (value.length >= 3) {
                        setSheetState(() => isSearching = true);
                        debounceTimer =
                            Timer(const Duration(milliseconds: 500), () async {
                          final results = await _searchPlaces(value);
                          if (!isSheetActive) return;
                          if (areaSearchController.text == value) {
                            setSheetState(() {
                              placeSuggestions = results;
                              isSearching = false;
                            });
                          }
                        });
                      } else {
                        setSheetState(() {
                          placeSuggestions = [];
                          isSearching = false;
                        });
                      }
                    },
                    validator: (value) {
                      if (selectedAreaName == null ||
                          selectedAreaName!.isEmpty) {
                        return "Please select an area";
                      }
                      return null;
                    },
                  ),
                  if (placeSuggestions.isNotEmpty && selectedAreaName == null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.grey.withOpacity(0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: placeSuggestions.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: Colors.grey.withOpacity(0.2)),
                        itemBuilder: (context, index) {
                          final place = placeSuggestions[index];
                          return InkWell(
                            onTap: () async {
                              setSheetState(() {
                                selectedAreaName = place['main_text'];
                                areaSearchController.text =
                                    place['description'] ?? '';
                                placeSuggestions = [];
                              });
                              final placeId = place['place_id'] ?? '';
                              if (placeId.isNotEmpty) {
                                final details =
                                    await _getPlaceDetails(placeId);
                                if (details != null && isSheetActive) {
                                  selectedLat = details['lat'];
                                  selectedLng = details['lng'];
                                }
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Icon(Icons.place_outlined,
                                      size: 18,
                                      color: AppColors.mediumGrey),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppText(
                                          text: place['main_text'] ?? '',
                                          style: appTextStyle(
                                              13,
                                              FontWeight.w600,
                                              AppColors
                                                  .primaryTextColor),
                                        ),
                                        AppText(
                                          text:
                                              place['description'] ?? '',
                                          style: appTextStyle(
                                              11,
                                              FontWeight.w400,
                                              AppColors.mediumGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: 'Delivery Charge (₹)',
                              style: appTextStyle(
                                  13, FontWeight.w600, AppColors.primaryTextColor),
                            ),
                            const SizedBox(height: 8),
                            CustomTextField(
                              controller: deliveryChargeController,
                              hintText: "0",
                              fillColor: AppColors.fieldColor,
                              type: TextInputType.number,
                              textInputFormatter: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d+\.?\d{0,2}')),
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Required";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: 'Est. Minutes',
                              style: appTextStyle(
                                  13, FontWeight.w600, AppColors.primaryTextColor),
                            ),
                            const SizedBox(height: 8),
                            CustomTextField(
                              controller: estMinutesController,
                              hintText: "30",
                              fillColor: AppColors.fieldColor,
                              type: TextInputType.number,
                              textInputFormatter: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Required";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Handling Fee (₹)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: handlingFeeController,
                    hintText: "0",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Minimum Order Amount (₹)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: minOrderController,
                    hintText: "0",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Radius (km)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: radiusController,
                    hintText: "5",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,1}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Delivery Types',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['SpotDelivery', 'Courier'].map((type) {
                      final isSelected =
                          selectedDeliveryTypes.contains(type);
                      return FilterChip(
                        label: Text(
                          type == 'SpotDelivery' ? 'Spot Delivery' : type,
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            isSelected
                                ? Colors.white
                                : AppColors.primaryTextColor,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (type == 'Courier') {
                            setSheetState(() {
                              showCourierMessage = true;
                            });
                            return;
                          }
                          setSheetState(() {
                            showCourierMessage = false;
                            if (selected) {
                              selectedDeliveryTypes.add(type);
                            } else {
                              selectedDeliveryTypes.remove(type);
                            }
                          });
                        },
                        selectedColor: AppColors.primaryBlueColor,
                        backgroundColor: AppColors.fieldColor,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : Colors.grey.withOpacity(0.3),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (showCourierMessage)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Courier delivery available soon',
                        style: appTextStyle(
                            12, FontWeight.w500, Colors.orange),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Active',
                        style: appTextStyle(
                            13, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      Transform.scale(
                        scale: 0.85,
                        child: Switch(
                          value: isActive,
                          onChanged: (val) =>
                              setSheetState(() => isActive = val),
                          activeTrackColor: AppColors.primaryBlueColor,
                          activeColor: Colors.white,
                          inactiveTrackColor: const Color(0xFFE5E7EB),
                          inactiveThumbColor: const Color(0xFFD1D5DB),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  CustomButton(
                    title: "Add Delivery Area",
                    textColor: AppColors.whiteColor,
                    onTap: () async {
                      if (!formKey.currentState!.validate()) return;

                      debounceTimer?.cancel();

                      final filteredDeliveryTypes = selectedDeliveryTypes
                          .where((type) => type != 'ScheduledDelivery')
                          .toList();

                      final area = DeliveryAreaModel(
                        areaName: selectedAreaName ?? '',
                        latitude: selectedLat,
                        longitude: selectedLng,
                        radiusKm:
                            double.tryParse(radiusController.text) ?? 5.0,
                        deliveryCharge: double.tryParse(
                                deliveryChargeController.text) ??
                            0,
                        handlingFee:
                          double.tryParse(handlingFeeController.text) ?? 0,
                        estimatedDeliveryMinutes:
                            int.tryParse(estMinutesController.text) ?? 30,
                        minimumOrderAmount:
                            double.tryParse(minOrderController.text) ?? 0,
                        isActive: isActive,
                        deliveryTypes: filteredDeliveryTypes.isNotEmpty
                          ? filteredDeliveryTypes
                            : null,
                      );

                      final navigator = Navigator.of(sheetContext);

                      final success = await this
                          .context
                          .read<OnlineStoreSettingsController>()
                          .addDeliveryArea(
                            context: this.context,
                            branchId: _branchId!,
                            area: area,
                          );

                      if (success && mounted) {
                        navigator.pop();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    isSheetActive = false;
    debounceTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      areaSearchController.dispose();
      deliveryChargeController.dispose();
      handlingFeeController.dispose();
      estMinutesController.dispose();
      minOrderController.dispose();
      radiusController.dispose();
    });
  }

  Future<void> _pickTime(TextEditingController controller) async {
    // Parse existing value
    TimeOfDay initial = const TimeOfDay(hour: 9, minute: 0);
    if (controller.text.isNotEmpty) {
      try {
        final apiTime = _formatTimeForApi(controller.text);
        final parts = apiTime.split(':');
        initial = TimeOfDay(
            hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      } catch (_) {}
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );

    if (picked != null) {
      final hour = picked.hour;
      final min = picked.minute;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12
          ? hour - 12
          : hour == 0
              ? 12
              : hour;
      controller.text =
          '${displayHour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} $period';
      setState(() {});
    }
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = context.read<OnlineStoreSettingsController>();
    final existing = controller.settings;

    final updated = OnlineStoreSettingsModel(
      id: existing?.id,
      storeId: existing?.storeId,
      branchId: _branchId,
      isOnlineStoreEnabled: _isOnlineStoreEnabled,
      minimumOrderAmount:
          double.tryParse(_minOrderController.text) ?? 0,
      acceptCOD: _acceptCOD,
      acceptOnlinePayment: _acceptOnlinePayment,
      storeOpenTime: _formatTimeForApi(_openTimeController.text),
      storeCloseTime: _formatTimeForApi(_closeTimeController.text),
      estimatedDeliveryMinutes:
          int.tryParse(_deliveryMinutesController.text) ?? 30,
      autoAcceptOrders: _autoAcceptOrders,
      storeDescription: _descriptionController.text.trim(),
      contactPhoneNumber: _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : null,
      bannerImageUrl: existing?.bannerImageUrl,
    );

    await controller.updateSettings(
      context: context,
      branchId: _branchId!,
      updatedSettings: updated,
      bannerImage: _selectedBannerImage,
    );
  }

  @override
  void dispose() {
    _minOrderController.dispose();
    _openTimeController.dispose();
    _closeTimeController.dispose();
    _deliveryMinutesController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'Online Store Settings',
        centerTitle: true,
        callback: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            context.read<NavigationController>().updateIndex(0);
          }
        },
      ),
      body: Consumer<OnlineStoreSettingsController>(
        builder: (context, controller, child) {
          if (controller.isLoading && controller.settings == null) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlueColor,
              ),
            );
          }

          if (controller.errorMessage != null && controller.settings == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline,
                      size: 56, color: AppColors.mediumGrey),
                  SizedBox(height: height * 0.02),
                  AppText(
                    text: 'Failed to load settings',
                    style:
                        appTextStyle(16, FontWeight.w600, AppColors.mediumGrey),
                  ),
                  SizedBox(height: height * 0.02),
                  ElevatedButton(
                    onPressed: _loadSettings,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                    ),
                    child: const Text('Retry',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          return ListView(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.02,
            ),
            children: [
              // Branch Selector
              _buildBranchSelector(),
              SizedBox(height: height * 0.015),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Store Status Card
                    _buildCard(
                      header: 'Store Status',
                      headerIcon: Icons.store_outlined,
                      child: Column(
                        children: [
                          _buildSwitchRow(
                            title: 'Enable Online Store',
                            subtitle: 'Make your store visible to buyers',
                            value: _isOnlineStoreEnabled,
                            onChanged: (val) =>
                                setState(() => _isOnlineStoreEnabled = val),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.015),

                    // Store Details Card
                    _buildCard(
                      header: 'Store Details',
                      headerIcon: Icons.info_outline,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: 'Store Description',
                                  style: appTextStyle(13, FontWeight.w600,
                                      AppColors.primaryTextColor),
                                ),
                                const SizedBox(height: 8),
                                CustomTextField(
                                  controller: _descriptionController,
                                  hintText: "Describe your store...",
                                  fillColor: AppColors.fieldColor,
                                  maxLines: 3,
                                ),
                              ],
                            ),
                          ),
                          Divider(
                              color: Colors.grey.withOpacity(0.2), height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: 'Contact Phone Number',
                                  style: appTextStyle(13, FontWeight.w600,
                                      AppColors.primaryTextColor),
                                ),
                                const SizedBox(height: 8),
                                CustomTextField(
                                  controller: _phoneController,
                                  hintText: "+91 9876543210",
                                  fillColor: AppColors.fieldColor,
                                  type: TextInputType.phone,
                                  textInputFormatter: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9+\s\-]')),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'This number will be visible to customers for order-related queries.',
                                  softWrap: true,
                                  maxLines: 3,
                                  overflow: TextOverflow.visible,
                                  style: appTextStyle(11, FontWeight.w400,
                                      AppColors.mediumGrey),
                                ),
                              ],
                            ),
                          ),
                          Divider(
                              color: Colors.grey.withOpacity(0.2), height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: 'Minimum Order Amount (₹)',
                                  style: appTextStyle(13, FontWeight.w600,
                                      AppColors.primaryTextColor),
                                ),
                                const SizedBox(height: 8),
                                CustomTextField(
                                  controller: _minOrderController,
                                  hintText: "0",
                                  fillColor: AppColors.fieldColor,
                                  type: TextInputType.number,
                                  textInputFormatter: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Please enter minimum order amount";
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.015),

                    // Store Timings Card
                    _buildCard(
                      header: 'Store Timings',
                      headerIcon: Icons.access_time_rounded,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        text: 'Open Time',
                                        style: appTextStyle(
                                            11,
                                            FontWeight.w500,
                                            AppColors.mediumGrey),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () =>
                                            _pickTime(_openTimeController),
                                        child: AbsorbPointer(
                                          child: CustomTextField(
                                            controller: _openTimeController,
                                            hintText: "09:00 AM",
                                            fillColor: AppColors.fieldColor,
                                            suffixIcon: Icon(
                                                Icons.access_time,
                                                color: AppColors.mediumGrey,
                                                size: 18),
                                            validator: (value) {
                                              if (value == null ||
                                                  value.isEmpty) {
                                                return "Required";
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        text: 'Close Time',
                                        style: appTextStyle(
                                            11,
                                            FontWeight.w500,
                                            AppColors.mediumGrey),
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () =>
                                            _pickTime(_closeTimeController),
                                        child: AbsorbPointer(
                                          child: CustomTextField(
                                            controller: _closeTimeController,
                                            hintText: "10:00 PM",
                                            fillColor: AppColors.fieldColor,
                                            suffixIcon: Icon(
                                                Icons.access_time,
                                                color: AppColors.mediumGrey,
                                                size: 18),
                                            validator: (value) {
                                              if (value == null ||
                                                  value.isEmpty) {
                                                return "Required";
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  text: 'Estimated Delivery Time (minutes)',
                                  style: appTextStyle(13, FontWeight.w600,
                                      AppColors.primaryTextColor),
                                ),
                                const SizedBox(height: 8),
                                CustomTextField(
                                  controller: _deliveryMinutesController,
                                  hintText: "30",
                                  fillColor: AppColors.fieldColor,
                                  type: TextInputType.number,
                                  textInputFormatter: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return "Please enter delivery time";
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: height * 0.015),

                    // Payment Options Card
                    _buildCard(
                      header: 'Payment Options',
                      headerIcon: Icons.payment_rounded,
                      child: Column(
                        children: [
                          _buildSwitchRow(
                            title: 'Accept COD',
                            subtitle: 'Allow cash on delivery',
                            value: _acceptCOD,
                            onChanged: (val) =>
                                setState(() => _acceptCOD = val),
                          ),
                          Divider(
                              color: Colors.grey.withOpacity(0.2), height: 1),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          AppText(
                                            text: 'Accept Online Payment',
                                            style: appTextStyle(13, FontWeight.w600, AppColors.primaryTextColor),
                                          ),
                                          const SizedBox(height: 2),
                                          AppText(
                                            text: 'Allow UPI, card & net banking',
                                            style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Transform.scale(
                                      scale: 0.85,
                                      child: Switch(
                                        value: _acceptOnlinePayment,
                                        onChanged: (val) {
                                          setState(() {
                                            _showOnlinePaymentMessage = true;
                                          });
                                        },
                                        activeTrackColor: AppColors.primaryBlueColor,
                                        activeColor: Colors.white,
                                        inactiveTrackColor: const Color(0xFFE5E7EB),
                                        inactiveThumbColor: const Color(0xFFD1D5DB),
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_showOnlinePaymentMessage)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Online payment available soon',
                                      style: appTextStyle(12, FontWeight.w500, Colors.orange),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.015),

                    // Order Handling Card
                    _buildCard(
                      header: 'Order Handling',
                      headerIcon: Icons.receipt_long_rounded,
                      child: Column(
                        children: [
                          _buildSwitchRow(
                            title: 'Auto Accept Orders',
                            subtitle: 'Automatically accept incoming orders',
                            value: _autoAcceptOrders,
                            onChanged: (val) =>
                                setState(() => _autoAcceptOrders = val),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.015),

                    // Delivery Areas Card
                    _buildCard(
                      header: 'Delivery Areas',
                      headerIcon: Icons.delivery_dining_rounded,
                      headerAction: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      DeliveryAreasMapScreen(branchId: _branchId!),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                    color: AppColors.primaryBlueColor,
                                    width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.map_outlined,
                                      color: AppColors.primaryBlueColor,
                                      size: 14),
                                  const SizedBox(width: 4),
                                  AppText(
                                    text: 'Map',
                                    style: appTextStyle(11, FontWeight.w600,
                                        AppColors.primaryBlueColor),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _showAddDeliveryAreaSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlueColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.add,
                                      color: Colors.white, size: 14),
                                  const SizedBox(width: 4),
                                  AppText(
                                    text: 'Add',
                                    style: appTextStyle(
                                        11, FontWeight.w600, Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          if (controller.deliveryAreas.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                child: AppText(
                                  text: 'No delivery areas configured',
                                  style: appTextStyle(13, FontWeight.w400,
                                      AppColors.mediumGrey),
                                ),
                              ),
                            )
                          else
                            ...controller.deliveryAreas
                                .asMap()
                                .entries
                                .map((entry) {
                              final index = entry.key;
                              final area = entry.value;
                              return Column(
                                children: [
                                  if (index > 0)
                                    Divider(
                                        color: Colors.grey.withOpacity(0.2),
                                        height: 1),
                                  _buildDeliveryAreaRow(area),
                                ],
                              );
                            }),
                        ],
                      ),
                    ),

                    SizedBox(height: height * 0.03),

                    // Save Button
                    CustomButton(
                      title: "Save Settings",
                      textColor: AppColors.whiteColor,
                      onTap: _saveSettings,
                    ),

                    SizedBox(height: height * 0.02),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCard({
    required String header,
    required IconData headerIcon,
    required Widget child,
    Widget? headerAction,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlueColor,
                        AppColors.primaryBlueColor.withOpacity(0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Icon(headerIcon, color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppText(
                    text: header,
                    style: appTextStyle(
                        14, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                ),
                if (headerAction != null) headerAction,
              ],
            ),
          ),
          // Content
          child,
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  style: appTextStyle(
                      13, FontWeight.w600, AppColors.primaryTextColor),
                ),
                const SizedBox(height: 2),
                AppText(
                  text: subtitle,
                  style:
                      appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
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
    );
  }

  Widget _buildBannerPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 40, color: AppColors.mediumGrey),
          const SizedBox(height: 8),
          AppText(
            text: 'Tap to add banner image',
            style: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchSelector() {
    final branchController = context.watch<BranchController>();
    final branches = branchController.branches;

    if (branches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primaryBlueColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(Icons.storefront_outlined,
                  color: AppColors.primaryBlueColor, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _branchId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryBlueColor),
                style: appTextStyle(
                    14, FontWeight.w600, AppColors.primaryTextColor),
                items: branches.map((branch) {
                  return DropdownMenuItem<int>(
                    value: branch.id,
                    child: Text(branch.branchName ?? 'Branch'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null && value != _branchId) {
                    setState(() {
                      _branchId = value;
                    });
                    _loadSettings();
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryAreaRow(DeliveryAreaModel area) {
    return InkWell(
      onTap: () => _showEditDeliveryAreaSheet(area),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (area.isActive ?? false)
                    ? Colors.green
                    : AppColors.mediumGrey,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: area.areaName ?? '',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${(area.deliveryCharge ?? 0).toStringAsFixed(0)} delivery • ₹${(area.handlingFee ?? 0).toStringAsFixed(0)} handling • ${area.estimatedDeliveryMinutes ?? 0} min • Min ₹${(area.minimumOrderAmount ?? 0).toStringAsFixed(0)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appTextStyle(
                        11, FontWeight.w400, AppColors.mediumGrey),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (area.isActive ?? false)
                    ? Colors.green.withOpacity(0.1)
                    : Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AppText(
                text: (area.isActive ?? false) ? 'Active' : 'Inactive',
                style: appTextStyle(
                  10,
                  FontWeight.w500,
                  (area.isActive ?? false) ? Colors.green : AppColors.mediumGrey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDeliveryAreaSheet(DeliveryAreaModel area) async {
    final areaSearchController =
        TextEditingController(text: area.areaName ?? '');
    final deliveryChargeController = TextEditingController(
        text: (area.deliveryCharge ?? 0).toStringAsFixed(2));
    final handlingFeeController = TextEditingController(
      text: (area.handlingFee ?? 0).toStringAsFixed(2));
    final estMinutesController = TextEditingController(
        text: (area.estimatedDeliveryMinutes ?? 30).toString());
    final minOrderController = TextEditingController(
        text: (area.minimumOrderAmount ?? 0).toStringAsFixed(2));
    final radiusController = TextEditingController(
        text: (area.radiusKm ?? 5.0).toStringAsFixed(1));
    bool isActive = area.isActive ?? true;
    String? selectedAreaName = area.areaName;
    double? selectedLat = area.latitude;
    double? selectedLng = area.longitude;
    List<Map<String, String>> placeSuggestions = [];
    bool isSearching = false;
    bool isSheetActive = true;
    Timer? debounceTimer;
    final formKey = GlobalKey<FormState>();
    List<String> selectedDeliveryTypes = List<String>.from(
      (area.deliveryTypes ?? ['SpotDelivery'])
          .where((type) => type != 'ScheduledDelivery'),
    );
    bool showCourierMessage = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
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
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: 'Edit Delivery Area',
                    style: appTextStyle(
                        16, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 16),
                  AppText(
                    text: 'Area Name',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: areaSearchController,
                    decoration: InputDecoration(
                      hintText: 'Search area...',
                      hintStyle: appTextStyle(
                          12, FontWeight.w500, AppColors.hintTextColor),
                      prefixIcon: Icon(
                        Icons.location_on_outlined,
                        color: AppColors.primaryBlueColor,
                        size: 20,
                      ),
                      suffixIcon: isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              ),
                            )
                          : (areaSearchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.clear,
                                      size: 18,
                                      color: AppColors.mediumGrey),
                                  onPressed: () {
                                    setSheetState(() {
                                      selectedAreaName = null;
                                      areaSearchController.clear();
                                      placeSuggestions = [];
                                    });
                                  },
                                )
                              : null),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                            color: AppColors.primaryBlueColor, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      filled: true,
                      fillColor: AppColors.fieldColor,
                    ),
                    onChanged: (value) {
                      if (selectedAreaName != null) {
                        setSheetState(() {
                          selectedAreaName = null;
                        });
                      }
                      debounceTimer?.cancel();
                      if (value.length >= 3) {
                        setSheetState(() => isSearching = true);
                        debounceTimer =
                            Timer(const Duration(milliseconds: 500), () async {
                          final results = await _searchPlaces(value);
                          if (!isSheetActive) return;
                          if (areaSearchController.text == value) {
                            setSheetState(() {
                              placeSuggestions = results;
                              isSearching = false;
                            });
                          }
                        });
                      } else {
                        setSheetState(() {
                          placeSuggestions = [];
                          isSearching = false;
                        });
                      }
                    },
                    validator: (value) {
                      if (selectedAreaName == null ||
                          selectedAreaName!.isEmpty) {
                        return "Please select an area";
                      }
                      return null;
                    },
                  ),
                  if (placeSuggestions.isNotEmpty && selectedAreaName == null)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.grey.withOpacity(0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: placeSuggestions.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: Colors.grey.withOpacity(0.2)),
                        itemBuilder: (context, index) {
                          final place = placeSuggestions[index];
                          return InkWell(
                            onTap: () async {
                              setSheetState(() {
                                selectedAreaName = place['main_text'];
                                areaSearchController.text =
                                    place['description'] ?? '';
                                placeSuggestions = [];
                              });
                              final placeId = place['place_id'] ?? '';
                              if (placeId.isNotEmpty) {
                                final details =
                                    await _getPlaceDetails(placeId);
                                if (details != null && isSheetActive) {
                                  selectedLat = details['lat'];
                                  selectedLng = details['lng'];
                                }
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Icon(Icons.place_outlined,
                                      size: 18,
                                      color: AppColors.mediumGrey),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AppText(
                                          text: place['main_text'] ?? '',
                                          style: appTextStyle(
                                              13,
                                              FontWeight.w600,
                                              AppColors
                                                  .primaryTextColor),
                                        ),
                                        AppText(
                                          text:
                                              place['description'] ?? '',
                                          style: appTextStyle(
                                              11,
                                              FontWeight.w400,
                                              AppColors.mediumGrey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: 'Delivery Charge (₹)',
                              style: appTextStyle(13, FontWeight.w600,
                                  AppColors.primaryTextColor),
                            ),
                            const SizedBox(height: 8),
                            CustomTextField(
                              controller: deliveryChargeController,
                              hintText: "0",
                              fillColor: AppColors.fieldColor,
                              type: TextInputType.number,
                              textInputFormatter: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d+\.?\d{0,2}')),
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Required";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              text: 'Est. Minutes',
                              style: appTextStyle(13, FontWeight.w600,
                                  AppColors.primaryTextColor),
                            ),
                            const SizedBox(height: 8),
                            CustomTextField(
                              controller: estMinutesController,
                              hintText: "30",
                              fillColor: AppColors.fieldColor,
                              type: TextInputType.number,
                              textInputFormatter: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Required";
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Handling Fee (₹)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: handlingFeeController,
                    hintText: "0",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Minimum Order Amount (₹)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: minOrderController,
                    hintText: "0",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,2}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        text: 'Active',
                        style: appTextStyle(
                            13, FontWeight.w600, AppColors.primaryTextColor),
                      ),
                      Transform.scale(
                        scale: 0.85,
                        child: Switch(
                          value: isActive,
                          onChanged: (val) =>
                              setSheetState(() => isActive = val),
                          activeTrackColor: AppColors.primaryBlueColor,
                          activeColor: Colors.white,
                          inactiveTrackColor: const Color(0xFFE5E7EB),
                          inactiveThumbColor: const Color(0xFFD1D5DB),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Delivery Types',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['SpotDelivery', 'Courier'].map((type) {
                      final isSelected =
                          selectedDeliveryTypes.contains(type);
                      return FilterChip(
                        label: Text(
                          type == 'SpotDelivery' ? 'Spot Delivery' : type,
                          style: appTextStyle(
                            12,
                            FontWeight.w500,
                            isSelected
                                ? Colors.white
                                : AppColors.primaryTextColor,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (type == 'Courier') {
                            setSheetState(() {
                              showCourierMessage = true;
                            });
                            return;
                          }
                          setSheetState(() {
                            showCourierMessage = false;
                            if (selected) {
                              selectedDeliveryTypes.add(type);
                            } else {
                              selectedDeliveryTypes.remove(type);
                            }
                          });
                        },
                        selectedColor: AppColors.primaryBlueColor,
                        backgroundColor: AppColors.fieldColor,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primaryBlueColor
                                : Colors.grey.withOpacity(0.3),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (showCourierMessage)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Courier delivery available soon',
                        style: appTextStyle(
                            12, FontWeight.w500, Colors.orange),
                      ),
                    ),
                  const SizedBox(height: 12),
                  AppText(
                    text: 'Radius (km)',
                    style: appTextStyle(
                        13, FontWeight.w600, AppColors.primaryTextColor),
                  ),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: radiusController,
                    hintText: "5",
                    fillColor: AppColors.fieldColor,
                    type: TextInputType.number,
                    textInputFormatter: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d+\.?\d{0,1}')),
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  CustomButton(
                    title: "Update Delivery Area",
                    textColor: AppColors.whiteColor,
                    onTap: () async {
                      if (!formKey.currentState!.validate()) return;

                      debounceTimer?.cancel();

                      final filteredDeliveryTypes = selectedDeliveryTypes
                          .where((type) => type != 'ScheduledDelivery')
                          .toList();

                      final updatedArea = DeliveryAreaModel(
                        id: area.id,
                        areaName: selectedAreaName ?? '',
                        latitude: selectedLat,
                        longitude: selectedLng,
                        radiusKm:
                            double.tryParse(radiusController.text) ?? 5.0,
                        deliveryCharge: double.tryParse(
                                deliveryChargeController.text) ??
                            0,
                        handlingFee:
                          double.tryParse(handlingFeeController.text) ?? 0,
                        estimatedDeliveryMinutes:
                            int.tryParse(estMinutesController.text) ?? 30,
                        minimumOrderAmount:
                            double.tryParse(minOrderController.text) ?? 0,
                        isActive: isActive,
                        deliveryTypes: filteredDeliveryTypes.isNotEmpty
                          ? filteredDeliveryTypes
                            : null,
                      );

                      final navigator = Navigator.of(sheetContext);

                      final success = await this
                          .context
                          .read<OnlineStoreSettingsController>()
                          .updateDeliveryArea(
                            context: this.context,
                            areaId: area.id!,
                            updatedArea: updatedArea,
                          );

                      if (success && mounted) {
                        navigator.pop();
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: sheetContext,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete Delivery Area'),
                            content: Text(
                                'Are you sure you want to delete "${area.areaName}"?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                style: TextButton.styleFrom(
                                    foregroundColor: Colors.red),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );

                        if (confirm != true) return;

                        debounceTimer?.cancel();
                        final navigator = Navigator.of(sheetContext);

                        final success = await this
                            .context
                            .read<OnlineStoreSettingsController>()
                            .deleteDeliveryArea(
                              context: this.context,
                              areaId: area.id!,
                            );

                        if (success && mounted) {
                          navigator.pop();
                        }
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.red, size: 18),
                      label: AppText(
                        text: 'Delete Area',
                        style: appTextStyle(
                            13, FontWeight.w600, Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    isSheetActive = false;
    debounceTimer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      areaSearchController.dispose();
      deliveryChargeController.dispose();
      handlingFeeController.dispose();
      estMinutesController.dispose();
      minOrderController.dispose();
      radiusController.dispose();
    });
  }
}
