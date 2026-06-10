import 'package:accounting_flutter/services/google_drive_backup_service.dart';
import 'package:accounting_flutter/utils/app_colors.dart';
import 'package:accounting_flutter/widgets/custom_app_bar.dart';
import 'package:accounting_flutter/widgets/notify_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class BackupSettingsScreen extends StatelessWidget {
  const BackupSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      appBar: CustomAppBar(
        title: 'Backup & Restore',
        centerTitle: true,
      ),
      body: Consumer<GoogleDriveBackupService>(
        builder: (context, backupService, _) {
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.04,
              vertical: height * 0.02,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Google Account Section
                _buildGoogleAccountCard(context, backupService, width),
                SizedBox(height: height * 0.02),

                if (backupService.isSignedIn) ...[
                  // Backup Now Button
                  _buildBackupNowCard(context, backupService, width, height),
                  SizedBox(height: height * 0.02),

                  // Auto Backup Settings
                  _buildAutoBackupCard(context, backupService, width, height),
                  SizedBox(height: height * 0.02),

                  // Restore Section
                  _buildRestoreCard(context, backupService, width, height),
                  SizedBox(height: height * 0.02),
                ],

                // Info note
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: AppColors.primaryBlueColor, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Backups are stored in your Google Drive under the "Interface360_Backups" folder. Only the last 5 backups are kept.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue.shade700,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.03),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Google Account Card ─────────────────────────────────────────────────
  Widget _buildGoogleAccountCard(
      BuildContext context, GoogleDriveBackupService service, double width) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  service.isSignedIn
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_off_rounded,
                  color: service.isSignedIn
                      ? const Color(0xFF2E7D32)
                      : AppColors.mediumGrey,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Google Drive',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.blackColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service.isSignedIn
                          ? service.googleEmail ?? 'Connected'
                          : 'Not connected',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: service.isSignedIn
                            ? const Color(0xFF2E7D32)
                            : AppColors.mediumGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (service.isSignedIn) {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Disconnect Google Drive?'),
                      content: const Text(
                          'Auto backup will be disabled. Your existing backups on Drive will not be deleted.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Disconnect',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (confirm == true) await service.signOut();
                } else {
                  final success = await service.signIn();
                  if (!success && context.mounted) {
                    NotifySnackBar.show(
                        'Google sign-in failed', SnackBarType.Fail);
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: service.isSignedIn
                    ? Colors.red.shade50
                    : AppColors.primaryBlueColor,
                foregroundColor: service.isSignedIn
                    ? Colors.red.shade700
                    : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: Text(
                service.isSignedIn ? 'Disconnect' : 'Connect Google Account',
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Backup Now Card ─────────────────────────────────────────────────────
  Widget _buildBackupNowCard(BuildContext context,
      GoogleDriveBackupService service, double width, double height) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.backup_rounded,
                  color: AppColors.primaryBlueColor, size: 22),
              const SizedBox(width: 10),
              Text(
                'Backup Now',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blackColor,
                ),
              ),
            ],
          ),
          if (service.lastAutoBackupTime != null) ...[
            const SizedBox(height: 8),
            Text(
              'Last backup: ${DateFormat('dd MMM yyyy, HH:mm').format(service.lastAutoBackupTime!)}',
              style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mediumGrey,
                  fontWeight: FontWeight.w400),
            ),
          ],
          const SizedBox(height: 14),

          // Progress indicator
          if (service.isBackingUp) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: service.progress,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(AppColors.primaryBlueColor),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              service.statusMessage ?? 'Backing up...',
              style: TextStyle(fontSize: 12, color: AppColors.mediumGrey),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final success = await service.backup();
                  if (context.mounted) {
                    NotifySnackBar.show(
                      success
                          ? 'Backup completed successfully!'
                          : service.statusMessage ?? 'Backup failed',
                      success ? SnackBarType.Success : SnackBarType.Fail,
                    );
                  }
                },
                icon: const Icon(Icons.cloud_upload_rounded, size: 20),
                label: const Text('Backup to Google Drive'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Auto Backup Card ──────────────────────────────────────────────────
  Widget _buildAutoBackupCard(BuildContext context,
      GoogleDriveBackupService service, double width, double height) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Enable auto backup toggle
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enable auto backup',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blackColor,
                      ),
                    ),
                    if (service.lastAutoBackupTime != null)
                      Text(
                        'Last auto backup: ${DateFormat('dd MMM yyyy, HH:mm').format(service.lastAutoBackupTime!)}',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppColors.mediumGrey,
                            fontWeight: FontWeight.w400),
                      ),
                  ],
                ),
              ),
              Switch(
                value: service.autoBackupEnabled,
                onChanged: (val) => service.setAutoBackupEnabled(val),
                activeColor: AppColors.primaryBlueColor,
              ),
            ],
          ),

          Divider(color: Colors.grey.shade200, height: 24),

          // Auto backup interval
          _buildDaySelector(
            label: 'Auto Backup every',
            value: service.autoBackupIntervalDays,
            onDecrement: () => service.setAutoBackupIntervalDays(
                service.autoBackupIntervalDays - 1),
            onIncrement: () => service.setAutoBackupIntervalDays(
                service.autoBackupIntervalDays + 1),
          ),

          Divider(color: Colors.grey.shade200, height: 24),

          // Manual backup reminder
          _buildDaySelector(
            label: 'Manual Backup Reminder',
            value: service.manualReminderDays,
            onDecrement: () =>
                service.setManualReminderDays(service.manualReminderDays - 1),
            onIncrement: () =>
                service.setManualReminderDays(service.manualReminderDays + 1),
          ),

          const SizedBox(height: 12),
          Text(
            '* Requires internet connection to take the backup on Google Drive',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.mediumGrey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector({
    required String label,
    required int value,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.blackColor,
            ),
          ),
        ),
        GestureDetector(
          onTap: onDecrement,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.remove, size: 16, color: Colors.grey.shade600),
          ),
        ),
        Container(
          width: 40,
          alignment: Alignment.center,
          child: Text(
            '$value',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        GestureDetector(
          onTap: onIncrement,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(Icons.add, size: 16, color: Colors.grey.shade600),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'days',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.mediumGrey,
          ),
        ),
      ],
    );
  }

  // ── Restore Card ──────────────────────────────────────────────────────
  Widget _buildRestoreCard(BuildContext context,
      GoogleDriveBackupService service, double width, double height) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.restore_rounded,
                  color: AppColors.primaryBlueColor, size: 22),
              const SizedBox(width: 10),
              Text(
                'Restore from Backup',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blackColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Restore your data from a previous Google Drive backup. This will replace all current data.',
            style: TextStyle(
                fontSize: 12, color: AppColors.mediumGrey, height: 1.5),
          ),
          const SizedBox(height: 14),

          if (service.isRestoring) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: service.progress,
                backgroundColor: Colors.grey.shade200,
                valueColor:
                    AlwaysStoppedAnimation(Colors.orange.shade600),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              service.statusMessage ?? 'Restoring...',
              style: TextStyle(fontSize: 12, color: AppColors.mediumGrey),
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showRestoreDialog(context, service),
                icon: const Icon(Icons.cloud_download_rounded, size: 20),
                label: const Text('Choose Backup to Restore'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.orange.shade700,
                  side: BorderSide(color: Colors.orange.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showRestoreDialog(
      BuildContext context, GoogleDriveBackupService service) async {
    // Show loading first
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlueColor),
      ),
    );

    final backups = await service.listBackups();
    if (!context.mounted) return;
    Navigator.pop(context); // Close loading

    if (backups.isEmpty) {
      NotifySnackBar.show('No backups found on Google Drive', SnackBarType.Fail);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _RestoreBottomSheet(backups: backups, service: service),
    );
  }
}

