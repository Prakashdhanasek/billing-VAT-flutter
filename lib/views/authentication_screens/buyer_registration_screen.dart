import 'dart:async';

import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../utils/app_assets.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_fields.dart';
import '../../widgets/notify_snackbar.dart';
import 'location_selection_screen.dart';
import 'login_screen.dart';

class BuyerRegistrationScreen extends StatefulWidget {
  const BuyerRegistrationScreen({super.key});

  @override
  State<BuyerRegistrationScreen> createState() =>
      _BuyerRegistrationScreenState();
}

class _BuyerRegistrationScreenState extends State<BuyerRegistrationScreen> {
  final formKey = GlobalKey<FormState>();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _otpSent = false;
  bool _isSendingOtp = false;
  Timer? _otpTimer;
  int _otpCountdown = 0;

  void _startOtpTimer() {
    _otpCountdown = 600;
    _otpTimer?.cancel();
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_otpCountdown <= 0) {
        timer.cancel();
        if (mounted) setState(() {});
      } else {
        _otpCountdown--;
        if (mounted) setState(() {});
      }
    });
  }

  String _formatCountdown(int seconds) {
    final min = (seconds ~/ 60).toString().padLeft(2, '0');
    final sec = (seconds % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  Future<void> _sendOtp() async {
    final fullName = _fullNameController.text.trim();
    final mobile = _mobileController.text.trim();

    if (fullName.isEmpty) {
      NotifySnackBar.show('Please enter your Full Name', SnackBarType.Fail);
      return;
    }
    if (mobile.isEmpty || mobile.length != 10) {
      NotifySnackBar.show(
          'Please enter a valid 10-digit mobile number', SnackBarType.Fail);
      return;
    }

    setState(() => _isSendingOtp = true);
    final success = await context.read<AuthController>().sendBuyerOtp(
          context: context,
          mobileNumber: mobile,
          fullName: fullName,
        );
    if (mounted) {
      setState(() {
        _isSendingOtp = false;
        if (success) {
          _otpSent = true;
          _startOtpTimer();
        }
      });
    }
  }

  Future<void> _register() async {
    if (!formKey.currentState!.validate()) return;

    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password != confirmPassword) {
      NotifySnackBar.show('Passwords do not match', SnackBarType.Fail);
      return;
    }

    final authController =
        Provider.of<AuthController>(context, listen: false);

    final success = await authController.registerBuyer(
      fullName: _fullNameController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      email: _emailController.text.trim(),
      password: password,
      otp: _otpController.text.trim(),
      location: _locationController.text.trim(),
      context: context,
    );

    if (success && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _otpTimer?.cancel();
    _fullNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;
    var width = MediaQuery.of(context).size.width;
    return Scaffold(
      body: Container(
        width: width,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(AppAssets.loginTheme),
            fit: BoxFit.cover,
          ),
        ),
        child: SingleChildScrollView(
          child: SafeArea(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back button
                  Padding(
                    padding: EdgeInsets.only(
                      top: height * 0.02,
                      left: width * 0.03,
                    ),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Material(
                        elevation: 12,
                        shape: const CircleBorder(),
                        color: Colors.transparent,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.pop(context);
                          },
                          child: Center(
                            child: CircleAvatar(
                              radius: 25,
                              backgroundColor:
                                  AppColors.secondaryBlueColor.withAlpha(200),
                              child: Image.asset(AppAssets.backArrow),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                    child: AppText(
                      text: "Buyer Registration",
                      style: appTextStyle(
                        26,
                        FontWeight.w600,
                        AppColors.whiteColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.005),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.04),
                    child: AppText(
                      text:
                          "Register as a buyer to start placing\norders seamlessly.",
                      style: appTextStyle(
                        14,
                        FontWeight.w500,
                        AppColors.whiteColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.015),

                  // White Card
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(25),
                        topRight: Radius.circular(25),
                      ),
                    ),
                    padding: EdgeInsets.only(
                        left: 20,
                        right: 20,
                        top: 16,
                        bottom:
                            MediaQuery.of(context).padding.bottom + 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title row
                        Row(
                          children: [
                            AppText(
                              text: "Registe",
                              style: appTextStyle(
                                18,
                                FontWeight.w700,
                                AppColors.blackColor,
                              ),
                            ),
                            AppText(
                              text: "r",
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

                        SizedBox(height: height * 0.012),

                        // Full Name
                        CustomTextField(
                          controller: _fullNameController,
                          hintText: "Full Name",
                          suffixIcon: Icon(
                            Icons.person_outline,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter your Full Name";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: height * 0.012),

                        // Email
                        CustomTextField(
                          controller: _emailController,
                          hintText: "Email",
                          suffixIcon: Icon(
                            Icons.email_outlined,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter your email";
                            }
                            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+')
                                .hasMatch(value)) {
                              return "Please enter a valid email";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: height * 0.012),

                        // Mobile Number + Send OTP
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: _mobileController,
                                hintText: "Mobile Number",
                                suffixIcon: Icon(
                                  Icons.phone_outlined,
                                  color: AppColors.mediumGrey,
                                  size: 20,
                                ),
                                fillColor: AppColors.fieldColor,
                                type: TextInputType.number,
                                textInputFormatter: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return "Please enter your mobile number";
                                  }
                                  if (value.length != 10) {
                                    return "Mobile number must be 10 digits";
                                  }
                                  return null;
                                },
                              ),
                            ),
                            SizedBox(width: width * 0.02),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: (_isSendingOtp ||
                                        (_otpSent && _otpCountdown > 0))
                                    ? null
                                    : _sendOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlueColor,
                                  disabledBackgroundColor: AppColors
                                      .primaryBlueColor
                                      .withOpacity(0.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: width * 0.03),
                                ),
                                child: _isSendingOtp
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : AppText(
                                        text: (_otpSent && _otpCountdown > 0)
                                            ? _formatCountdown(_otpCountdown)
                                            : (_otpSent
                                                ? "Resend"
                                                : "Send OTP"),
                                        style: appTextStyle(
                                          12,
                                          FontWeight.w600,
                                          AppColors.whiteColor,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: height * 0.012),

                        // OTP
                        CustomTextField(
                          controller: _otpController,
                          hintText: "Enter OTP",
                          type: TextInputType.number,
                          suffixIcon: Icon(
                            Icons.lock_outline,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          textInputFormatter: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter the OTP";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: height * 0.012),

                        // Location
                        GestureDetector(
                          onTap: () async {
                            final result = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const LocationSelectionScreen(),
                              ),
                            );
                            if (result != null && result.isNotEmpty) {
                              _locationController.text = result;
                            }
                          },
                          child: AbsorbPointer(
                            child: CustomTextField(
                              controller: _locationController,
                              hintText: "Location",
                              suffixIcon: Icon(
                                Icons.location_on_outlined,
                                color: AppColors.mediumGrey,
                                size: 20,
                              ),
                              fillColor: AppColors.fieldColor,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Please select your location";
                                }
                                return null;
                              },
                            ),
                          ),
                        ),

                        SizedBox(height: height * 0.012),

                        // Password
                        CustomTextField(
                          controller: _passwordController,
                          hintText: "Password",
                          obscureText: _obscurePassword,
                          suffixIcon: GestureDetector(
                            onTap: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            child: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppColors.mediumGrey,
                              size: 20,
                            ),
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter a password";
                            }
                            if (value.length < 6) {
                              return "Password must be at least 6 characters";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: height * 0.012),

                        // Confirm Password
                        CustomTextField(
                          controller: _confirmPasswordController,
                          hintText: "Confirm Password",
                          obscureText: _obscureConfirmPassword,
                          suffixIcon: GestureDetector(
                            onTap: () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                            child: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: AppColors.mediumGrey,
                              size: 20,
                            ),
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please confirm your password";
                            }
                            if (value != _passwordController.text) {
                              return "Passwords do not match";
                            }
                            return null;
                          },
                        ),

                        SizedBox(height: height * 0.02),

                        // Register Button
                        CustomButton(
                          title: "Register",
                          textColor: AppColors.whiteColor,
                          onTap: _register,
                        ),

                        SizedBox(height: height * 0.015),

                        // Already have account
                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppText(
                                text: "Already have an account? ",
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
      ),
    );
  }
}
