import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';

// Pure UI Attendance dashboard screen (Hive/controller/model illathe optional params vazhi reuse cheyyan).
class AttendanceScreen extends StatelessWidget {
  final String dateFilterLabel;
  final String roleFilterLabel;
  final VoidCallback? onDateFilterTap;
  final VoidCallback? onRoleFilterTap;

  final int membersPresentCount;
  final String membersPresentSubtext;
  final int trainersPresentCount;
  final String trainersPresentSubtext;
  final int checkInsCount;
  final String checkInsSubtext;
  final int checkOutsCount;
  final String checkOutsSubtext;

  final VoidCallback? onMemberCheckInTap;
  final VoidCallback? onMemberCheckOutTap;
  final VoidCallback? onTrainerCheckInTap;
  final VoidCallback? onTrainerCheckOutTap;
  final VoidCallback? onAttendanceHistoryTap;

  final List<
      ({
        String initials,
        String name,
        String subtitle,
        String statusLabel,
        Color statusColor,
      })> recentActivities;

  // Zero/empty defaults-ode const AttendanceScreen() construct cheyyanulla constructor.
  const AttendanceScreen({
    super.key,
    this.dateFilterLabel = 'Today',
    this.roleFilterLabel = 'All staff',
    this.onDateFilterTap,
    this.onRoleFilterTap,
    this.membersPresentCount = 0,
    this.membersPresentSubtext = 'Today',
    this.trainersPresentCount = 0,
    this.trainersPresentSubtext = 'On duty',
    this.checkInsCount = 0,
    this.checkInsSubtext = 'Since 12 AM',
    this.checkOutsCount = 0,
    this.checkOutsSubtext = 'Today',
    this.onMemberCheckInTap,
    this.onMemberCheckOutTap,
    this.onTrainerCheckInTap,
    this.onTrainerCheckOutTap,
    this.onAttendanceHistoryTap,
    this.recentActivities = const [],
  });

