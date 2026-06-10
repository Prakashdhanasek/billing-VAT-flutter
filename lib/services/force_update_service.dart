import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/network/api_endpoint.dart';
import 'package:accounting_flutter/network/api_provider.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ForceUpdateService {
  static const String _playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.cydez.interface360';

  static const String _appStoreUrl =
      'https://apps.apple.com/in/app/interface-360/id6760805585';

  /// Check if a force update is required.
  /// Returns `true` if the user must update (blocks navigation).
  /// Returns `false` if the app is up-to-date or check failed (allow continue).
  static Future<bool> checkForUpdate(BuildContext context) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version; // e.g. "1.0.0"

      log('ForceUpdate: Current app version: $currentVersion');

      final apiProvider = ApiProvider();
      final response = await apiProvider.get(
        '${ApiEndpoint.checkAppVersion}?platform=${Platform.isAndroid ? 'android' : 'ios'}&currentVersion=$currentVersion',
      );

      if (response == null || response is! Map<String, dynamic>) {
        log('ForceUpdate: Invalid response, skipping update check');
        return false;
      }

      final bool forceUpdate = response['forceUpdate'] ?? false;
      final String? minVersion = response['minVersion'];
      final String? latestVersion = response['latestVersion'];
      final String updateMessage = response['updateMessage'] ?? 'This update includes important fixes and new features.';

      log('ForceUpdate: minVersion=$minVersion, latestVersion=$latestVersion, forceUpdate=$forceUpdate');

      if (forceUpdate && minVersion != null) {
        final needsUpdate = _isVersionLower(currentVersion, minVersion);
        if (needsUpdate) {
          log('ForceUpdate: Update required! $currentVersion < $minVersion');
          if (context.mounted) {
            await _showForceUpdateDialog(
              context,
              latestVersion ?? minVersion,
              updateMessage,
            );
          }
          return true;
        }
      }

      return false;
    } catch (e) {
      log('ForceUpdate: Error checking for update: $e');
      // On error, don't block the user
      return false;
    }
  }

  /// Compare two version strings (e.g. "1.0.0" < "1.1.0")
  /// Returns true if [current] is lower than [minimum]
  static bool _isVersionLower(String current, String minimum) {
    try {
      final currentParts = current.split('.').map(int.parse).toList();
      final minimumParts = minimum.split('.').map(int.parse).toList();

      // Pad shorter list with zeros
      while (currentParts.length < 3) {
        currentParts.add(0);
      }
      while (minimumParts.length < 3) {
        minimumParts.add(0);
      }

      for (int i = 0; i < 3; i++) {
        if (currentParts[i] < minimumParts[i]) return true;
        if (currentParts[i] > minimumParts[i]) return false;
      }

      return false; // versions are equal
    } catch (e) {
      log('ForceUpdate: Error comparing versions: $e');
      return false;
    }
  }

  /// Show a non-dismissible force update dialog
  static Future<void> _showForceUpdateDialog(
    BuildContext context,
    String newVersion,
    String updateMessage,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 32),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // App icon / Update illustration
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlueColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.system_update_rounded,
                    color: AppColors.primaryBlueColor,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                const Text(
                  'Update Available',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),

                // Version badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'v$newVersion',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                const Text(
                  'A newer version of Interface 360 is available. Please update to continue using the app.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF6B7280),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                // Update message from backend
                if (updateMessage.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.campaign_rounded,
                          color: Color(0xFF9CA3AF),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            updateMessage,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF6B7280),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // Update button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _openStore(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlueColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Update Now',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Open the appropriate store listing
  static Future<void> _openStore() async {
    final String url = Platform.isAndroid ? _playStoreUrl : _appStoreUrl;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
