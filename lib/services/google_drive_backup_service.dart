import 'dart:developer';
import 'dart:io';

import 'package:accounting_flutter/database/app_database.dart';
import 'package:flutter/foundation.dart'; 
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// Authenticated HTTP client that injects Google auth headers
class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _inner.send(request..headers.addAll(_headers));
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}

class GoogleDriveBackupService extends ChangeNotifier {
  static const String _appFolderName = 'Interface360_Backups';
  static const String _dbFileName = 'interface360.sqlite';

  // Preference keys
  static const String _prefAutoBackupEnabled = 'backup_auto_enabled';
  static const String _prefAutoBackupIntervalDays = 'backup_auto_interval_days';
  static const String _prefLastAutoBackupTime = 'backup_last_auto_time';
  static const String _prefManualReminderDays = 'backup_manual_reminder_days';
  static const String _prefLastManualBackupTime = 'backup_last_manual_time';
  static const String _prefGoogleEmail = 'backup_google_email';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveFileScope],
  );

  GoogleSignInAccount? _currentUser;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  String? _statusMessage;
  double _progress = 0.0;

  // Settings
  bool _autoBackupEnabled = false;
  int _autoBackupIntervalDays = 1;
  int _manualReminderDays = 10;
  DateTime? _lastAutoBackupTime;
  DateTime? _lastManualBackupTime;
  String? _googleEmail;

  // Getters
  bool get isSignedIn => _currentUser != null;
  bool get isBackingUp => _isBackingUp;
  bool get isRestoring => _isRestoring;
  String? get statusMessage => _statusMessage;
  double get progress => _progress;
  bool get autoBackupEnabled => _autoBackupEnabled;
  int get autoBackupIntervalDays => _autoBackupIntervalDays;
  int get manualReminderDays => _manualReminderDays;
  DateTime? get lastAutoBackupTime => _lastAutoBackupTime;
  DateTime? get lastManualBackupTime => _lastManualBackupTime;
  String? get googleEmail => _googleEmail;

  GoogleDriveBackupService() {
    _loadSettings();
  }

  /// Load saved settings from SharedPreferences
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _autoBackupEnabled = prefs.getBool(_prefAutoBackupEnabled) ?? false;
    _autoBackupIntervalDays = prefs.getInt(_prefAutoBackupIntervalDays) ?? 1;
    _manualReminderDays = prefs.getInt(_prefManualReminderDays) ?? 10;
    _googleEmail = prefs.getString(_prefGoogleEmail);

    final lastAutoMs = prefs.getInt(_prefLastAutoBackupTime);
    _lastAutoBackupTime = lastAutoMs != null
        ? DateTime.fromMillisecondsSinceEpoch(lastAutoMs)
        : null;

    final lastManualMs = prefs.getInt(_prefLastManualBackupTime);
    _lastManualBackupTime = lastManualMs != null
        ? DateTime.fromMillisecondsSinceEpoch(lastManualMs)
        : null;

    // Try silent sign-in to restore session
    try {
      _currentUser = await _googleSignIn.signInSilently();
      if (_currentUser != null) {
        _googleEmail = _currentUser!.email;
      }
    } catch (e) {
      log('Silent sign-in failed: $e');
    }

    notifyListeners();
  }

  /// Save settings to SharedPreferences
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefAutoBackupEnabled, _autoBackupEnabled);
    await prefs.setInt(_prefAutoBackupIntervalDays, _autoBackupIntervalDays);
    await prefs.setInt(_prefManualReminderDays, _manualReminderDays);
    if (_googleEmail != null) {
      await prefs.setString(_prefGoogleEmail, _googleEmail!);
    }
    if (_lastAutoBackupTime != null) {
      await prefs.setInt(
          _prefLastAutoBackupTime, _lastAutoBackupTime!.millisecondsSinceEpoch);
    }
    if (_lastManualBackupTime != null) {
      await prefs.setInt(_prefLastManualBackupTime,
          _lastManualBackupTime!.millisecondsSinceEpoch);
    }
  }

  // ── Settings Setters ──────────────────────────────────────────────────

  Future<void> setAutoBackupEnabled(bool value) async {
    _autoBackupEnabled = value;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setAutoBackupIntervalDays(int days) async {
    _autoBackupIntervalDays = days.clamp(1, 30);
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setManualReminderDays(int days) async {
    _manualReminderDays = days.clamp(1, 30);
    await _saveSettings();
    notifyListeners();
  }

  // ── Google Sign In ────────────────────────────────────────────────────

  Future<bool> signIn() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser != null) {
        _googleEmail = _currentUser!.email;
        await _saveSettings();
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      log('Google Sign-In error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _googleEmail = null;
    _autoBackupEnabled = false;
    await _saveSettings();
    notifyListeners();
  }

  // ── Drive API Client ──────────────────────────────────────────────────

  Future<drive.DriveApi?> _getDriveApi() async {
    final account = _currentUser ?? await _googleSignIn.signInSilently();
    if (account == null) return null;
    _currentUser = account;

    final authHeaders = await account.authHeaders;
    final client = _GoogleAuthClient(authHeaders);
    return drive.DriveApi(client);
  }

  /// Get or create the app backup folder in Google Drive
  Future<String?> _getOrCreateFolder(drive.DriveApi driveApi) async {
    // Search for existing folder
    final query =
        "name = '$_appFolderName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false";
    final result = await driveApi.files.list(q: query, spaces: 'drive');

    if (result.files != null && result.files!.isNotEmpty) {
      return result.files!.first.id;
    }

    // Create folder
    final folder = drive.File()
      ..name = _appFolderName
      ..mimeType = 'application/vnd.google-apps.folder';

    final created = await driveApi.files.create(folder);
    return created.id;
  }

  // ── Backup ────────────────────────────────────────────────────────────

  /// Get the local database file path
  Future<File> _getDbFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _dbFileName));
  }

  /// Perform backup to Google Drive
  Future<bool> backup({bool isAuto = false}) async {
    if (_isBackingUp) return false;

    _isBackingUp = true;
    _progress = 0.0;
    _statusMessage = 'Preparing backup...';
    notifyListeners();

    try {
      // Step 1: Get Drive API
      _statusMessage = 'Connecting to Google Drive...';
      _progress = 0.1;
      notifyListeners();

      final driveApi = await _getDriveApi();
      if (driveApi == null) {
        _statusMessage = 'Google sign-in required';
        _isBackingUp = false;
        notifyListeners();
        return false;
      }

      // Step 2: Get folder
      _statusMessage = 'Locating backup folder...';
      _progress = 0.2;
      notifyListeners();

      final folderId = await _getOrCreateFolder(driveApi);
      if (folderId == null) {
        _statusMessage = 'Failed to create backup folder';
        _isBackingUp = false;
        notifyListeners();
        return false;
      }

      // Step 3: Close DB and copy the file
      _statusMessage = 'Preparing database...';
      _progress = 0.3;
      notifyListeners();

      final dbFile = await _getDbFile();
      if (!await dbFile.exists()) {
        _statusMessage = 'Database file not found';
        _isBackingUp = false;
        notifyListeners();
        return false;
      }

      // Copy to temp location so we don't lock the active DB
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final backupFileName = 'interface360_backup_$timestamp.sqlite';
      final tempFile = await dbFile.copy(p.join(tempDir.path, backupFileName));

      // Step 4: Upload to Drive
      _statusMessage = 'Uploading to Google Drive...';
      _progress = 0.5;
      notifyListeners();

      final driveFile = drive.File()
        ..name = backupFileName
        ..parents = [folderId];

      final fileLength = await tempFile.length();
      final media = drive.Media(tempFile.openRead(), fileLength);

      await driveApi.files.create(
        driveFile,
        uploadMedia: media,
      );

      // Step 5: Cleanup old backups (keep last 10)
      _statusMessage = 'Cleaning up old backups...';
      _progress = 0.8;
      notifyListeners();

      await _cleanupOldBackups(driveApi, folderId);

      // Step 6: Update timestamps
      final now = DateTime.now();
      if (isAuto) {
        _lastAutoBackupTime = now;
      } else {
        _lastManualBackupTime = now;
      }
      _lastAutoBackupTime = now; // Always update for display
      await _saveSettings();

      // Cleanup temp file
      await tempFile.delete().catchError((_) => tempFile);

      _statusMessage = 'Backup completed!';
      _progress = 1.0;
      notifyListeners();

      // Reset after short delay
      await Future.delayed(const Duration(seconds: 2));
      _statusMessage = null;
      _progress = 0.0;
      _isBackingUp = false;
      notifyListeners();

      return true;
    } catch (e) {
      log('Backup error: $e');
      _statusMessage = 'Backup failed: ${e.toString()}';
      _isBackingUp = false;
      _progress = 0.0;
      notifyListeners();
      return false;
    }
  }

  /// Keep only the last 10 backups, delete older ones
  Future<void> _cleanupOldBackups(drive.DriveApi driveApi, String folderId) async {
    try {
      final query =
          "'$folderId' in parents and name contains 'interface360_backup_' and trashed = false";
      final result = await driveApi.files.list(
        q: query,
        orderBy: 'createdTime desc',
        pageSize: 50,
      );

      if (result.files != null && result.files!.length > 10) {
        for (int i = 10; i < result.files!.length; i++) {
          final fileId = result.files![i].id;
          if (fileId != null) {
            await driveApi.files.delete(fileId);
          }
        }
      }
    } catch (e) {
      log('Cleanup old backups error: $e');
    }
  }

  // ── Restore ───────────────────────────────────────────────────────────

  /// List available backups from Google Drive
  Future<List<drive.File>> listBackups() async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) return [];

      final folderId = await _getOrCreateFolder(driveApi);
      if (folderId == null) return [];

      final query =
          "'$folderId' in parents and name contains 'interface360_backup_' and trashed = false";
      final result = await driveApi.files.list(
        q: query,
        orderBy: 'createdTime desc',
        $fields: 'files(id, name, size, createdTime)',
        pageSize: 20,
      );

      return result.files ?? [];
    } catch (e) {
      log('List backups error: $e');
      return [];
    }
  }

  /// Restore a specific backup from Google Drive
  Future<bool> restore(String fileId, String fileName) async {
    if (_isRestoring) return false;

    _isRestoring = true;
    _progress = 0.0;
    _statusMessage = 'Preparing restore...';
    notifyListeners();

    try {
      // Step 1: Get Drive API
      _statusMessage = 'Connecting to Google Drive...';
      _progress = 0.1;
      notifyListeners();

      final driveApi = await _getDriveApi();
      if (driveApi == null) {
        _statusMessage = 'Google sign-in required';
        _isRestoring = false;
        notifyListeners();
        return false;
      }

      // Step 2: Download the backup file
      _statusMessage = 'Downloading backup...';
      _progress = 0.3;
      notifyListeners();

      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final tempDir = await getTemporaryDirectory();
      final tempFile = File(p.join(tempDir.path, 'restore_$fileName'));
      final sink = tempFile.openWrite();

      await for (final chunk in media.stream) {
        sink.add(chunk);
      }
      await sink.close();

      // Step 3: Close the current database
      _statusMessage = 'Closing database...';
      _progress = 0.6;
      notifyListeners();

      await AppDatabase.instance.close();

      // Step 4: Replace the database file
      _statusMessage = 'Restoring data...';
      _progress = 0.8;
      notifyListeners();

      final dbFile = await _getDbFile();
      await tempFile.copy(dbFile.path);
      await tempFile.delete().catchError((_) => tempFile);

      // Step 5: Reopen database
      _statusMessage = 'Reopening database...';
      _progress = 0.9;
      notifyListeners();

      AppDatabase.resetInstance();

      _statusMessage = 'Restore completed! Please restart the app.';
      _progress = 1.0;
      _isRestoring = false;
      notifyListeners();

      return true;
    } catch (e) {
      log('Restore error: $e');
      _statusMessage = 'Restore failed: ${e.toString()}';
      _isRestoring = false;
      _progress = 0.0;
      notifyListeners();
      return false;
    }
  }

  // ── Auto Backup Check ─────────────────────────────────────────────────

  /// Check if auto backup is due and perform it
  Future<void> checkAndPerformAutoBackup() async {
    if (!_autoBackupEnabled || !isSignedIn) return;

    if (_lastAutoBackupTime == null) {
      // Never backed up — do it now
      await backup(isAuto: true);
      return;
    }

    final daysSinceLastBackup =
        DateTime.now().difference(_lastAutoBackupTime!).inDays;
    if (daysSinceLastBackup >= _autoBackupIntervalDays) {
      await backup(isAuto: true);
    }
  }

  /// Check if manual backup reminder should be shown
  bool shouldShowBackupReminder() {
    if (_lastManualBackupTime == null && _lastAutoBackupTime == null) {
      return true; // Never backed up
    }

    final lastBackup = _lastManualBackupTime ?? _lastAutoBackupTime;
    if (lastBackup == null) return true;

    return DateTime.now().difference(lastBackup).inDays >= _manualReminderDays;
  }
}