  // Back button, filter chips, 2x2 stat grid, Quick actions + Attendance History, Recent activity render cheyyan.
  @override
  Widget build(BuildContext context) {
    final Color accentColor = context.accentColor;
    final seasonColors = context.seasonColors;
    final Color trainerTintSurface = Color.alphaBlend(
      accentColor.withValues(alpha: 0.16),
      AppColors.background,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top header: back button, bold title, muted subtitle.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 10),
                    child: InkWell(
                      onTap: () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.textPrimary,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Attendance',
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          maxLines: 1,
                        ),
                        SizedBox(height: 3),
                        AppText(
                          'Member & trainer check-ins',
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Filter pills row (overflow ozhivakkan Wrap upayogikkunnu).
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  _FilterPill(
                    label: dateFilterLabel,
                    textColor: accentColor,
                    backgroundColor: seasonColors.cardTint,
                    borderColor: seasonColors.borderHighlight,
                    onTap: onDateFilterTap,
                  ),
                  _FilterPill(
                    label: roleFilterLabel,
                    textColor: AppColors.textSecondary,
                    backgroundColor: seasonColors.cardTint,
                    borderColor: seasonColors.borderHighlight,
                    onTap: onRoleFilterTap,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // 2x2 attendance stat cards grid.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Members present',
                        countText: '$membersPresentCount',
                        subtext: membersPresentSubtext,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Trainers present',
                        countText: '$trainersPresentCount',
                        subtext: trainersPresentSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Check-ins',
                        countText: '$checkInsCount',
                        subtext: checkInsSubtext,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Check-outs',
                        countText: '$checkOutsCount',
                        subtext: checkOutsSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const AppText(
                'Quick actions',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              const SizedBox(height: 12),
              // 2x2 quick check-in / check-out actions grid.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Member Check-in',
                        backgroundColor: accentColor,
                        borderColor: accentColor,
                        textColor: AppColors.textPrimary,
                        onTap: onMemberCheckInTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Member Check-out',
                        backgroundColor: seasonColors.cardTint,
                        borderColor: seasonColors.borderHighlight,
                        textColor: AppColors.textPrimary,
                        onTap: onMemberCheckOutTap,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Trainer Check-in',
                        backgroundColor: trainerTintSurface,
                        borderColor: accentColor.withValues(alpha: 0.28),
                        textColor: accentColor,
                        onTap: onTrainerCheckInTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Trainer Check-out',
                        backgroundColor: seasonColors.cardTint,
                        borderColor: seasonColors.borderHighlight,
                        textColor: AppColors.textPrimary,
                        onTap: onTrainerCheckOutTap,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Full-width Attendance History button directly below 2x2 quick actions.
              _QuickActionButton(
                label: 'Attendance History',
                icon: Icons.history_rounded,
                iconColor: accentColor,
                backgroundColor: seasonColors.cardTint,
                borderColor: accentColor.withValues(alpha: 0.35),
                textColor: AppColors.textPrimary,
                onTap: onAttendanceHistoryTap,
              ),
              const SizedBox(height: 22),
              const AppText(
                'Recent activity',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              const SizedBox(height: 12),
              // Recent activity rounded dark card: empty state allenkil real activity rows render cheyyunnu.
              AppCard(
                width: double.infinity,
                borderRadius: 18,
                color: seasonColors.cardTint,
                borderColor: seasonColors.borderHighlight,
                padding: const EdgeInsets.all(16),
                child: recentActivities.isEmpty
                    ? const _RecentActivityEmptyState()
                    : Column(
                        children: [
                          for (int i = 0; i < recentActivities.length; i++) ...[
                            if (i > 0)
                              Divider(
                                color: seasonColors.borderHighlight,
                                height: 22,
                              ),
                            _AttendanceActivityItem(
                              initials: recentActivities[i].initials,
                              name: recentActivities[i].name,
                              subtitle: recentActivities[i].subtitle,
                              statusLabel: recentActivities[i].statusLabel,
                              statusColor: recentActivities[i].statusColor,
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Rounded filter chip pill build cheyyunna reusable stateless widget.
class _FilterPill extends StatelessWidget {
  final String label;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;

  const _FilterPill({
    required this.label,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    this.onTap,
  });

  // Compact dark rounded chip UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 22,
      color: backgroundColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      onTap: onTap,
      child: AppText(
        label,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: textColor,
        maxLines: 1,
      ),
    );
  }
}

// Single 2x2 grid attendance summary metric card build cheyyunna widget.
class _AttendanceStatCard extends StatelessWidget {
  final String label;
  final String countText;
  final String subtext;

  const _AttendanceStatCard({
    required this.label,
    required this.countText,
    required this.subtext,
  });

  // Title, large count number, neutral caption text render cheyyan.
  @override
  Widget build(BuildContext context) {
    final seasonColors = context.seasonColors;

    return AppCard(
      borderRadius: 18,
      color: seasonColors.cardTint,
      borderColor: seasonColors.borderHighlight,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            label,
            fontSize: 12.5,
            color: AppColors.textSecondary,
            maxLines: 2,
          ),
          const SizedBox(height: 10),
          AppText(
            countText,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            maxLines: 1,
          ),
          const SizedBox(height: 10),
          AppText(
            subtext,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// Quick Actions grid-inum Attendance History-inum upayogikkunna full-contrast rounded action button.
class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback? onTap;

  const _QuickActionButton({
    required this.label,
    this.icon,
    this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    this.onTap,
  });

  // Centered optional icon-um bold label-um ulla dark/orange button build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      width: double.infinity,
      borderRadius: 14,
      color: backgroundColor,
      borderColor: borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 19, color: iconColor ?? textColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: AppText(
                label,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: textColor,
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Activity records illathappol Recent activity card-il kaanikkunna clean empty state.
class _RecentActivityEmptyState extends StatelessWidget {
  const _RecentActivityEmptyState();

  // Muted icon, title, subtitle centered aayi render cheyyan.
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_note_outlined,
            color: AppColors.textSecondary,
            size: 30,
          ),
          SizedBox(height: 10),
          AppText(
            'No recent activity yet',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          AppText(
            'Check-ins and check-outs will appear here',
            fontSize: 12,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Plain primitives accept cheyyunna pure UI activity row widget (future controller wiring-nu ready).
class _AttendanceActivityItem extends StatelessWidget {
  final String initials;
  final String name;
  final String subtitle;
  final String statusLabel;
  final Color statusColor;

  const _AttendanceActivityItem({
    required this.initials,
    required this.name,
    required this.subtitle,
    required this.statusLabel,
    required this.statusColor,
  });

  // Circular initials avatar, name/subtitle, colored status pill build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppText(
              initials,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: statusColor,
              maxLines: 1,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                name,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                maxLines: 1,
              ),
              const SizedBox(height: 3),
              AppText(
                subtitle,
                fontSize: 12,
                color: AppColors.textSecondary,
                maxLines: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: AppText(
            statusLabel,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: statusColor,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}
