import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../utils/app_assets.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_fields.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      resizeToAvoidBottomInset: true,
      extendBody: true,
      body: SingleChildScrollView(
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(AppAssets.loginTheme),
              fit: BoxFit.cover,
            ),
          ),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Top Section: Logo & Text
                Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        top: height * 0.18,
                        left: width * 0.05,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                "Interface ",
                                style: TextStyle(
                                  fontSize: 36,
                                  color: AppColors.whiteColor,
                                  fontFamily: GoogleFonts.poppins().fontFamily,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              AppText(
                                text: "360°",
                                style: appTextStyle(
                                  36,
                                  FontWeight.w500,
                                  AppColors.whiteColor,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.02),
                          AppText(
                            text: "Forgot Password?",
                            style: appTextStyle(
                              20,
                              FontWeight.w600,
                              AppColors.whiteColor,
                            ),
                          ),
                          SizedBox(height: height * 0.01),
                          AppText(
                            text:
                                "Enter your email address and we'll\nsend you a reset link.",
                            style: appTextStyle(
                              14,
                              FontWeight.w500,
                              AppColors.whiteColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: height * 0.095),

                // Bottom White Card
                Container(
                  width: double.infinity,
                  height: null,
                  decoration: const BoxDecoration(
                    color: AppColors.whiteColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(25),
                      topRight: Radius.circular(25),
                    ),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: height * 0.015,
                    children: [
                      // Title with Underline
                      Row(
                        children: [
                          AppText(
                            text: "Reset Passwo",
                            style: appTextStyle(
                              18,
                              FontWeight.w700,
                              AppColors.blackColor,
                            ),
                          ),
                          AppText(
                            text: "rd",
                            style: appTextStyle(
                              18,
                              FontWeight.w700,
                              AppColors.primaryBlueColor,
                            ),
                          ),
                          SizedBox(width: width * 0.008),
                          Expanded(
                            child: Divider(
                              thickness: 3,
                              color: AppColors.primaryBlueColor,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: height * 0.005),

                      // Phone Field
                      CustomTextField(
                        controller: _phoneController,
                        hintText: "Phone Number",
                        suffixIcon: Icon(
                          Icons.phone_outlined,
                          color: AppColors.primaryBlueColor,
                          size: 22,
                        ),
                        type: TextInputType.phone,
                        fillColor: AppColors.fieldColor,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter your phone number";
                          } else if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                            return "Phone number must be exactly 10 digits";
                          }
                          return null;
                        },
                      ),

                      SizedBox(height: height * 0.01),

                      // Submit Button
                      CustomButton(
                        title: "Send Reset Link",
                        textColor: AppColors.whiteColor,
                        onTap: () {
                          if (formKey.currentState!.validate()) {
                            final authController = Provider.of<AuthController>(
                              context,
                              listen: false,
                            );
                            authController.forgotPassword(
                              phoneNumber: _phoneController.text.trim(),
                              context: context,
                            );
                          }
                        },
                      ),

                      // Back to Login
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppText(
                              text: "Remember your password? ",
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.hintTextColor,
                              ),
                            ),
                            AppText(
                              text: "Login",
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.secondaryBlueColor,
                              ),
                              underline: true,
                            ),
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
      ),
    );
  }
}