class _RestoreBottomSheet extends StatelessWidget {
  final List<drive.File> backups;
  final GoogleDriveBackupService service;

  const _RestoreBottomSheet({required this.backups, required this.service});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.restore_rounded,
                    color: AppColors.primaryBlueColor, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Choose a Backup',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blackColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'This will replace all current data',
              style: TextStyle(fontSize: 12, color: Colors.red.shade400),
            ),
          ),
          const Divider(height: 20),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: backups.length,
              separatorBuilder: (_, __) => Divider(
                  height: 1, color: Colors.grey.shade200),
              itemBuilder: (ctx, index) {
                final backup = backups[index];
                final name = backup.name ?? 'Unknown';
                final sizeBytes =
                    int.tryParse(backup.size ?? '0') ?? 0;
                final sizeMB =
                    (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
                final createdTime = backup.createdTime;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.storage_rounded,
                        color: Colors.orange.shade600, size: 22),
                  ),
                  title: Text(
                    createdTime != null
                        ? DateFormat('dd MMM yyyy, HH:mm')
                            .format(createdTime.toLocal())
                        : name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '$sizeMB MB',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.mediumGrey),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: Colors.grey.shade400),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        icon: Icon(Icons.warning_amber_rounded,
                            color: Colors.orange.shade600, size: 40),
                        title: const Text('Restore Backup?'),
                        content: const Text(
                          'This will replace ALL current data with the selected backup. This cannot be undone.\n\nThe app will need to restart after restore.',
                          style: TextStyle(height: 1.5),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(dCtx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade600,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Restore'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && backup.id != null) {
                      final success =
                          await service.restore(backup.id!, name);
                      if (context.mounted) {
                        NotifySnackBar.show(
                          success
                              ? 'Restore completed! Please restart the app.'
                              : service.statusMessage ?? 'Restore failed',
                          success
                              ? SnackBarType.Success
                              : SnackBarType.Fail,
                        );
                      }
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
