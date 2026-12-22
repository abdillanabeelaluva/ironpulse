import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/settings/controllers/settings_controller.dart';

// Provided Gym Settings UI design-um working Seasonal Theme toggle-um render cheyyunna pure view widget.
class SettingsScreen extends StatelessWidget {
  final SettingsController controller;

  // Shared SettingsController accept cheyyunna constructor.
  const SettingsScreen({super.key, required this.controller});

  // Provided layout design anusarichu non-interactive switches-inum vibrant styling build cheyyan.
  Widget _buildToggleSwitch({
    required bool value,
    required Color accentColor,
    required ValueChanged<bool>? onChanged,
  }) {
    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith<Color>(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.background
            : AppColors.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith<Color>(
        (states) => states.contains(WidgetState.selected)
            ? accentColor
            : AppColors.border,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    );
  }

  // Backup / Report export operation outcome user-inu SnackBar vazhi kaanikkan.
  void _showBackupFeedback(
    BuildContext context,
    SettingsBackupActionResult result,
  ) {
    if (!context.mounted) return;
    final Color bgColor;
    if (result.isSuccess) {
      bgColor = AppColors.successGreen;
    } else if (result.isCancelled) {
      bgColor = AppColors.cardSurface;
    } else {
      bgColor = AppColors.errorRed;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: bgColor,
          content: AppText(result.message),
        ),
      );
  }

  // Full offline JSON backup export action trigger cheyyan.
  Future<void> _handleExportLocalBackup(BuildContext context) async {
    final result = await controller.exportLocalBackup();
    if (!context.mounted) return;
    _showBackupFeedback(context, result);
  }

  // Backup restore mumpu ConfirmDialog kaanichittu user confirm cheythal restore cheyyan.
  Future<void> _handleRestoreBackup(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Restore Local Backup?',
      message:
          'Restoring a backup file will replace your current local gym, member, trainer, and payment records. Continue?',
      confirmText: 'Choose File',
      cancelText: 'Cancel',
      confirmColor: AppColors.errorRed,
    );
    if (!confirmed || !context.mounted) return;

