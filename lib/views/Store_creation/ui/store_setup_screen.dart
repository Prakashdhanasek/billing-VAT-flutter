import 'package:accounting_flutter/utils/secure_storage.dart';
import 'package:accounting_flutter/views/Store_creation/controller/store_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/custom_button.dart';
import 'package:accounting_flutter/widgets/CustomRequiredTextField.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:provider/provider.dart';

class StoreSetupScreen extends StatefulWidget {
  final String? adminId;

  const StoreSetupScreen({super.key, this.adminId});

  @override
  State<StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends State<StoreSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _storeNameController = TextEditingController();

  @override
  void dispose() {
    _storeNameController.dispose();
    super.dispose();
  }

  Future<void> _completeSetup() async {
    if (!_formKey.currentState!.validate()) return;

    final storeName = _storeNameController.text.trim();

    // Hardcoded branch with branchName = storeName
    final branches = [
      {
        'branchName': storeName,
      },
    ];

    final provider = Provider.of<StoreController>(context, listen: false);

    bool success = await provider.createStoreWithBranches(
      context: context,
      adminId: widget.adminId ?? '',
      storeName: storeName,
      branches: branches,
    );

    if (success) {
      // Logout and clear tokens
      await SecureStorage.deleteAllTokens();

      // Navigate to login screen
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Store Setup',
        showBackButton: false,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.06),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Store icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlueColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.store,
                      size: 40,
                      color: AppColors.primaryBlueColor,
                    ),
                  ),
                  SizedBox(height: height * 0.025),

                  AppText(
                    text: 'Create Your Store',
                    style: appTextStyle(20, FontWeight.w700, AppColors.primaryTextColor),
                  ),
                  SizedBox(height: height * 0.008),
                  AppText(
                    text: 'Enter your store name to get started',
                    style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
                  ),
                  SizedBox(height: height * 0.04),

                  CustomTextFieldWidget(
                    controller: _storeNameController,
                    labelText: 'Store Name',
                    hintText: 'Enter store name',
                    isRequired: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'Store name is required';
                      return null;
                    },
                  ),
                  SizedBox(height: height * 0.04),

                  CustomButton(
                    title: 'Create Store',
                    onTap: _completeSetup,
                    backgroundColor: AppColors.primaryBlueColor,
                    borderRadius: 8,
                    textColor: AppColors.whiteColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
