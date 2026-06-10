import 'dart:async';

import 'package:accounting_flutter/services/install_referrer_service.dart';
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
import 'login_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final formKey = GlobalKey<FormState>();

  // Text Controllers
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _storeLocationController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _referralCodeController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isReferralFromLink = false;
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
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    if (fullName.isEmpty) {
      NotifySnackBar.show('Please enter your Owner Name', SnackBarType.Fail);
      return;
    }
    if (email.isEmpty || !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      NotifySnackBar.show('Please enter a valid email', SnackBarType.Fail);
      return;
    }
    if (phone.isEmpty || phone.length != 10) {
      NotifySnackBar.show('Please enter a valid 10-digit phone number', SnackBarType.Fail);
      return;
    }

    setState(() => _isSendingOtp = true);
    final success = await context.read<AuthController>().sendOtp(
      context: context,
      email: email,
      phone: phone,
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

  @override
  void initState() {
    super.initState();
    _loadInstallReferrer();
  }

  /// Reads the Play Store install referrer and auto-fills the referral code
  /// field if the app was installed through a referral link.
  Future<void> _loadInstallReferrer() async {
    final referralCode = await InstallReferrerService.getReferralCode();
    if (referralCode != null && referralCode.isNotEmpty && mounted) {
      setState(() {
        _referralCodeController.text = referralCode;
        _isReferralFromLink = true;
      });
    }
  }

  @override
  void dispose() {
    _otpTimer?.cancel();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _stateController.dispose();
    _storeLocationController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _storeNameController.dispose();
    _referralCodeController.dispose();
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
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
                          },
                          child: Center(
                            child: CircleAvatar(
                              radius: 25,
                              backgroundColor: AppColors.secondaryBlueColor
                                  .withAlpha(200),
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
                      text: "Create Your Account",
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
                          "Set up your billing application and start tracking \neverything in one place.",
                      style: appTextStyle(
                        14,
                        FontWeight.w500,
                        AppColors.whiteColor,
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.015),

                  // Bottom White Card
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.whiteColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(25),
                        topRight: Radius.circular(25),
                      ),
                    ),
                    padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: MediaQuery.of(context).padding.bottom + 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: height * 0.012,
                      children: [
                        // "Login" Title with Underline
                        Row(
                          children: [
                            AppText(
                              text: "Sign ",
                              style: appTextStyle(
                                18,
                                FontWeight.w700,
                                AppColors.blackColor,
                              ),
                            ),
                            AppText(
                              text: "up",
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

                        // Text Fields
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
                            if (!RegExp(
                              r'^[^@]+@[^@]+\.[^@]+',
                            ).hasMatch(value)) {
                              return "Please enter a valid email";
                            }
                            return null;
                          },
                        ),

                        // Phone Number + Send OTP button
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: _phoneController,
                                hintText: "Phone Number",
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
                                    return "Please enter your phone number";
                                  }
                                  if (value.length != 10) {
                                    return "Phone number must be 10 digits";
                                  }
                                  return null;
                                },
                              ),
                            ),
                            SizedBox(width: width * 0.02),
                            SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: (_isSendingOtp || (_otpSent && _otpCountdown > 0))
                                    ? null
                                    : _sendOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlueColor,
                                  disabledBackgroundColor: AppColors.primaryBlueColor.withOpacity(0.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: EdgeInsets.symmetric(horizontal: width * 0.03),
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
                                            : (_otpSent ? "Resend" : "Send OTP"),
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

                        // OTP field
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

                        CustomTextField(
                          controller: _storeNameController,
                          hintText: "Store Name",
                          suffixIcon: Icon(
                            Icons.store_outlined,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter your store name";
                            }
                            return null;
                          },
                        ),

                        CustomTextField(
                          controller: _stateController,
                          hintText: "State",
                          suffixIcon: Icon(
                            Icons.location_on_outlined,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter your state";
                            }
                            return null;
                          },
                        ),

                        CustomTextField(
                          controller: _storeLocationController,
                          hintText: "Store Location",
                          suffixIcon: Icon(
                            Icons.location_on_outlined,
                            color: AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "Please enter your store location";
                            }
                            return null;
                          },
                        ),

                        CustomTextField(
                          controller: _referralCodeController,
                          hintText: "Referral Code (Optional)",
                          readOnly: _isReferralFromLink,
                          suffixIcon: Icon(
                            _isReferralFromLink
                                ? Icons.verified_rounded
                                : Icons.card_giftcard_rounded,
                            color: _isReferralFromLink
                                ? AppColors.green
                                : AppColors.mediumGrey,
                            size: 20,
                          ),
                          fillColor: AppColors.fieldColor,
                          textInputFormatter: [
                            LengthLimitingTextInputFormatter(20),
                          ],
                        ),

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
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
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
                            if (!RegExp(r'[A-Z]').hasMatch(value)) {
                              return "Password must include at least one capital letter";
                            }
                            if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
                              return "Password must include a symbol (!@#\$%^&*)";
                            }
                            return null;
                          },
                        ),

                        CustomTextField(
                          controller: _confirmPasswordController,
                          hintText: "Confirm Password",
                          obscureText: _obscureConfirmPassword,
                          suffixIcon: GestureDetector(
                            onTap: () {
                              setState(() {
                                _obscureConfirmPassword = !_obscureConfirmPassword;
                              });
                            },
                            child: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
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

                        // Login Button
                        CustomButton(
                          title: "Sign Up",
                          textColor: AppColors.whiteColor,
                          onTap: () async {
                            if (formKey.currentState!.validate()) {
                              final success = await context.read<AuthController>().createUserAndStore(
                                context: context,
                                fullName: _fullNameController.text.trim(),
                                phone: _phoneController.text.trim(),
                                email: _emailController.text.trim(),
                                state: _stateController.text.trim(),
                                storeLocation: _storeLocationController.text.trim(),
                                otp: _otpController.text.trim(),
                                password: _passwordController.text,
                                confirmPassword: _confirmPasswordController.text,
                                storeName: _storeNameController.text.trim(),
                                referralCode: _referralCodeController.text.trim().isEmpty
                                    ? null
                                    : _referralCodeController.text.trim(),
                              );

                              // Navigate to LoginScreen if sign up was successful
                              if (success && mounted) {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                );
                              }
                            }
                          },
                        ),

                        // Sign Up Link
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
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
                                text: "Sign In",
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
