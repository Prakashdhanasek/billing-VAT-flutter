import 'dart:io';

import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/forgot_password_screen.dart';
import 'package:accounting_flutter/views/authentication_screens/ios_unified_login_screen.dart';
import 'package:accounting_flutter/views/authentication_screens/sign_up_screen.dart';
import 'package:accounting_flutter/views/bottom_navigation_bar/bottom_navigation_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_assets.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_fields.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  ValueNotifier<bool> isPasswordVisible = ValueNotifier(true);
  final formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _openWhatsApp() async {
    const phone = '917593935000';
    const message = 'Hi, I need help with Interface 360° app. ';
    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildWhatsAppSupportRow() {
    return SafeArea(
      child: GestureDetector(
        onTap: _openWhatsApp,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
         
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/auth_assets/whatsapp.png',
                width: 20,
                height: 20,
              ),
              const SizedBox(width: 8),
              AppText(
                text: 'Need help? ',
                style: appTextStyle(13, FontWeight.w500, AppColors.hintTextColor),
              ),
              AppText(
                text: 'Chat with us on WhatsApp',
                style: appTextStyle(13, FontWeight.w600, const Color(0xFF25D366)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // On iOS, use the unified phone-first login flow (no separate Sign Up screen)
    if (Platform.isIOS) {
      return const IosUnifiedLoginScreen();
    }

    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      resizeToAvoidBottomInset: true,
      extendBody: true,
      bottomNavigationBar: _buildWhatsAppSupportRow(),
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
                // Top Section: Logo & Welcome Text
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
                            text: "Welcome Back!",
                            style: appTextStyle(
                              20,
                              FontWeight.w600,
                              AppColors.whiteColor,
                            ),
                          ),
                          SizedBox(height: height * 0.01),
                          AppText(
                            text:
                                "Manage your billing and inventory\nwith ease.",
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
                      // "Login" Title with Underline
                      Row(
                        children: [
                          AppText(
                            text: "Logi",
                            style: appTextStyle(
                              18,
                              FontWeight.w700,
                              AppColors.blackColor,
                            ),
                          ),
                          AppText(
                            text: "n",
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
                      // Text Fields
                      CustomTextField(
                        controller: _phoneController,
                        hintText: "Phone Number",
                        suffixIcon: Icon(
                          Icons.phone_outlined,
                          color: AppColors.primaryBlueColor,
                          size: 22,
                        ),
                        fillColor: AppColors.fieldColor,
                        type: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter your phone number";
                          } else if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                            return "Phone number must be exactly 10 digits";
                          }
                          return null;
                        },
                      ),

                  ValueListenableBuilder(
                    valueListenable: isPasswordVisible,
                    builder: (context, value, child) => CustomTextField(
                      controller: _passwordController,
                      hintText: "Password",
                      suffixIcon: GestureDetector(
                        onTap: () {
                          isPasswordVisible.value = !isPasswordVisible.value;
                        },
                        child: Icon(
                          isPasswordVisible.value
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.primaryBlueColor,
                          size: 22,
                        ),
                      ),
                      fillColor: AppColors.fieldColor,
                      obscureText: isPasswordVisible.value,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Please enter your password";
                        } else if (value.length < 6) {
                          return "Password must be at least 6 characters";
                        }
                        return null;
                      },
                    ),
                  ),

                      // Forgot Password
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AppText(
                              text: "Forgot Password?",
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

                      // Login Button
                      CustomButton(
                        title: "Login",
                        textColor: AppColors.whiteColor,
                        onTap: () {
                          if (formKey.currentState!.validate()) {
                            final authController = Provider.of<AuthController>(
                              context,
                              listen: false,
                            );
                            authController.loginAccount(
                              phoneNumber: _phoneController.text.trim(),
                              password: _passwordController.text,
                              rememberMe: false,
                              context: context,
                            );
                          }
                        },
                      ),

                       // Sign Up Link
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignUpScreen(),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppText(
                              text: "New here? ",
                              style: appTextStyle(
                                13,
                                FontWeight.w500,
                                AppColors.hintTextColor,
                              ),
                            ),
                            AppText(
                              text: "Create an Account",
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