    final result = await controller.restoreLocalBackup();
    if (!context.mounted) return;
    _showBackupFeedback(context, result);
  }

  // 12-Month Report CSV allengil Full Offline JSON Backup select cheyyan dark bottom sheet open cheyyan.
  Future<void> _showExportChoiceSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.seasonColors.cardTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final Color accentColor = sheetContext.accentColor;
        final Color borderHighlight = sheetContext.seasonColors.borderHighlight;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.file_download_outlined,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: AppText(
                        'Choose Export Format',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const AppText(
                  'Save offline files directly to a folder on this device.',
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 14),
                AppCard(
                  borderRadius: 12,
                  color: AppColors.background,
                  borderColor: borderHighlight,
                  padding: const EdgeInsets.all(14),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final result =
                        await controller.exportTwelveMonthReportCsv();
                    if (!context.mounted) return;
                    _showBackupFeedback(context, result);
                  },
                  child: Row(
                    children: [
                      Icon(Icons.table_chart_outlined, color: accentColor),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              '12-Month Financial Report (CSV)',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            SizedBox(height: 2),
                            AppText(
                              'Monthly collections, trainer payouts (\u20B9), and counts',
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AppCard(
                  borderRadius: 12,
                  color: AppColors.background,
                  borderColor: borderHighlight,
                  padding: const EdgeInsets.all(14),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _handleExportLocalBackup(context);
                  },
                  child: Row(
                    children: [
                      Icon(Icons.data_object_rounded, color: accentColor),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Full Offline Backup (JSON)',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            SizedBox(height: 2),
                            AppText(
                              'Complete snapshot of all local Hive gym data',
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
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
        );
      },
    );
  }

  // Seasonal theme mode select cheyyan compact dark modal bottom sheet open cheyyan.
  Future<void> _showSeasonPickerSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.seasonColors.cardTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ListenableBuilder(
            listenable: controller,
            builder: (modalContext, _) {
              final Color accentColor = modalContext.accentColor;
              final Color borderHighlight =
                  modalContext.seasonColors.borderHighlight;
              final SeasonThemeMode selectedMode = controller.currentMode;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          color: accentColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: AppText(
                            'Choose Seasonal Theme',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const AppText(
                      'Switch festive colors and overlays across the app.',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 14),
                    for (final mode in SeasonThemeMode.values) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          borderRadius: 12,
                          color: AppColors.background,
                          borderColor: selectedMode == mode
                              ? accentColor
                              : borderHighlight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          onTap: () {
                            controller.setSeasonThemeMode(mode);
                            Navigator.pop(modalContext);
                          },
                          child: Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  controller.labelForMode(mode),
                                  fontSize: 14,
                                  fontWeight: selectedMode == mode
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selectedMode == mode
                                      ? accentColor
                                      : AppColors.textPrimary,
                                ),
                              ),
                              Icon(
                                selectedMode == mode
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 20,
                                color: selectedMode == mode
                                    ? accentColor
                                    : AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  // Provided Gym Settings UI-um Seasonal Theme entry-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final Color accentColor = context.accentColor;
        final seasonColors = context.seasonColors;
        final String? badgeEmoji = controller.activeBadgeEmoji;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      AppCard(
                        width: 40,
                        height: 40,
                        borderRadius: 20,
                        color: seasonColors.cardTint,
                        borderColor: seasonColors.borderHighlight,
                        padding: EdgeInsets.zero,
                        onTap: () => Navigator.maybePop(context),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_back,
                            color: AppColors.textPrimary,
                            size: 19,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Gym Settings',
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                            const SizedBox(height: 2),
                            AppText(
                              controller.gymSubtitle,
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: seasonColors.borderHighlight),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    child: Column(
                      children: [
                        _SettingsTileCard(
                          icon: Icons.storefront_outlined,
                          iconColor: accentColor,
                          title: 'Edit Gym Name & Logo',
                          subtitle: controller.gymLogoSummary,
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          onTap: () {},
                        ),
                        const SizedBox(height: 12),
                        _SettingsTileCard(
                          icon: Icons.payments_outlined,
                          iconColor: accentColor,
                          title: controller.monthlyRateTitle,
                          subtitle: 'Auto-calculates member validity',
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          onTap: () {},
                        ),
                        const SizedBox(height: 12),
                        _SettingsTileCard(
                          icon: Icons.rule,
                          iconColor: AppColors.errorRed,
                          title: '3-Month Non-Payment Re-Admission Rule',
                          subtitle: 'Flag 90+ days overdue members',
                          trailing: _buildToggleSwitch(
                            value: settings.reAdmissionRule,
                            accentColor: accentColor,
                            onChanged: null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _SettingsTileCard(
                          icon: Icons.fingerprint,
                          iconColor: accentColor,
                          title:
                              'App Lock (Phone Fingerprint / PIN / Pattern)',
                          subtitle: 'Require device lock on launch',
                          trailing: _buildToggleSwitch(
                            value: settings.isLockEnabled,
                            accentColor: accentColor,
                            onChanged: null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _SettingsTileCard(
                          icon: Icons.auto_awesome,
                          iconColor: accentColor,
                          title: 'Seasonal Theme',
                          subtitle: controller.seasonalThemeSubtitle,
                          statusEmoji: badgeEmoji,
                          trailing: _buildToggleSwitch(
                            value: controller.isSeasonalThemeEnabled,
                            accentColor: accentColor,
                            onChanged: controller.toggleSeasonalTheme,
                          ),
                          onTap: () => _showSeasonPickerSheet(context),
                        ),
                        const SizedBox(height: 16),
                        AppCard(
                          borderRadius: 16,
                          color: seasonColors.cardTint,
                          borderColor: seasonColors.borderHighlight,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'Data & Backup',
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                              const SizedBox(height: 14),
                              _BackupActionRow(
                                icon: Icons.download_outlined,
                                accentColor: accentColor,
                                title: 'Export Local Backup',
                                subtitle: 'Save a copy on this device',
                                onTap: controller.isBackupBusy
                                    ? null
                                    : () => _handleExportLocalBackup(context),
                              ),
                              Divider(
                                color: seasonColors.borderHighlight,
                                height: 24,
                              ),
                              _BackupActionRow(
                                icon: Icons.upload_outlined,
                                accentColor: accentColor,
                                title: 'Restore Backup',
                                subtitle: 'Import a saved local backup',
                                onTap: controller.isBackupBusy
                                    ? null
                                    : () => _handleRestoreBackup(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: AppButton(
                  text:
                      'Export 12-Month Report & Offline Backup (.zip / PDF)',
                  icon: Icons.create_new_folder_outlined,
                  textColor: AppColors.background,
                  iconColor: AppColors.background,
                  borderRadius: 28,
                  height: 54,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  maxLines: 2,
                  isLoading: controller.isBackupBusy,
                  onPressed: controller.isBackupBusy
                      ? null
                      : () => _showExportChoiceSheet(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Single Settings option row AppCard-um circular dark icon container-um upayogichu build cheyyunna widget.
class _SettingsTileCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? statusEmoji;
  final Widget trailing;
  final VoidCallback? onTap;

  // Settings row card attributes initialize cheyyan.
  const _SettingsTileCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.statusEmoji,
    required this.trailing,
    this.onTap,
  });

  // Provided Gym Settings card style match cheythu row build cheyyan.
  @override
  Widget build(BuildContext context) {
    final seasonColors = context.seasonColors;

    return AppCard(
      borderRadius: 16,
      color: seasonColors.cardTint,
      borderColor: seasonColors.borderHighlight,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          AppCard(
            width: 40,
            height: 40,
            borderRadius: 20,
            color: seasonColors.borderHighlight.withValues(alpha: 0.55),
            borderColor: Colors.transparent,
            borderWidth: 0,
            padding: EdgeInsets.zero,
            child: Center(
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  maxLines: 2,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (statusEmoji != null) ...[
                      Text(
                        statusEmoji!,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: AppText(
                        subtitle,
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }
}

// Data & Backup card-ullile Export / Restore sub-row build cheyyunna reusable widget.
class _BackupActionRow extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  // Backup sub-row attributes initialize cheyyan.
  const _BackupActionRow({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  // Rounded tinted icon square-um title/subtitle/chevron-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            AppCard(
              width: 40,
              height: 40,
              borderRadius: 12,
              color: accentColor.withValues(alpha: 0.14),
              borderColor: Colors.transparent,
              borderWidth: 0,
              padding: EdgeInsets.zero,
              child: Center(
                child: Icon(
                  icon,
                  color: accentColor,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  AppText(
                    subtitle,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
