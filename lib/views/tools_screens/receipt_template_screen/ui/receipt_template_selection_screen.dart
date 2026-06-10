import 'package:accounting_flutter/model/receipt_template/receipt_template.dart';
import 'package:accounting_flutter/model/request_model/master_request_model/update_receipt_settings_request_model.dart';
import 'package:accounting_flutter/model/response_model/master_reponse_model/receipt_template_model.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/views/tools_screens/receipt_template_screen/controller/receipt_template_controller.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ReceiptTemplateSelectionScreen extends StatefulWidget {
  final String? selectedTemplateId;
  final Function(ReceiptTemplateModel)? onTemplateSelected;
  final Function(ReceiptTemplateData)? onApiTemplateSelected;

  const ReceiptTemplateSelectionScreen({
    super.key,
    this.selectedTemplateId,
    this.onTemplateSelected,
    this.onApiTemplateSelected,
  });

  @override
  State<ReceiptTemplateSelectionScreen> createState() =>
      _ReceiptTemplateSelectionScreenState();
}

class _ReceiptTemplateSelectionScreenState
    extends State<ReceiptTemplateSelectionScreen> {
  String? _selectedTemplateId;
  ReceiptPaperSize? _filterPaperSize;
  bool _isLoading = true;

  // Custom footer settings
  final TextEditingController _thankYouController = TextEditingController();
  final TextEditingController _customMessageController =
      TextEditingController();
  final TextEditingController _returnPolicyController = TextEditingController();
  bool _showReturnPolicy = false;
  bool _showLogo = true;
  bool _showQrCode = false;
  bool _showBarcode = true;
  bool _showSavings = true;
  bool _showMrp = true;
  bool _showAmountInWords = false;
  bool _showCashReceived = false;
  bool _showBalanceGiven = false;

  // Header settings
  bool _showStoreName = true;
  bool _showStoreAddress = true;
  bool _showStorePhone = true;
  bool _showGstNumber = true;
  bool _showCustomerName = true;

  // Item column settings
  bool _showItemMrp = true;
  bool _showItemRate = true;
  bool _showItemTotal = true;
  bool _showItemHsn = false;

  @override
  void initState() {
    super.initState();
    // Fetch templates from API and sync settings
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<ReceiptTemplateController>().fetchReceiptTemplates(
        context: context,
        showLoader: true,
      );
      // After fetching, sync settings from the applied template
      _syncSettingsFromAppliedTemplate();
    });
  }

  @override
  void dispose() {
    _thankYouController.dispose();
    _customMessageController.dispose();
    _returnPolicyController.dispose();
    super.dispose();
  }

  /// Sync UI settings from the applied template (from API response)
  void _syncSettingsFromAppliedTemplate() {
    final controller = context.read<ReceiptTemplateController>();

    // Find the applied template from API
    final appliedTemplate = controller.templates.firstWhere(
      (t) => t.isApplied == true,
      orElse: () => ReceiptTemplateData(),
    );

    if (appliedTemplate.id == null) return;

    final settings = appliedTemplate.defaultSettings;
    if (settings == null) return;

    setState(() {
      _selectedTemplateId = appliedTemplate.id;

      // Sync display options
      _showLogo = settings.showLogo ?? true;
      _showQrCode = settings.showQrCode ?? false;
      _showBarcode = settings.showBarcode ?? true;
      _showSavings = settings.showSavings ?? true;
      _showMrp = settings.showMrp ?? true;
      _showAmountInWords = settings.showAmountInWords ?? false;
      _showCashReceived = settings.showCashReceived ?? false;
      _showBalanceGiven = settings.showBalanceGiven ?? false;

      // Sync header settings
      final header = settings.header;
      _showStoreName = header?.showStoreName ?? true;
      _showStoreAddress = header?.showStoreAddress ?? true;
      _showStorePhone = header?.showStorePhone ?? true;
      _showGstNumber = header?.showGstNumber ?? true;
      _showCustomerName = header?.showCustomerName ?? true;

      // Sync item column settings
      _showItemHsn = settings.itemColumns?.showHsn ?? false;
      _showItemMrp = settings.itemColumns?.showMrp ?? true;
      _showItemRate = settings.itemColumns?.showRate ?? true;

      // Sync footer settings
      final footer = settings.footer;
      _showReturnPolicy = footer?.showReturnPolicy ?? false;
      if (footer?.thankYouMessage != null &&
          footer!.thankYouMessage!.isNotEmpty) {
        _thankYouController.text = footer.thankYouMessage!;
      }
      if (footer?.returnPolicyText != null &&
          footer!.returnPolicyText!.isNotEmpty) {
        _returnPolicyController.text = footer.returnPolicyText!;
      }
      if (footer?.customMessage != null && footer!.customMessage!.isNotEmpty) {
        _customMessageController.text = footer.customMessage!;
      }
    });
  }

  Future<void> _saveSelectedTemplate() async {
    if (_selectedTemplateId != null) {
      final controller = context.read<ReceiptTemplateController>();

      // Debug: Print controller values
      debugPrint('Thank You Message: ${_thankYouController.text}');
      debugPrint('Custom Message: ${_customMessageController.text}');
      debugPrint('Return Policy Text: ${_returnPolicyController.text}');
      debugPrint('Custom Message isEmpty: ${_customMessageController.text.isEmpty}');

      // Get selected template to determine paper size
      final selectedTemplate = controller.templates.firstWhere(
        (t) => t.id == _selectedTemplateId,
        orElse: () => ReceiptTemplateData(),
      );

      // Build the request model with all customization settings
      final settingsRequest = UpdateReceiptSettingsRequestModel(
        templateId: _selectedTemplateId,
        paperSize: selectedTemplate.paperSize ?? '80mm',
        defaultSettings: ReceiptDefaultSettings(
          showLogo: _showLogo,
          showQrCode: _showQrCode,
          showBarcode: _showBarcode,
          showMrp: _showMrp,
          showSavings: _showSavings,
          showTaxBreakdown: true,
          showAmountInWords: _showAmountInWords,
          showCashReceived: _showCashReceived,
          showBalanceGiven: _showBalanceGiven,
          header: ReceiptHeaderSettings(
            showStoreName: _showStoreName,
            showStoreAddress: _showStoreAddress,
            showStorePhone: _showStorePhone,
            showGstNumber: _showGstNumber,
            showCustomerName: _showCustomerName,
          ),
          footer: ReceiptFooterSettings(
            showThankYouMessage: true,
            thankYouMessage: _thankYouController.text,
            showReturnPolicy: _showReturnPolicy,
            returnPolicyText: _returnPolicyController.text,
            customMessage: _customMessageController.text,
          ),
          itemColumns: ReceiptItemColumnSettings(
            showHsn: _showItemHsn,
            showMrp: _showItemMrp,
            showRate: _showItemRate,
          ),
        ),
      );

      // Debug: Print the JSON being sent
      debugPrint('Request JSON: ${settingsRequest.toJson()}');

      // Update receipt settings via API
      final success = await controller.updateReceiptSettings(
        context: context,
        settings: settingsRequest,
      );

      if (success) {
        // Find the API template and call callback
        final apiTemplate = controller.templates.firstWhere(
          (t) => t.id == _selectedTemplateId,
          orElse: () => ReceiptTemplateData(),
        );
        widget.onApiTemplateSelected?.call(apiTemplate);

        // Also support legacy callback with local template
        final template = ReceiptTemplates.getById(_selectedTemplateId!);
        if (template != null) {
          final customizedTemplate = template.copyWith(
            footer: template.footer.copyWith(
              thankYouMessage: _thankYouController.text,
              customMessage: _customMessageController.text.isNotEmpty
                  ? _customMessageController.text
                  : null,
              showReturnPolicy: _showReturnPolicy,
            ),
            showQrCode: _showQrCode,
            showBarcode: _showBarcode,
            showSavings: _showSavings,
            showMrp: _showMrp,
          );
          widget.onTemplateSelected?.call(customizedTemplate);
        }

        NotifySnackBar.show(
          'Settings saved successfully',
          SnackBarType.Success,
        );
      } else {
        NotifySnackBar.show(
          controller.errorMessage ?? 'Failed to save settings',
          SnackBarType.Fail,
        );
      }
    }
  }

  ReceiptTemplateModel get _currentCustomizedTemplate {
    final template =
        ReceiptTemplates.getById(_selectedTemplateId ?? 'standard_80mm') ??
        ReceiptTemplates.standard80mm;
    return template.copyWith(
      footer: template.footer.copyWith(
        thankYouMessage: _thankYouController.text,
        customMessage: _customMessageController.text.isNotEmpty
            ? _customMessageController.text
            : null,
        showReturnPolicy: _showReturnPolicy,
        returnPolicyText: _showReturnPolicy
            ? _returnPolicyController.text
            : null,
      ),
      showQrCode: _showQrCode,
      showBarcode: _showBarcode,
      showSavings: _showSavings,
      showMrp: _showMrp,
    );
  }

  List<ReceiptTemplateModel> get _filteredTemplates {
    if (_filterPaperSize == null) {
      return ReceiptTemplates.allTemplates;
    }
    return ReceiptTemplates.getByPaperSize(_filterPaperSize!);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Consumer<ReceiptTemplateController>(
      builder: (context, controller, _) {
        final apiTemplates = controller.filteredTemplates;

        return Scaffold(
          appBar: CustomAppBar(
            title: 'Receipt Templates',
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.preview,
                  color: AppColors.primaryBlueColor,
                ),
                onPressed: () => _showPreviewDialog(_currentCustomizedTemplate),
                tooltip: 'Preview',
              ),
            ],
          ),
          body: Column(
            children: [
              // Filter Chips
              _buildFilterSection(width, controller),

              // Templates List
              Expanded(
                child: apiTemplates.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.04,
                          vertical: height * 0.02,
                        ),
                        itemCount: apiTemplates.length,
                        itemBuilder: (context, index) {
                          final template = apiTemplates[index];
                          final isSelected = template.id == _selectedTemplateId;
                          return _buildApiTemplateCard(
                            template,
                            isSelected,
                            width,
                            height,
                          );
                        },
                      ),
              ),

              // Apply Button
              _buildApplyButton(width, height),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          AppText(
            text: 'No templates available',
            style: appTextStyle(16, FontWeight.w500, AppColors.mediumGrey),
          ),
          const SizedBox(height: 8),
          AppText(
            text: 'Please try again later',
            style: appTextStyle(14, FontWeight.w400, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return AppText(
      text: title,
      style: appTextStyle(14, FontWeight.w600, AppColors.primaryTextColor),
    );
  }

  Widget _buildFilterSection(
    double width,
    ReceiptTemplateController controller,
  ) {
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(horizontal: width * 0.04, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          AppText(
            text: 'Paper Size:',
            style: appTextStyle(
              14,
              FontWeight.w500,
              AppColors.primaryTextColor,
            ),
          ),
          const SizedBox(width: 12),
          _buildFilterChip('All', controller.filterPaperSize == null, () {
            controller.setFilterPaperSize(null);
            setState(() => _filterPaperSize = null);
          }),
          const SizedBox(width: 8),
          _buildFilterChip('58mm', controller.filterPaperSize == '58mm', () {
            controller.setFilterPaperSize('58mm');
            setState(() => _filterPaperSize = ReceiptPaperSize.mm58);
          }),
          const SizedBox(width: 8),
          _buildFilterChip('80mm', controller.filterPaperSize == '80mm', () {
            controller.setFilterPaperSize('80mm');
            setState(() => _filterPaperSize = ReceiptPaperSize.mm80);
          }),
          const SizedBox(width: 8),
          _buildFilterChip('A4', controller.filterPaperSize == 'A4', () {
            controller.setFilterPaperSize('A4');
            setState(() => _filterPaperSize = ReceiptPaperSize.a4);
          }),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueColor : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: AppText(
          text: label,
          style: appTextStyle(
            12,
            FontWeight.w500,
            isSelected ? Colors.white : AppColors.primaryTextColor,
          ),
        ),
      ),
    );
  }

  // Build template card for API data
  Widget _buildApiTemplateCard(
    ReceiptTemplateData template,
    bool isSelected,
    double width,
    double height,
  ) {
    final settings = template.defaultSettings;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_selectedTemplateId == template.id) {
            return;
          }
          _selectedTemplateId = template.id;

          // Sync ALL custom options with the selected template's defaults
          _showLogo = settings?.showLogo ?? true;
          _showQrCode = settings?.showQrCode ?? false;
          _showBarcode = settings?.showBarcode ?? true;
          _showSavings = settings?.showSavings ?? true;
          _showMrp = settings?.showMrp ?? true;
          _showAmountInWords = settings?.showAmountInWords ?? false;
          _showCashReceived = settings?.showCashReceived ?? false;
          _showBalanceGiven = settings?.showBalanceGiven ?? false;

          // Sync header settings
          _showStoreName = settings?.header?.showStoreName ?? true;
          _showStoreAddress = settings?.header?.showStoreAddress ?? true;
          _showStorePhone = settings?.header?.showStorePhone ?? true;
          _showGstNumber = settings?.header?.showGstNumber ?? true;
          _showCustomerName = settings?.header?.showCustomerName ?? true;

          // Sync item column settings
          _showItemHsn = settings?.itemColumns?.showHsn ?? false;
          _showItemMrp = settings?.itemColumns?.showMrp ?? true;
          _showItemRate = settings?.itemColumns?.showRate ?? true;
          _showItemTotal = true; // Default to true if not in API

          // Sync footer settings
          final footer = settings?.footer;
          _showReturnPolicy = footer?.showReturnPolicy ?? false;
          if (footer?.thankYouMessage != null &&
              footer!.thankYouMessage!.isNotEmpty) {
            _thankYouController.text = footer.thankYouMessage!;
          }
          if (footer?.returnPolicyText != null &&
              footer!.returnPolicyText!.isNotEmpty) {
            _returnPolicyController.text = footer.returnPolicyText!;
          }
          if (footer?.customMessage != null &&
              footer!.customMessage!.isNotEmpty) {
            _customMessageController.text = footer.customMessage!;
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: EdgeInsets.only(bottom: height * 0.02),
        padding: EdgeInsets.all(width * 0.04),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Template Header Row
            Row(
              children: [
                // Template Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.receipt_long,
                    color: isSelected
                        ? AppColors.primaryBlueColor
                        : AppColors.mediumGrey,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),

                // Template Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              text: template.name ?? 'Unknown Template',
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                          if (template.isApplied == true)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: AppText(
                                text: 'Applied',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w600,
                                  Colors.green,
                                ),
                              ),
                            ),
                          if (template.isPremium == true)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: AppText(
                                text: 'Premium',
                                style: appTextStyle(
                                  10,
                                  FontWeight.w600,
                                  Colors.amber.shade700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AppText(
                        text: template.description ?? '',
                        style: appTextStyle(
                          12,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 8),
                      // Paper Size Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: AppText(
                          text: template.paperSize ?? '80mm',
                          style: appTextStyle(
                            11,
                            FontWeight.w600,
                            AppColors.primaryBlueColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection Indicator
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected
                      ? AppColors.primaryBlueColor
                      : AppColors.mediumGrey,
                  size: 28,
                ),
              ],
            ),

            // Feature Tags (when selected)
            if (isSelected) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Display Options
              _buildSectionHeader('Display Options'),
              const SizedBox(height: 12),

              // Toggle options in a more compact grid
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'Logo',
                    Icons.image,
                    _showLogo,
                    (v) => setState(() => _showLogo = v),
                  ),
                  _buildCompactToggle(
                    'QR Code',
                    Icons.qr_code,
                    _showQrCode,
                    (v) => setState(() => _showQrCode = v),
                  ),
                  _buildCompactToggle(
                    'Barcode',
                    Icons.view_week,
                    _showBarcode,
                    (v) => setState(() => _showBarcode = v),
                  ),
                  _buildCompactToggle(
                    'Savings',
                    Icons.savings,
                    _showSavings,
                    (v) => setState(() => _showSavings = v),
                  ),
                  _buildCompactToggle(
                    'Amount in Words',
                    Icons.text_fields,
                    _showAmountInWords,
                    (v) => setState(() => _showAmountInWords = v),
                  ),
                  _buildCompactToggle(
                    'Cash Received',
                    Icons.payments,
                    _showCashReceived,
                    (v) => setState(() => _showCashReceived = v),
                  ),
                  _buildCompactToggle(
                    'Balance Given',
                    Icons.account_balance_wallet,
                    _showBalanceGiven,
                    (v) => setState(() => _showBalanceGiven = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Header Settings
              _buildSectionHeader('Header Settings'),
              const SizedBox(height: 8),
              AppText(
                text: 'Choose which header details to show on the receipt',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'Store Name',
                    Icons.store,
                    _showStoreName,
                    (v) => setState(() => _showStoreName = v),
                  ),
                  _buildCompactToggle(
                    'Store Address',
                    Icons.location_on,
                    _showStoreAddress,
                    (v) => setState(() => _showStoreAddress = v),
                  ),
                  _buildCompactToggle(
                    'Store Phone',
                    Icons.phone,
                    _showStorePhone,
                    (v) => setState(() => _showStorePhone = v),
                  ),
                  _buildCompactToggle(
                    'GST Number',
                    Icons.numbers,
                    _showGstNumber,
                    (v) => setState(() => _showGstNumber = v),
                  ),
                  _buildCompactToggle(
                    'Customer Name',
                    Icons.person,
                    _showCustomerName,
                    (v) => setState(() => _showCustomerName = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Item Columns Section
              _buildSectionHeader('Item Columns'),
              const SizedBox(height: 8),
              AppText(
                text: 'Choose which columns to show for each item',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'HSN',
                    Icons.tag,
                    _showItemHsn,
                    (v) => setState(() => _showItemHsn = v),
                  ),
                  _buildCompactToggle(
                    'MRP',
                    Icons.local_offer,
                    _showItemMrp,
                    (v) => setState(() => _showItemMrp = v),
                  ),
                  _buildCompactToggle(
                    'Rate',
                    Icons.price_change,
                    _showItemRate,
                    (v) => setState(() => _showItemRate = v),
                  ),
                  _buildCompactToggle(
                    'Total',
                    Icons.calculate,
                    _showItemTotal,
                    (v) => setState(() => _showItemTotal = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Footer Messages
              _buildSectionHeader('Footer Messages'),
              const SizedBox(height: 12),

              // Thank You Message
              _buildCompactTextField('Thank You Message', _thankYouController),
              const SizedBox(height: 10),

              // Custom Message
              _buildCompactTextField(
                'Custom Message (Optional)',
                _customMessageController,
              ),
              const SizedBox(height: 10),

              // Return Policy Toggle and Text
              _buildCompactToggle(
                'Return Policy',
                Icons.policy,
                _showReturnPolicy,
                (v) => setState(() => _showReturnPolicy = v),
              ),
              if (_showReturnPolicy) ...[
                const SizedBox(height: 10),
                _buildCompactTextField(
                  'Return Policy Text',
                  _returnPolicyController,
                ),
              ],

              const SizedBox(height: 16),

              // Preview Button
              Center(
                child: GestureDetector(
                  onTap: () => _showPreviewDialog(_currentCustomizedTemplate),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.preview,
                          color: Colors.green.shade700,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        AppText(
                          text: 'Preview',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Show feature chips when not selected
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (settings?.showLogo == true)
                    _buildFeatureChipWithState('Logo', Icons.image, true),
                  _buildFeatureChipWithState(
                    'QR Code',
                    Icons.qr_code,
                    settings?.showQrCode ?? false,
                  ),
                  _buildFeatureChipWithState(
                    'Barcode',
                    Icons.view_week,
                    settings?.showBarcode ?? true,
                  ),
                  _buildFeatureChipWithState(
                    'Tax',
                    Icons.receipt,
                    settings?.showTaxBreakdown ?? false,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureTag(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.mediumGrey),
          const SizedBox(width: 4),
          AppText(
            text: label,
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateCard(
    ReceiptTemplateModel template,
    bool isSelected,
    double width,
    double height,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          if (_selectedTemplateId == template.id) {
            // Already selected, do nothing (keep expanded)
            return;
          }
          _selectedTemplateId = template.id;
          // Sync custom options with the selected template's defaults
          _showQrCode = template.showQrCode;
          _showBarcode = template.showBarcode;
          _showSavings = template.showSavings;
          _showMrp = template.showMrp;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: EdgeInsets.only(bottom: height * 0.02),
        padding: EdgeInsets.all(width * 0.04),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryBlueColor
                : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Template Header Row
            Row(
              children: [
                // Template Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryBlueColor.withOpacity(0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.receipt_long,
                    color: isSelected
                        ? AppColors.primaryBlueColor
                        : AppColors.mediumGrey,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),

                // Template Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              text: template.name,
                              style: appTextStyle(
                                16,
                                FontWeight.w600,
                                AppColors.primaryTextColor,
                              ),
                            ),
                          ),
                          // Paper size badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: template.paperSize == ReceiptPaperSize.mm58
                                  ? Colors.orange.shade100
                                  : Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: AppText(
                              text: template.paperSize.value,
                              style: appTextStyle(
                                11,
                                FontWeight.w600,
                                template.paperSize == ReceiptPaperSize.mm58
                                    ? Colors.orange.shade700
                                    : Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AppText(
                        text: template.description,
                        style: appTextStyle(
                          13,
                          FontWeight.w400,
                          AppColors.mediumGrey,
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection indicator
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected
                      ? AppColors.primaryBlueColor
                      : Colors.grey.shade400,
                  size: 24,
                ),
              ],
            ),

            // Expandable Customization Section (only when selected)
            if (isSelected) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // Display Options
              _buildSectionHeader('Display Options'),
              const SizedBox(height: 12),

              // Toggle options in a more compact grid
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'Logo',
                    Icons.image,
                    _showLogo,
                    (v) => setState(() => _showLogo = v),
                  ),
                  _buildCompactToggle(
                    'QR Code',
                    Icons.qr_code,
                    _showQrCode,
                    (v) => setState(() => _showQrCode = v),
                  ),
                  _buildCompactToggle(
                    'Barcode',
                    Icons.view_week,
                    _showBarcode,
                    (v) => setState(() => _showBarcode = v),
                  ),
                  _buildCompactToggle(
                    'Savings',
                    Icons.savings,
                    _showSavings,
                    (v) => setState(() => _showSavings = v),
                  ),
                  _buildCompactToggle(
                    'Amount in Words',
                    Icons.text_fields,
                    _showAmountInWords,
                    (v) => setState(() => _showAmountInWords = v),
                  ),
                  _buildCompactToggle(
                    'Cash Received',
                    Icons.payments,
                    _showCashReceived,
                    (v) => setState(() => _showCashReceived = v),
                  ),
                  _buildCompactToggle(
                    'Balance Given',
                    Icons.account_balance_wallet,
                    _showBalanceGiven,
                    (v) => setState(() => _showBalanceGiven = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Header Settings
              _buildSectionHeader('Header Settings'),
              const SizedBox(height: 8),
              AppText(
                text: 'Choose which header details to show on the receipt',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'Store Name',
                    Icons.store,
                    _showStoreName,
                    (v) => setState(() => _showStoreName = v),
                  ),
                  _buildCompactToggle(
                    'Store Address',
                    Icons.location_on,
                    _showStoreAddress,
                    (v) => setState(() => _showStoreAddress = v),
                  ),
                  _buildCompactToggle(
                    'Store Phone',
                    Icons.phone,
                    _showStorePhone,
                    (v) => setState(() => _showStorePhone = v),
                  ),
                  _buildCompactToggle(
                    'GST Number',
                    Icons.numbers,
                    _showGstNumber,
                    (v) => setState(() => _showGstNumber = v),
                  ),
                  _buildCompactToggle(
                    'Customer Name',
                    Icons.person,
                    _showCustomerName,
                    (v) => setState(() => _showCustomerName = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Item Columns Section
              _buildSectionHeader('Item Columns'),
              const SizedBox(height: 8),
              AppText(
                text: 'Choose which columns to show for each item',
                style: appTextStyle(11, FontWeight.w400, AppColors.mediumGrey),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildCompactToggle(
                    'HSN',
                    Icons.tag,
                    _showItemHsn,
                    (v) => setState(() => _showItemHsn = v),
                  ),
                  _buildCompactToggle(
                    'MRP',
                    Icons.local_offer,
                    _showItemMrp,
                    (v) => setState(() => _showItemMrp = v),
                  ),
                  _buildCompactToggle(
                    'Rate',
                    Icons.price_change,
                    _showItemRate,
                    (v) => setState(() => _showItemRate = v),
                  ),
                  _buildCompactToggle(
                    'Total',
                    Icons.calculate,
                    _showItemTotal,
                    (v) => setState(() => _showItemTotal = v),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Footer Messages
              _buildSectionHeader('Footer Messages'),
              const SizedBox(height: 12),

              // Thank You Message
              _buildCompactTextField('Thank You Message', _thankYouController),
              const SizedBox(height: 10),

              // Custom Message
              _buildCompactTextField(
                'Custom Message (Optional)',
                _customMessageController,
              ),
              const SizedBox(height: 10),

              // Return Policy Toggle and Text
              _buildCompactToggle(
                'Return Policy',
                Icons.policy,
                _showReturnPolicy,
                (v) => setState(() => _showReturnPolicy = v),
              ),
              if (_showReturnPolicy) ...[
                const SizedBox(height: 10),
                _buildCompactTextField(
                  'Return Policy Text',
                  _returnPolicyController,
                ),
              ],

              const SizedBox(height: 16),

              // Preview Button
              Center(
                child: GestureDetector(
                  onTap: () => _showPreviewDialog(_currentCustomizedTemplate),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.preview,
                          color: Colors.green.shade700,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        AppText(
                          text: 'Preview',
                          style: appTextStyle(
                            13,
                            FontWeight.w600,
                            Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Show feature chips when not selected
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFeatureChipWithState(
                    'Logo',
                    Icons.image,
                    template.showLogo,
                  ),
                  _buildFeatureChipWithState(
                    'QR Code',
                    Icons.qr_code,
                    template.showQrCode,
                  ),
                  _buildFeatureChipWithState(
                    'Barcode',
                    Icons.view_week,
                    template.showBarcode,
                  ),
                  _buildFeatureChipWithState(
                    'Tax',
                    Icons.receipt,
                    template.showTaxBreakdown,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCompactToggle(
    String label,
    IconData icon,
    bool value,
    Function(bool) onChanged,
  ) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: value
              ? AppColors.primaryBlueColor.withOpacity(0.1)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value ? AppColors.primaryBlueColor : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: value ? AppColors.primaryBlueColor : AppColors.mediumGrey,
            ),
            const SizedBox(width: 6),
            AppText(
              text: label,
              style: appTextStyle(
                12,
                FontWeight.w500,
                value ? AppColors.primaryBlueColor : AppColors.mediumGrey,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              value ? Icons.check_box : Icons.check_box_outline_blank,
              size: 18,
              color: value ? AppColors.primaryBlueColor : AppColors.mediumGrey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactTextField(String hint, TextEditingController controller) {
    return TextField(
      controller: controller,
      style: appTextStyle(13, FontWeight.w400, AppColors.primaryTextColor),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: appTextStyle(12, FontWeight.w400, AppColors.mediumGrey),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryBlueColor, width: 1.5),
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildFeatureChipWithState(
    String label,
    IconData icon,
    bool isEnabled,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isEnabled ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isEnabled ? Colors.green.shade300 : Colors.grey.shade300,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isEnabled ? Colors.green.shade700 : Colors.grey.shade400,
          ),
          const SizedBox(width: 4),
          AppText(
            text: label,
            style: appTextStyle(
              11,
              FontWeight.w500,
              isEnabled ? Colors.green.shade700 : Colors.grey.shade400,
            ),
          ),
          if (isEnabled) ...[
            const SizedBox(width: 4),
            Icon(Icons.check_circle, size: 12, color: Colors.green.shade700),
          ],
        ],
      ),
    );
  }

  Widget _buildFeatureChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.mediumGrey),
          const SizedBox(width: 4),
          AppText(
            text: label,
            style: appTextStyle(11, FontWeight.w500, AppColors.mediumGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildApplyButton(double width, double height) {
    return Container(
      padding: EdgeInsets.all(width * 0.04),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () async {
          if (_selectedTemplateId != null) {
            await _saveSelectedTemplate();
          }
        },
        child: Container(
          width: width,
          padding: EdgeInsets.symmetric(vertical: height * 0.018),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: AppText(
              text: 'Apply Template',
              style: appTextStyle(16, FontWeight.w600, Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  void _showPreviewDialog(ReceiptTemplateModel template) {
    showDialog(
      context: context,
      builder: (context) => ReceiptPreviewDialog(
        template: template,
        showAmountInWords: _showAmountInWords,
        showCashReceived: _showCashReceived,
        showBalanceGiven: _showBalanceGiven,
        showItemMrp: _showItemMrp,
        showItemRate: _showItemRate,
        showItemTotal: _showItemTotal,
        showItemHsn: _showItemHsn,
      ),
    );
  }
}

/// Dialog to preview receipt template
class ReceiptPreviewDialog extends StatelessWidget {
  final ReceiptTemplateModel template;
  final bool showAmountInWords;
  final bool showCashReceived;
  final bool showBalanceGiven;
  final bool showItemMrp;
  final bool showItemRate;
  final bool showItemTotal;
  final bool showItemHsn;

  const ReceiptPreviewDialog({
    super.key,
    required this.template,
    this.showAmountInWords = false,
    this.showCashReceived = false,
    this.showBalanceGiven = false,
    this.showItemMrp = true,
    this.showItemRate = true,
    this.showItemTotal = true,
    this.showItemHsn = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // Calculate preview width based on paper size
    final previewWidth = template.paperSize == ReceiptPaperSize.mm58
        ? width * 0.6
        : width * 0.75;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: previewWidth,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlueColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    text: 'Receipt Preview',
                    style: appTextStyle(14, FontWeight.w600, Colors.white),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // Receipt Preview
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _buildReceiptPreview(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptPreview() {
    final fontSize = template.paperSize == ReceiptPaperSize.mm58 ? 9.0 : 10.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Store Name
        if (template.header.showStoreName)
          Text(
            'BILLEX STORE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: fontSize + 2,
              fontWeight: FontWeight.bold,
            ),
          ),

        // Address
        if (template.header.showStoreAddress)
          Text(
            '123 Main Street, City',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
          ),

        // Phone
        if (template.header.showStorePhone)
          Text(
            'Tel: +91 98765 43210',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
          ),

        // GST
        if (template.header.showGstNumber)
          Text(
            'GSTIN: 33AABCT1234E1ZH',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
          ),

        const SizedBox(height: 4),
        Text(
          '--- TAX INVOICE ---',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),

        // Invoice details
        _buildRow('Bill No:', 'INV001', fontSize),
        _buildRow('Date:', '01/02/2026 10:30', fontSize),
        if (template.header.showCustomerName)
          _buildRow('Customer:', 'John Doe', fontSize),

        const Divider(height: 8, color: Colors.black),

        // Items header - dynamic based on selected columns
        Text(
          _buildItemsHeader(),
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Divider(height: 8, color: Colors.grey),

        // Sample items with dynamic columns (includes a long name example)
        _buildSampleItem('Bread', '19051000', 2, 120.0, 100.0, 200.0, fontSize),
        _buildSampleItem(
          'Chocolate Cake Premium',
          '18069000',
          1,
          180.0,
          150.0,
          150.0,
          fontSize,
        ),
        _buildSampleItem(
          'Milk 500ml',
          '04011000',
          3,
          180.0,
          150.0,
          450.0,
          fontSize,
        ),

        const Divider(height: 8, color: Colors.grey),

        // Totals
        if (template.showMrp) _buildRow('Total MRP:', 'Rs.900.00', fontSize),
        _buildRow('Subtotal:', 'Rs.677.97', fontSize),
        if (template.showTaxBreakdown) ...[
          _buildRow('CGST (9%):', 'Rs.61.02', fontSize),
          _buildRow('SGST (9%):', 'Rs.61.01', fontSize),
        ],

        const Divider(height: 8, color: Colors.black),

        _buildRow('TOTAL:', 'Rs.800.00', fontSize + 2, isBold: true),

        // Amount in Words
        if (showAmountInWords) ...[
          const SizedBox(height: 4),
          Text(
            'Rupees Eight Hundred Only',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: fontSize,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],

        if (template.showSavings) ...[
          const SizedBox(height: 4),
          Text(
            '*** You Saved Rs.100.00! ***',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],

        const SizedBox(height: 4),
        _buildRow('Payment:', 'Cash', fontSize),

        // Cash Received and Balance Given
        if (showCashReceived)
          _buildRow('Cash Received:', 'Rs.1000.00', fontSize),
        if (showBalanceGiven)
          _buildRow('Balance Given:', 'Rs.200.00', fontSize),

        const Divider(height: 8, color: Colors.black),

        // Barcode
        if (template.showBarcode) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                // Real barcode using barcode_widget
                // Format: STORECODE-BILLNO-DDMMYY-TOTAL
                BarcodeWidget(
                  barcode: Barcode.code128(),
                  data: 'BLX-INV001-020226-800',
                  width: 150,
                  height: 50,
                  drawText: false,
                ),
                const SizedBox(height: 4),
                Text(
                  'BLX-INV001-020226-800',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontSize: fontSize - 1,
                  ),
                ),
                Text(
                  'Store-Bill-Date-Total',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontSize: fontSize - 2,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],

        // QR Code
        if (template.showQrCode) ...[
          const SizedBox(height: 8),
          Center(
            child: QrImageView(
              data: 'upi://pay?pa=store@upi&pn=BillexStore&am=800.00',
              version: QrVersions.auto,
              size: 80,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Scan for UPI Payment',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize - 1),
          ),
        ],

        const SizedBox(height: 8),

        // Return Policy
        if (template.footer.showReturnPolicy) ...[
          const Divider(height: 8, color: Colors.grey),
          Text(
            'RETURN POLICY:',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            template.footer.returnPolicyText ??
                'Returns accepted within 7 days with receipt.',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize - 1),
          ),
          const SizedBox(height: 4),
        ],

        // Custom Message
        if (template.footer.customMessage != null &&
            template.footer.customMessage!.isNotEmpty) ...[
          const Divider(height: 8, color: Colors.grey),
          Text(
            template.footer.customMessage!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: fontSize,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 4),
        ],

        // Thank You Message
        if (template.footer.showThankYouMessage)
          Text(
            template.footer.thankYouMessage ?? 'Thank you!',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
          ),
      ],
    );
  }

  Widget _buildRow(
    String label,
    String value,
    double fontSize, {
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  // Column widths for proper alignment
  static const int _colItem = 12;
  static const int _colHsn = 8;
  static const int _colQty = 4;
  static const int _colMrp = 6;
  static const int _colRate = 6;
  static const int _colAmt = 7;

  /// Build dynamic items header based on selected columns
  String _buildItemsHeader() {
    StringBuffer header = StringBuffer();
    header.write('ITEM'.padRight(_colItem));
    if (showItemHsn) header.write('HSN'.padLeft(_colHsn));
    header.write('QTY'.padLeft(_colQty));
    if (showItemMrp) header.write('MRP'.padLeft(_colMrp));
    if (showItemRate) header.write('RATE'.padLeft(_colRate));
    if (showItemTotal) header.write('AMT'.padLeft(_colAmt));
    return header.toString();
  }

  /// Wrap text to multiple lines with max width
  List<String> _wrapText(String text, int maxWidth) {
    List<String> lines = [];
    List<String> words = text.split(' ');
    String currentLine = '';

    for (String word in words) {
      if (currentLine.isEmpty) {
        if (word.length <= maxWidth) {
          currentLine = word;
        } else {
          // Word is longer than max width, split it
          for (int i = 0; i < word.length; i += maxWidth) {
            int end = (i + maxWidth < word.length) ? i + maxWidth : word.length;
            lines.add(word.substring(i, end));
          }
        }
      } else if ((currentLine.length + 1 + word.length) <= maxWidth) {
        currentLine = '$currentLine $word';
      } else {
        lines.add(currentLine);
        if (word.length <= maxWidth) {
          currentLine = word;
        } else {
          // Word is longer than max width, split it
          for (int i = 0; i < word.length; i += maxWidth) {
            int end = (i + maxWidth < word.length) ? i + maxWidth : word.length;
            lines.add(word.substring(i, end));
          }
          currentLine = '';
        }
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines.isEmpty ? [''] : lines;
  }

  /// Build a sample item row with dynamic columns
  /// Long product names are wrapped within the item column
  Widget _buildSampleItem(
    String name,
    String hsn,
    int qty,
    double mrp,
    double rate,
    double total,
    double fontSize,
  ) {
    final int maxNameWidth = _colItem - 1;

    // Wrap long names to multiple lines
    List<String> nameLines = _wrapText(name, maxNameWidth);

    // Build the values row (first line with values, rest are name continuation)
    StringBuffer firstRow = StringBuffer();
    firstRow.write(nameLines[0].padRight(_colItem));
    if (showItemHsn) firstRow.write(hsn.padLeft(_colHsn));
    firstRow.write(qty.toString().padLeft(_colQty));
    if (showItemMrp) firstRow.write(mrp.toStringAsFixed(0).padLeft(_colMrp));
    if (showItemRate) firstRow.write(rate.toStringAsFixed(0).padLeft(_colRate));
    if (showItemTotal)
      firstRow.write(total.toStringAsFixed(0).padLeft(_colAmt));

    if (nameLines.length == 1) {
      // Single line - name fits
      return Text(
        firstRow.toString(),
        style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
      );
    } else {
      // Multiple lines - show name lines first, then values on last line
      List<Widget> rows = [];

      // First show all name lines except the last one
      for (int i = 0; i < nameLines.length - 1; i++) {
        rows.add(
          Text(
            nameLines[i].padRight(_colItem),
            style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
          ),
        );
      }

      // Last name line with values
      StringBuffer lastRow = StringBuffer();
      lastRow.write(nameLines.last.padRight(_colItem));
      if (showItemHsn) lastRow.write(hsn.padLeft(_colHsn));
      lastRow.write(qty.toString().padLeft(_colQty));
      if (showItemMrp) lastRow.write(mrp.toStringAsFixed(0).padLeft(_colMrp));
      if (showItemRate)
        lastRow.write(rate.toStringAsFixed(0).padLeft(_colRate));
      if (showItemTotal)
        lastRow.write(total.toStringAsFixed(0).padLeft(_colAmt));

      rows.add(
        Text(
          lastRow.toString(),
          style: TextStyle(fontFamily: 'Courier', fontSize: fontSize),
        ),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      );
    }
  }
}
