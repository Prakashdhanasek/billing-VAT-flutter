import 'dart:async';

import 'package:accounting_flutter/views/authentication_screens/controller/auth_controller.dart';
import 'package:accounting_flutter/views/authentication_screens/forgot_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_assets.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_fields.dart';
import '../../widgets/notify_snackbar.dart';

enum _LoginStep { phone, password, otp, newUser, chooseFlow }

class IosUnifiedLoginScreen extends StatefulWidget {
  const IosUnifiedLoginScreen({super.key});

  @override
  State<IosUnifiedLoginScreen> createState() => _IosUnifiedLoginScreenState();
}

class _IosUnifiedLoginScreenState extends State<IosUnifiedLoginScreen> {
  _LoginStep _currentStep = _LoginStep.phone;
  final _phoneFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _otpVerifyFormKey = GlobalKey<FormState>();
  final _newUserFormKey = GlobalKey<FormState>();

  // Phone step
  final _phoneController = TextEditingController();

  // Password step
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  // New user step
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpVerifyController = TextEditingController();
  final _referralCodeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _otpSent = false;
  bool _isSendingOtp = false;
  Timer? _otpTimer;
  int _otpCountdown = 0;

  @override
  void dispose() {
    _otpTimer?.cancel();
    _phoneController.dispose();
    _passwordController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _otpVerifyController.dispose();
    _referralCodeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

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

  Future<void> _onPhoneContinue() async {
    if (!_phoneFormKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final authController = context.read<AuthController>();

    final result = await authController.checkPhoneExists(
      context: context,
      phone: phone,
    );

    if (!mounted) return;

    if (result != null && result['success'] == true) {
      // Existing user — go to password step (current flow)
      setState(() => _currentStep = _LoginStep.password);
    } else if (result != null && result['success'] == false) {
      // OTP sent — show snackbar and go to OTP verification step
      final message = result['message']?.toString() ?? 'OTP sent successfully';
      NotifySnackBar.show(message, SnackBarType.Success);
      _otpVerifyController.clear();
      setState(() => _currentStep = _LoginStep.otp);
    } else {
      // API not available — go directly to password step
      setState(() => _currentStep = _LoginStep.password);
    }
  }

  Future<void> _onVerifyOtp() async {
    if (!_otpVerifyFormKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final otp = _otpVerifyController.text.trim();
    final authController = context.read<AuthController>();

    final result = await authController.verifyIosLoginOtp(
      context: context,
      phone: phone,
      otp: otp,
    );

    if (!mounted) return;

    if (result != null && result['success'] == true) {
      // OTP verified — show support contact dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            icon: const Icon(Icons.support_agent_rounded, size: 48, color: AppColors.primaryBlueColor),
            title: const Text('Thank You!'),
            content: const Text(
              'Your OTP has been verified successfully.\n\n'
              'Our support team will contact you shortly.',
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _otpVerifyController.clear();
                  setState(() => _currentStep = _LoginStep.phone);
                },
                child: Text(
                  'OK',
                  style: appTextStyle(15, FontWeight.w600, AppColors.primaryBlueColor),
                ),
              ),
            ],
          ),
        );
      }
    } else if (result != null) {
      NotifySnackBar.show(result['message'] ?? 'OTP verification failed', SnackBarType.Fail);
    } else {
      NotifySnackBar.show('OTP verification failed. Please try again.', SnackBarType.Fail);
    }
  }

  Future<void> _onLogin() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    final authController = context.read<AuthController>();
    authController.loginAccount(
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text,
      rememberMe: false,
      context: context,
    );
  }

  Future<void> _sendOtp() async {
    final fullName = _fullNameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    if (fullName.isEmpty) {
      NotifySnackBar.show('Please enter your full name', SnackBarType.Fail);
      return;
    }
    if (email.isEmpty || !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      NotifySnackBar.show('Please enter a valid email', SnackBarType.Fail);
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

  Future<void> _onNewUserSubmit() async {
    if (!_newUserFormKey.currentState!.validate()) return;

    final authController = context.read<AuthController>();
    final success = await authController.createUserAndStore(
      context: context,
      fullName: _fullNameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      state: '',
      storeLocation: 'default',
      otp: _otpController.text.trim(),
      password: _newPasswordController.text,
      confirmPassword: _confirmPasswordController.text,
      storeName: _fullNameController.text.trim(),
      referralCode: _referralCodeController.text.trim().isEmpty
          ? null
          : _referralCodeController.text.trim(),
    );

    if (success && mounted) {
      // Auto-login with the credentials just created
      NotifySnackBar.show('Account created! Logging you in...', SnackBarType.Success);
      await authController.loginAccount(
        phoneNumber: _phoneController.text.trim(),
        password: _newPasswordController.text,
        rememberMe: false,
        context: context,
      );
    }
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
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    final bool isCompactHeader = false;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      resizeToAvoidBottomInset: true,
      bottomNavigationBar: _buildWhatsAppSupportRow(),
      body: SingleChildScrollView(
        child: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(AppAssets.loginTheme),
              fit: BoxFit.cover,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Branding
              Padding(
                padding: EdgeInsets.only(
                  top: isCompactHeader ? height * 0.10 : height * 0.18,
                  left: width * 0.05,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Interface ",
                          style: TextStyle(
                            fontSize: isCompactHeader ? 28 : 36,
                            color: AppColors.whiteColor,
                            fontFamily: GoogleFonts.poppins().fontFamily,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        AppText(
                          text: "360°",
                          style: appTextStyle(
                            isCompactHeader ? 28 : 36,
                            FontWeight.w500,
                            AppColors.whiteColor,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: height * (isCompactHeader ? 0.01 : 0.02)),
                    AppText(
                      text: isCompactHeader
                          ? "Let's get you started!"
                          : "Welcome Back!",
                      style: appTextStyle(
                        isCompactHeader ? 18 : 20,
                        FontWeight.w600,
                        AppColors.whiteColor,
                      ),
                    ),
                    SizedBox(height: height * 0.01),
                    AppText(
                      text: isCompactHeader
                          ? "Just a few details to set up\nyour account."
                          : "Manage your billing and inventory\nwith ease.",
                      style: appTextStyle(
                        14,
                        FontWeight.w500,
                        AppColors.whiteColor,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: isCompactHeader ? height * 0.03 : height * 0.095),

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
                  top: 20,
                  bottom: MediaQuery.of(context).padding.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCurrentStep(height, width),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(double height, double width) {
    switch (_currentStep) {
      case _LoginStep.phone:
        return _buildPhoneStep(height, width);
      case _LoginStep.password:
        return _buildPasswordStep(height, width);
      case _LoginStep.otp:
        return _buildOtpStep(height, width);
      case _LoginStep.newUser:
      case _LoginStep.chooseFlow:
        // Registration removed for iOS (Apple Guideline 3.1.1)
        return _buildPhoneStep(height, width);
    }
  }

  // ── Step 1: Phone Entry ───────────────────────────────────────────────
  Widget _buildPhoneStep(double height, double width) {
    return Form(
      key: _phoneFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSectionTitle("Logi", "n", width),
          SizedBox(height: height * 0.02),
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
            textInputFormatter: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Please enter your phone number";
              }
              if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                return "Phone number must be exactly 10 digits";
              }
              return null;
            },
          ),
          SizedBox(height: height * 0.025),
          CustomButton(
            title: "Continue",
            textColor: AppColors.whiteColor,
            onTap: _onPhoneContinue,
          ),
        ],
      ),
    );
  }

  // ── Step 2a: Password (Existing User) ─────────────────────────────────
  Widget _buildPasswordStep(double height, double width) {
    return Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSectionTitle("Logi", "n", width),
          SizedBox(height: height * 0.015),

          // Phone display with Change link
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fieldColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.phone_outlined, color: AppColors.primaryBlueColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _phoneController.text.trim(),
                    style: appTextStyle(14, FontWeight.w500, AppColors.blackColor),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    _passwordController.clear();
                    setState(() => _currentStep = _LoginStep.phone);
                  },
                  child: Text(
                    "Change",
                    style: appTextStyle(13, FontWeight.w600, AppColors.secondaryBlueColor),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: height * 0.015),

          CustomTextField(
            controller: _passwordController,
            hintText: "Password",
            obscureText: _obscurePassword,
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _obscurePassword = !_obscurePassword),
              child: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.primaryBlueColor,
                size: 22,
              ),
            ),
            fillColor: AppColors.fieldColor,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Please enter your password";
              }
              if (value.length < 6) {
                return "Password must be at least 6 characters";
              }
              return null;
            },
          ),

          SizedBox(height: height * 0.01),

          // Forgot Password
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppText(
                  text: "Forgot Password?",
                  style: appTextStyle(13, FontWeight.w500, AppColors.secondaryBlueColor),
                  underline: true,
                ),
              ],
            ),
          ),

          SizedBox(height: height * 0.025),

          CustomButton(
            title: "Login",
            textColor: AppColors.whiteColor,
            onTap: _onLogin,
          ),

        ],
      ),
    );
  }

  // ── Step 2b: OTP Verification ──────────────────────────────────────────
  Widget _buildOtpStep(double height, double width) {
    return Form(
      key: _otpVerifyFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSectionTitle("Verify ", "OTP", width),
          SizedBox(height: height * 0.015),

          // Phone display with Change link
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fieldColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.phone_outlined, color: AppColors.primaryBlueColor, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _phoneController.text.trim(),
                    style: appTextStyle(14, FontWeight.w500, AppColors.blackColor),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    _otpVerifyController.clear();
                    setState(() => _currentStep = _LoginStep.phone);
                  },
                  child: Text(
                    "Change",
                    style: appTextStyle(13, FontWeight.w600, AppColors.secondaryBlueColor),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: height * 0.015),

          AppText(
            text: "Enter the 6-digit OTP sent to your phone number",
            style: appTextStyle(13, FontWeight.w400, AppColors.mediumGrey),
          ),

          SizedBox(height: height * 0.015),

          CustomTextField(
            controller: _otpVerifyController,
            hintText: "Enter OTP",
            type: TextInputType.number,
            fillColor: AppColors.fieldColor,
            maxLength: 6,
            textInputFormatter: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Please enter the OTP";
              }
              if (value.length != 6) {
                return "OTP must be 6 digits";
              }
              return null;
            },
          ),

          SizedBox(height: height * 0.01),

          // Resend OTP
          GestureDetector(
            onTap: () async {
              final phone = _phoneController.text.trim();
              final authController = context.read<AuthController>();
              final result = await authController.checkPhoneExists(
                context: context,
                phone: phone,
              );
              if (!mounted) return;
              if (result != null && result['success'] == false) {
                final message = result['message']?.toString() ?? 'OTP sent successfully';
                NotifySnackBar.show(message, SnackBarType.Success);
              } else {
                NotifySnackBar.show('Failed to resend OTP', SnackBarType.Fail);
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppText(
                  text: "Resend OTP",
                  style: appTextStyle(13, FontWeight.w500, AppColors.secondaryBlueColor),
                  underline: true,
                ),
              ],
            ),
          ),

          SizedBox(height: height * 0.025),

          CustomButton(
            title: "Verify OTP",
            textColor: AppColors.whiteColor,
            onTap: _onVerifyOtp,
          ),
        ],
      ),
    );
  }

  // ── Step 2c: New User Onboarding ──────────────────────────────────────
  Widget _buildNewUserStep(double height, double width) {
    return Form(
      key: _newUserFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSectionTitle("Get ", "Started", width),
          const SizedBox(height: 4),
          AppText(
            text: "We need a few details to set you up",
            style: appTextStyle(13, FontWeight.w400, AppColors.hintTextColor),
          ),
          SizedBox(height: height * 0.015),

          // Full Name
          CustomTextField(
            controller: _fullNameController,
            hintText: "Full Name",
            suffixIcon: Icon(Icons.person_outline, color: AppColors.mediumGrey, size: 20),
            fillColor: AppColors.fieldColor,
            validator: (value) {
              if (value == null || value.isEmpty) return "Please enter your full name";
              return null;
            },
          ),
          SizedBox(height: height * 0.012),

          // Email
          CustomTextField(
            controller: _emailController,
            hintText: "Email",
            suffixIcon: Icon(Icons.email_outlined, color: AppColors.mediumGrey, size: 20),
            fillColor: AppColors.fieldColor,
            type: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.isEmpty) return "Please enter your email";
              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                return "Please enter a valid email";
              }
              return null;
            },
          ),
          SizedBox(height: height * 0.012),

          // Phone (pre-filled) + Send OTP
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CustomTextField(
                  controller: _phoneController,
                  hintText: "Phone Number",
                  readOnly: true,
                  suffixIcon: Icon(Icons.phone_outlined, color: AppColors.mediumGrey, size: 20),
                  fillColor: AppColors.fieldColor,
                  type: TextInputType.phone,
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
                          style: appTextStyle(12, FontWeight.w600, AppColors.whiteColor),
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
            suffixIcon: Icon(Icons.lock_outline, color: AppColors.mediumGrey, size: 20),
            fillColor: AppColors.fieldColor,
            textInputFormatter: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            validator: (value) {
              if (value == null || value.isEmpty) return "Please enter the OTP";
              return null;
            },
          ),
          SizedBox(height: height * 0.012),

          // Referral Code
          CustomTextField(
            controller: _referralCodeController,
            hintText: "Referral Code (Optional)",
            suffixIcon: Icon(Icons.card_giftcard_rounded, color: AppColors.mediumGrey, size: 20),
            fillColor: AppColors.fieldColor,
            textInputFormatter: [LengthLimitingTextInputFormatter(20)],
          ),
          SizedBox(height: height * 0.012),

          // Password
          CustomTextField(
            controller: _newPasswordController,
            hintText: "Password",
            obscureText: _obscureNewPassword,
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
              child: Icon(
                _obscureNewPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.mediumGrey,
                size: 20,
              ),
            ),
            fillColor: AppColors.fieldColor,
            validator: (value) {
              if (value == null || value.isEmpty) return "Please enter a password";
              if (value.length < 6) return "Password must be at least 6 characters";
              if (!RegExp(r'[A-Z]').hasMatch(value)) {
                return "Must include at least one capital letter";
              }
              if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
                return "Must include a symbol (!@#\$%^&*)";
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
              onTap: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
              child: Icon(
                _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: AppColors.mediumGrey,
                size: 20,
              ),
            ),
            fillColor: AppColors.fieldColor,
            validator: (value) {
              if (value == null || value.isEmpty) return "Please confirm your password";
              if (value != _newPasswordController.text) return "Passwords do not match";
              return null;
            },
          ),
          SizedBox(height: height * 0.02),

          CustomButton(
            title: "Get Started",
            textColor: AppColors.whiteColor,
            onTap: _onNewUserSubmit,
          ),

          SizedBox(height: height * 0.015),

          // Already have account link
          GestureDetector(
            onTap: () => setState(() => _currentStep = _LoginStep.password),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppText(
                  text: "Already have an account? ",
                  style: appTextStyle(13, FontWeight.w500, AppColors.hintTextColor),
                ),
                AppText(
                  text: "Login",
                  style: appTextStyle(13, FontWeight.w500, AppColors.secondaryBlueColor),
                  underline: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Fallback: Choose Flow ─────────────────────────────────────────────
  Widget _buildChooseFlowStep(double height, double width) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSectionTitle("Logi", "n", width),
        SizedBox(height: height * 0.015),

        // Phone display
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.fieldColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.phone_outlined, color: AppColors.primaryBlueColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _phoneController.text.trim(),
                  style: appTextStyle(14, FontWeight.w500, AppColors.blackColor),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _currentStep = _LoginStep.phone),
                child: Text(
                  "Change",
                  style: appTextStyle(13, FontWeight.w600, AppColors.secondaryBlueColor),
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: height * 0.03),

        CustomButton(
          title: "I have an account",
          textColor: AppColors.whiteColor,
          onTap: () => setState(() => _currentStep = _LoginStep.password),
        ),

        SizedBox(height: height * 0.015),

        GestureDetector(
          onTap: () => setState(() => _currentStep = _LoginStep.newUser),
          child: Container(
            width: double.infinity,
            height: height * 0.06,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primaryBlueColor, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: AppText(
                text: "Get Started",
                style: appTextStyle(15, FontWeight.w600, AppColors.primaryBlueColor),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Shared title builder ──────────────────────────────────────────────
  Widget _buildSectionTitle(String part1, String part2, double width) {
    return Row(
      children: [
        AppText(
          text: part1,
          style: appTextStyle(18, FontWeight.w700, AppColors.blackColor),
        ),
        AppText(
          text: part2,
          style: appTextStyle(18, FontWeight.w700, AppColors.primaryBlueColor),
        ),
        SizedBox(width: width * 0.008),
        Expanded(
          child: Divider(thickness: 3, color: AppColors.primaryBlueColor),
        ),
      ],
    );
  }
}
