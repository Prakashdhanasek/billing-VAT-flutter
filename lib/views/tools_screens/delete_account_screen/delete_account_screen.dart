import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/utils/app_text.dart';
import 'package:accounting_flutter/utils/app_text_styles.dart';
import 'package:accounting_flutter/helper/logout_helper.dart';
import 'package:accounting_flutter/views/authentication_screens/login_screen.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _isConfirmed = false;
  bool _isLoading = false;

  Future<void> _deleteAccount() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await ApiProvider().delete(
        ApiEndpoint.deleteAccount,
        requiresAuth: true,
      );

      // Successfully processed in the backend or graceful empty return
      if (context.mounted) {
        NotifySnackBar.show(
          "Account deleted successfully.",
          SnackBarType.Success,
        );
        
        await LogoutHelper.resetAllControllers(context);
        
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (context.mounted) {
        NotifySnackBar.show(
          "Failed to delete account. Please try again later.",
          SnackBarType.Fail,
        );
      }
    }
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
            ),
            const SizedBox(width: 12),
            const Text('Delete Permanently?'),
          ],
        ),
        content: const Text(
          'This action cannot be undone. All your data will be permanently removed. Are you sure you want to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: AppColors.mediumGrey),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteAccount();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'Delete Account',
        centerTitle: true,
        callback: () => Navigator.pop(context),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.red),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.04,
                vertical: height * 0.02,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(width * 0.04),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.warning_rounded,
                          color: Colors.red,
                          size: 48,
                        ),
                        SizedBox(height: height * 0.02),
                        AppText(
                          text: 'Danger Zone',
                          style: appTextStyle(20, FontWeight.w700, Colors.red),
                        ),
                        SizedBox(height: height * 0.015),
                        AppText(
                          text: 'You are about to irreversibly delete your account and all associated data. This action cannot be undone.',
                          style: appTextStyle(14, FontWeight.w500, AppColors.mediumGrey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: height * 0.04),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _isConfirmed,
                        onChanged: (val) {
                          setState(() {
                            _isConfirmed = val ?? false;
                          });
                        },
                        activeColor: Colors.red,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10.0),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _isConfirmed = !_isConfirmed;
                              });
                            },
                            child: AppText(
                              text: 'I understand that this action is permanent and cannot be undone.',
                              style: appTextStyle(14, FontWeight.w500, AppColors.primaryTextColor),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: height * 0.04),
                  ElevatedButton(
                    onPressed: _isConfirmed ? _showConfirmationDialog : null,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: height * 0.02),
                      backgroundColor: Colors.red,
                      disabledBackgroundColor: Colors.red.withOpacity(0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: AppText(
                      text: 'Delete Account',
                      style: appTextStyle(16, FontWeight.w700, Colors.white),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
