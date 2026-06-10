import 'dart:developer';
import 'dart:io';

import 'package:play_install_referrer/play_install_referrer.dart';

/// Service to retrieve the Play Store install referrer.
///
/// When a user installs the app via a Play Store link containing
/// `&referrer=CODE`, this service extracts the referral code
/// so it can be auto-filled in the sign-up screen.
class InstallReferrerService {
  /// Returns the referral code from the Play Store install referrer,
  /// or `null` if unavailable (e.g., on iOS, organic install, or if
  /// the app was not installed via a referral link).
  static Future<String?> getReferralCode() async {
    // Install referrer API is only available on Android
    if (!Platform.isAndroid) return null;

    try {
      final referrerDetails =
          await PlayInstallReferrer.installReferrer;
      final referrer = referrerDetails.installReferrer;

      log('Install referrer raw value: $referrer',
          name: 'InstallReferrerService');

      if (referrer == null || referrer.isEmpty) return null;

      final decoded = Uri.decodeComponent(referrer);

      // Organic / ad-based installs contain utm_ params like:
      //   "utm_source=google-play&utm_medium=organic"
      // These are NOT referral codes — ignore them.
      if (decoded.contains('utm_') || decoded.contains('=')) {
        return null;
      }

      // A clean referral code is a simple alphanumeric string (e.g. "AJAY97")
      final trimmed = decoded.trim();
      if (trimmed.isEmpty) return null;

      return trimmed;
    } catch (e) {
      log('Failed to get install referrer: $e',
          name: 'InstallReferrerService');
      return null;
    }
  }
}
