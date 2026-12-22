import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/attendance/controllers/member_attendance_controller.dart';
import 'package:ironpulse/features/attendance/controllers/trainer_attendance_controller.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';
import 'package:ironpulse/features/attendance/views/attendance_history_screen.dart';
import 'package:ironpulse/features/attendance/views/member_check_in_screen.dart';
import 'package:ironpulse/features/members/models/member_model.dart';
import 'package:ironpulse/features/members/views/members_directory_screen.dart';

// Uniform app_theme tokens-um split member/trainer controllers-um upayogikkunna Attendance dashboard UI (zero Hive imports, no bottom nav bar).
class AttendanceScreen extends StatefulWidget {
  final MemberAttendanceController? memberController;
  final TrainerAttendanceController? trainerController;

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
        bool isActive,
      })> recentActivities;

  // Backward-compatible zero/empty defaults-ode const AttendanceScreen() construct cheyyanulla constructor.
  const AttendanceScreen({
    super.key,
    this.memberController,
    this.trainerController,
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

  // AttendanceScreen role filter state manage cheyyunna state object create cheyyan.
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  AttendanceRoleFilter _roleFilter = AttendanceRoleFilter.all;

  // Current selected date (memberController / trainerController synchronized).
  DateTime get _activeSelectedDate =>
      widget.memberController?.selectedDate ??
      widget.trainerController?.selectedDate ??
      AttendanceFormatters.dateOnly(DateTime.now());

  // Role filter label text resolve cheyyan.
  String get _roleFilterLabel {
    switch (_roleFilter) {
      case AttendanceRoleFilter.all:
        return 'All staff';
      case AttendanceRoleFilter.member:
        return 'Members';
      case AttendanceRoleFilter.trainer:
        return 'Trainers';
    }
  }

  // Role filter chip tap cheyyumpol All -> Members -> Trainers cycle cheyyan.
  void _cycleRoleFilter() {
    setState(() {
      switch (_roleFilter) {
        case AttendanceRoleFilter.all:
          _roleFilter = AttendanceRoleFilter.member;
          break;
        case AttendanceRoleFilter.member:
          _roleFilter = AttendanceRoleFilter.trainer;
          break;
        case AttendanceRoleFilter.trainer:
          _roleFilter = AttendanceRoleFilter.all;
          break;
      }
    });
  }

  // Selected date randu controllers-ilum sync cheythu apply cheyyan.
  void _applySelectedDate(DateTime date) {
    widget.memberController?.setSelectedDate(date);
    widget.trainerController?.setSelectedDate(date);
  }

  // Action result message uniform accent/error SnackBar vazhi kaanikkan.
  void _showActionSnackBar(
    BuildContext context,
    AttendanceActionResult result,
  ) {
    if (!context.mounted) return;
    final Color accentColor = context.accentColor;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: result.success ? accentColor : AppColors.errorRed,
          content: AppText(result.message),
        ),
      );
  }

  // Today / Yesterday / Pick Date bottom sheet open cheythu randu controllers-inte date update cheyyan.
  Future<void> _openDateFilterSheet(BuildContext context) async {
    final currentLabel = AttendanceFormatters.formatDateLabel(
      _activeSelectedDate,
    );

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.seasonColors.cardTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final Color accentColor = sheetContext.accentColor;
        final Color borderColor = sheetContext.seasonColors.borderHighlight;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppText(
                  'Filter by Date',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(height: 12),
                _DateSheetOption(
                  label: 'Today',
                  isSelected: currentLabel == 'Today',
                  accentColor: accentColor,
                  borderColor: borderColor,
                  onTap: () {
                    _applySelectedDate(DateTime.now());
                    Navigator.pop(sheetContext);
                  },
                ),
                const SizedBox(height: 8),
                _DateSheetOption(
                  label: 'Yesterday',
                  isSelected: currentLabel == 'Yesterday',
                  accentColor: accentColor,
                  borderColor: borderColor,
                  onTap: () {
                    _applySelectedDate(
                      DateTime.now().subtract(const Duration(days: 1)),
                    );
                    Navigator.pop(sheetContext);
                  },
                ),
                const SizedBox(height: 8),
                _DateSheetOption(
                  label: 'Pick Date',
                  icon: Icons.calendar_today_outlined,
                  isSelected:
                      currentLabel != 'Today' && currentLabel != 'Yesterday',
                  accentColor: accentColor,
                  borderColor: borderColor,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _activeSelectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(now.year + 1, 12, 31),
                    );
                    if (!context.mounted || picked == null) return;
                    _applySelectedDate(picked);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Member Check-in button flow: MembersDirectoryScreen picker -> MemberCheckInScreen(MemberAttendanceController).
  Future<void> _handleMemberCheckInFlow(
    BuildContext context,
    MemberAttendanceController mCtrl,
  ) async {
    final selectedMember = await Navigator.push<MemberModel>(
      context,
      MaterialPageRoute<MemberModel>(
        builder: (_) => const MembersDirectoryScreen(
          isPickerMode: true,
          pickerTitle: 'Select Member for Check-in',
        ),
      ),
    );
    if (!context.mounted || selectedMember == null) return;

    await Navigator.push<AttendanceActionResult>(
      context,
      MaterialPageRoute<AttendanceActionResult>(
        builder: (_) => MemberCheckInScreen(
          initialMember: selectedMember,
          controller: mCtrl,
        ),
      ),
    );
  }

  // Member Check-out searchable bottom sheet open cheyyan.
  Future<void> _openMemberCheckOutSheet(
    BuildContext context,
    MemberAttendanceController mCtrl,
  ) async {
    await _openPersonPickerSheet(
      context,
      title: 'Member Check-out',
      searchHint: 'Search members by name or phone...',
      emptyTitle: 'No members checked in',
      emptySubtitle: 'Check in a member first to record check-out',
      entries: mCtrl.checkedInMembersToday,
      isCheckIn: false,
      onAction: (entry) => mCtrl.checkOutMember(entry.id),
    );
  }

  // Trainer Check-in / Check-out searchable bottom sheet open cheyyan.
  Future<void> _openTrainerSheet(
    BuildContext context,
    TrainerAttendanceController tCtrl, {
    required bool isCheckIn,
  }) async {
    await _openPersonPickerSheet(
      context,
      title: isCheckIn ? 'Trainer Check-in' : 'Trainer Check-out',
      searchHint: 'Search trainers by name or phone...',
      emptyTitle:
          isCheckIn ? 'No active trainers found' : 'No trainers on duty',
      emptySubtitle: isCheckIn
          ? 'Add a trainer before checking in'
          : 'Check in a trainer first to record check-out',
      entries:
          isCheckIn ? tCtrl.trainerPickerEntries : tCtrl.checkedInTrainersToday,
      isCheckIn: isCheckIn,
      onAction: (entry) {
        if (isCheckIn) {
          final trainer = tCtrl.findActiveTrainerById(entry.id);
          return trainer != null
              ? tCtrl.checkInTrainer(trainer)
              : Future.value(
                  const AttendanceActionResult(
                    success: false,
                    message: 'Trainer record not found',
                  ),
                );
        }
        return tCtrl.checkOutTrainer(entry.id);
      },
    );
  }

  // Shared dark searchable picker sheet helper.
  Future<void> _openPersonPickerSheet(
    BuildContext context, {
    required String title,
    required String searchHint,
    required String emptyTitle,
    required String emptySubtitle,
    required List<AttendancePersonEntry> entries,
    required bool isCheckIn,
    required Future<AttendanceActionResult> Function(
      AttendancePersonEntry entry,
    ) onAction,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.seasonColors.cardTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return _AttendancePickerSheet(
          title: title,
          searchHint: searchHint,
          emptyTitle: emptyTitle,
          emptySubtitle: emptySubtitle,
          entries: entries,
          isCheckIn: isCheckIn,
          onSelect: (entry) async {
            final result = await onAction(entry);
            if (sheetContext.mounted) {
              Navigator.pop(sheetContext);
            }
            if (!context.mounted) return;
            _showActionSnackBar(context, result);
          },
        );
      },
    );
  }

  // Member & Trainer controllers-il ninnum selected date + roleFilter activities merge & sort cheyyan.
  List<AttendanceActivityViewData> _combineActivities(
    DateTime selectedDate,
  ) {
    final List<AttendanceActivityViewData> items = [];
    if (_roleFilter == AttendanceRoleFilter.all ||
        _roleFilter == AttendanceRoleFilter.member) {
      items.addAll(
        widget.memberController?.memberActivitiesFor(selectedDate) ?? const [],
      );
    }
    if (_roleFilter == AttendanceRoleFilter.all ||
        _roleFilter == AttendanceRoleFilter.trainer) {
      items.addAll(
        widget.trainerController?.trainerActivitiesFor(selectedDate) ??
            const [],
      );
    }
    items.sort((a, b) => b.sortTimestamp.compareTo(a.sortTimestamp));
    return items;
  }

  // Split controllers attach cheythengil Listenable.merge vazhi reactive UI build cheyyan; illel defaults UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    final mCtrl = widget.memberController;
    final tCtrl = widget.trainerController;

    if (mCtrl == null && tCtrl == null) {
      return _buildScaffold(
        context,
        activeDateLabel: widget.dateFilterLabel,
        activeRoleLabel: widget.roleFilterLabel,
        isRoleFilterActive: false,
        activeOnDateFilterTap: widget.onDateFilterTap,
        activeOnRoleFilterTap: widget.onRoleFilterTap,
        activeMembersPresentCount: widget.membersPresentCount,
        activeMembersPresentSubtext: widget.membersPresentSubtext,
        isMembersSubtextAccent: false,
        activeTrainersPresentCount: widget.trainersPresentCount,
        activeTrainersPresentSubtext: widget.trainersPresentSubtext,
        isTrainersSubtextAccent: false,
        activeCheckInsCount: widget.checkInsCount,
        activeCheckInsSubtext: widget.checkInsSubtext,
        activeCheckOutsCount: widget.checkOutsCount,
        activeCheckOutsSubtext: widget.checkOutsSubtext,
        activeOnMemberCheckInTap: widget.onMemberCheckInTap,
        activeOnMemberCheckOutTap: widget.onMemberCheckOutTap,
        activeOnTrainerCheckInTap: widget.onTrainerCheckInTap,
        activeOnTrainerCheckOutTap: widget.onTrainerCheckOutTap,
        activeOnHistoryTap: widget.onAttendanceHistoryTap,
        activeRecentActivities: widget.recentActivities,
      );
    }

    final List<Listenable> listenables = [
      ?mCtrl,
      ?tCtrl,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        final Color accentColor = context.accentColor;
        final selectedDate = _activeSelectedDate;
        final dateLabel = AttendanceFormatters.formatDateLabel(selectedDate);
        final int membersPresent = mCtrl?.membersPresentCount ?? 0;
        final int membersInGym = mCtrl?.membersInGymOnSelectedDateCount ?? 0;
        final int trainersPresent = tCtrl?.trainersPresentCount ?? 0;
        final int trainersOnDuty =
            tCtrl?.trainersOnDutyOnSelectedDateCount ?? 0;
        final int totalCheckIns =
            (mCtrl?.memberCheckInsCount ?? 0) +
                (tCtrl?.trainerCheckInsCount ?? 0);
        final int totalCheckOuts =
            (mCtrl?.memberCheckOutsCount ?? 0) +
                (tCtrl?.trainerCheckOutsCount ?? 0);

        final List<Duration?> allDurations = [
          ...?mCtrl?.memberDurationsFor(selectedDate),
          ...?tCtrl?.trainerDurationsFor(selectedDate),
        ];
        final String avgStay =
            AttendanceFormatters.averageDurationTextFromDurations(allDurations);

        final combined = _combineActivities(selectedDate);
        final mappedActivities = combined
            .map((item) {
              final bool isActive =
                  item.tone != AttendanceActivityTone.checkedOut;
              return (
                initials: item.initials,
                name: item.name,
                subtitle: item.subtitle,
                statusLabel: item.statusLabel,
                statusColor:
                    isActive ? accentColor : AppColors.textSecondary,
                isActive: isActive,
              );
            })
            .toList(growable: false);

        return _buildScaffold(
          context,
          activeDateLabel: dateLabel,
          activeRoleLabel: _roleFilterLabel,
          isRoleFilterActive: _roleFilter != AttendanceRoleFilter.all,
          activeOnDateFilterTap: () => _openDateFilterSheet(context),
          activeOnRoleFilterTap: _cycleRoleFilter,
          activeMembersPresentCount: membersPresent,
          activeMembersPresentSubtext: membersInGym > 0
              ? '$membersInGym in gym'
              : (dateLabel == 'Today' ? 'Today' : dateLabel),
          isMembersSubtextAccent: membersInGym > 0,
          activeTrainersPresentCount: trainersPresent,
          activeTrainersPresentSubtext:
              trainersOnDuty > 0 ? '$trainersOnDuty on duty' : 'On duty',
          isTrainersSubtextAccent: trainersOnDuty > 0,
          activeCheckInsCount: totalCheckIns,
          activeCheckInsSubtext:
              dateLabel == 'Today' ? 'Since 12 AM' : dateLabel,
          activeCheckOutsCount: totalCheckOuts,
          activeCheckOutsSubtext: avgStay == '—' ? 'Today' : 'Avg $avgStay',
          activeOnMemberCheckInTap: mCtrl != null
              ? () => _handleMemberCheckInFlow(context, mCtrl)
              : widget.onMemberCheckInTap,
          activeOnMemberCheckOutTap: mCtrl != null
              ? () => _openMemberCheckOutSheet(context, mCtrl)
              : widget.onMemberCheckOutTap,
          activeOnTrainerCheckInTap: tCtrl != null
              ? () => _openTrainerSheet(context, tCtrl, isCheckIn: true)
              : widget.onTrainerCheckInTap,
          activeOnTrainerCheckOutTap: tCtrl != null
              ? () => _openTrainerSheet(context, tCtrl, isCheckIn: false)
              : widget.onTrainerCheckOutTap,
          activeOnHistoryTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => AttendanceHistoryScreen(
                memberController: mCtrl,
                trainerController: tCtrl,
                initialDate: selectedDate,
                initialRoleFilter: _roleFilter,
              ),
            ),
          ),
          activeRecentActivities: mappedActivities,
        );
      },
    );
  }

  // Uniform app_theme dark matte layout (NO bottom nav bar): header, filters, 2x2 stats, Quick actions + History, Recent activity.
  Widget _buildScaffold(
    BuildContext context, {
    required String activeDateLabel,
    required String activeRoleLabel,
    required bool isRoleFilterActive,
    required VoidCallback? activeOnDateFilterTap,
    required VoidCallback? activeOnRoleFilterTap,
    required int activeMembersPresentCount,
    required String activeMembersPresentSubtext,
    required bool isMembersSubtextAccent,
    required int activeTrainersPresentCount,
    required String activeTrainersPresentSubtext,
    required bool isTrainersSubtextAccent,
    required int activeCheckInsCount,
    required String activeCheckInsSubtext,
    required int activeCheckOutsCount,
    required String activeCheckOutsSubtext,
    required VoidCallback? activeOnMemberCheckInTap,
    required VoidCallback? activeOnMemberCheckOutTap,
    required VoidCallback? activeOnTrainerCheckInTap,
    required VoidCallback? activeOnTrainerCheckOutTap,
    required VoidCallback? activeOnHistoryTap,
    required List<
        ({
          String initials,
          String name,
          String subtitle,
          String statusLabel,
          Color statusColor,
          bool isActive,
        })> activeRecentActivities,
  }) {
    final Color accentColor = context.accentColor;
    final seasonColors = context.seasonColors;
    final Color accentTintSurface = accentColor.withValues(alpha: 0.14);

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
              // Uniform filter pills row.
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  _FilterPill(
                    label: activeDateLabel,
                    textColor: accentColor,
                    backgroundColor: accentTintSurface,
                    borderColor: accentColor.withValues(alpha: 0.35),
                    onTap: activeOnDateFilterTap,
                  ),
                  _FilterPill(
                    label: activeRoleLabel,
                    textColor: isRoleFilterActive
                        ? accentColor
                        : AppColors.textSecondary,
                    backgroundColor: isRoleFilterActive
                        ? accentTintSurface
                        : seasonColors.cardTint,
                    borderColor: isRoleFilterActive
                        ? accentColor.withValues(alpha: 0.35)
                        : seasonColors.borderHighlight,
                    onTap: activeOnRoleFilterTap,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // 2x2 attendance stat cards grid with uniform dark surfaces & accent highlights.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Members present',
                        countText: '$activeMembersPresentCount',
                        subtext: activeMembersPresentSubtext,
                        subtextColor: isMembersSubtextAccent
                            ? accentColor
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Trainers present',
                        countText: '$activeTrainersPresentCount',
                        subtext: activeTrainersPresentSubtext,
                        subtextColor: isTrainersSubtextAccent
                            ? accentColor
                            : AppColors.textSecondary,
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
                        countText: '$activeCheckInsCount',
                        subtext: activeCheckInsSubtext,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AttendanceStatCard(
                        label: 'Check-outs',
                        countText: '$activeCheckOutsCount',
                        subtext: activeCheckOutsSubtext,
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
              // 2x2 quick check-in / check-out actions grid (uniform primary accent & dark surfaces).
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
                        onTap: activeOnMemberCheckInTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Member Check-out',
                        backgroundColor: seasonColors.cardTint,
                        borderColor: seasonColors.borderHighlight,
                        textColor: AppColors.textPrimary,
                        onTap: activeOnMemberCheckOutTap,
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
                        backgroundColor: accentTintSurface,
                        borderColor: accentColor.withValues(alpha: 0.35),
                        textColor: accentColor,
                        onTap: activeOnTrainerCheckInTap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionButton(
                        label: 'Trainer Check-out',
                        backgroundColor: seasonColors.cardTint,
                        borderColor: seasonColors.borderHighlight,
                        textColor: AppColors.textPrimary,
                        onTap: activeOnTrainerCheckOutTap,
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
                borderColor: seasonColors.borderHighlight,
                textColor: AppColors.textPrimary,
                onTap: activeOnHistoryTap,
              ),
              const SizedBox(height: 22),
              const AppText(
                'Recent activity',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
              const SizedBox(height: 12),
              // Recent activity rounded dark card.
              AppCard(
                width: double.infinity,
                borderRadius: 18,
                color: seasonColors.cardTint,
                borderColor: seasonColors.borderHighlight,
                padding: const EdgeInsets.all(16),
                child: activeRecentActivities.isEmpty
                    ? const _RecentActivityEmptyState()
                    : Column(
                        children: [
                          for (int i = 0;
                              i < activeRecentActivities.length;
                              i++) ...[
                            if (i > 0)
                              Divider(
                                color: seasonColors.borderHighlight,
                                height: 22,
                              ),
                            _AttendanceActivityItem(
                              initials: activeRecentActivities[i].initials,
                              name: activeRecentActivities[i].name,
                              subtitle: activeRecentActivities[i].subtitle,
                              statusLabel:
                                  activeRecentActivities[i].statusLabel,
                              statusColor:
                                  activeRecentActivities[i].statusColor,
                              isActive: activeRecentActivities[i].isActive,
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

// Date filter bottom sheet option row widget.
class _DateSheetOption extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final Color accentColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _DateSheetOption({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.borderColor,
    required this.onTap,
  });

  // Compact selectable date option card build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 12,
      color: isSelected
          ? accentColor.withValues(alpha: 0.14)
          : AppColors.background,
      borderColor: isSelected ? accentColor : borderColor,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: onTap,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: isSelected ? accentColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: AppText(
              label,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? accentColor : AppColors.textPrimary,
            ),
          ),
          Icon(
            isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: isSelected ? accentColor : AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

// Searchable Member check-out / Trainer check-in & check-out bottom sheet.
class _AttendancePickerSheet extends StatefulWidget {
  final String title;
  final String searchHint;
  final String emptyTitle;
  final String emptySubtitle;
  final List<AttendancePersonEntry> entries;
  final bool isCheckIn;
  final Future<void> Function(AttendancePersonEntry entry) onSelect;

  const _AttendancePickerSheet({
    required this.title,
    required this.searchHint,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.entries,
    required this.isCheckIn,
    required this.onSelect,
  });

  @override
  State<_AttendancePickerSheet> createState() => _AttendancePickerSheetState();
}

class _AttendancePickerSheetState extends State<_AttendancePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSubmitting = false;

  // Sheet close aakumpol search controller cleanly dispose cheyyan.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Search text match cheyyunna picker entries filter cheyyan.
  List<AttendancePersonEntry> get _filteredEntries {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return widget.entries;
    final compactQuery = query.replaceAll(' ', '');
    return widget.entries.where((entry) {
      final nameMatch = entry.name.toLowerCase().contains(query);
      final phoneMatch =
          entry.phone.replaceAll(' ', '').toLowerCase().contains(compactQuery);
      return nameMatch || phoneMatch;
    }).toList(growable: false);
  }

  // Person tap cheyyumpol double-tap prevent cheythu action execute cheyyan.
  Future<void> _handleSelect(AttendancePersonEntry entry) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onSelect(entry);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  // Sheet avatar (optional Image.file with cacheWidth: 160 or initials fallback) build cheyyan.
  Widget _buildAvatar(
    AttendancePersonEntry entry, {
    required Color bgColor,
    required Color fgColor,
    Color? borderColor,
  }) {
    final photoPath = entry.photoPath?.trim() ?? '';
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: ClipOval(
        child: photoPath.isNotEmpty
            ? Image.file(
                File(photoPath),
                width: 40,
                height: 40,
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppText(
                    entry.initials,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                    maxLines: 1,
                  ),
                ),
              )
            : Center(
                child: AppText(
                  entry.initials,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                  maxLines: 1,
                ),
              ),
      ),
    );
  }

  // Uniform app_theme dark searchable picker bottom sheet UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    final Color accentColor = context.accentColor;
    final seasonColors = context.seasonColors;
    final filtered = _filteredEntries;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: seasonColors.borderHighlight,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: AppText(
                            widget.title,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(18),
                          child: const SizedBox(
                            width: 32,
                            height: 32,
                            child: Icon(
                              Icons.close_rounded,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.entries.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Search',
                        hint: widget.searchHint,
                        controller: _searchController,
                        prefixIcon: Icons.search,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ],
                ),
              ),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.people_outline,
                              color: AppColors.textSecondary,
                              size: 32,
                            ),
                            const SizedBox(height: 10),
                            AppText(
                              widget.entries.isEmpty
                                  ? widget.emptyTitle
                                  : 'No matching results',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            AppText(
                              widget.entries.isEmpty
                                  ? widget.emptySubtitle
                                  : 'Try searching a different name or phone',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final entry = filtered[index];
                          final bool isActive =
                              entry.status == AttendancePersonStatus.inGym;
                          final Color badgeFg = isActive
                              ? accentColor
                              : AppColors.textSecondary;
                          final Color badgeBg = isActive
                              ? accentColor.withValues(alpha: 0.16)
                              : seasonColors.cardTint;
                          final Color badgeBorder = isActive
                              ? accentColor.withValues(alpha: 0.35)
                              : seasonColors.borderHighlight;
                          final bool highlightReady = widget.isCheckIn &&
                              entry.status == AttendancePersonStatus.notIn;

                          return AppCard(
                            borderRadius: 14,
                            color: AppColors.background,
                            borderColor: highlightReady
                                ? accentColor.withValues(alpha: 0.45)
                                : seasonColors.borderHighlight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            onTap: _isSubmitting
                                ? null
                                : () => _handleSelect(entry),
                            child: Row(
                              children: [
                                _buildAvatar(
                                  entry,
                                  bgColor: badgeBg,
                                  fgColor: badgeFg,
                                  borderColor: isActive ? null : badgeBorder,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        entry.name,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        maxLines: 1,
                                      ),
                                      const SizedBox(height: 2),
                                      AppText(
                                        entry.subtitle,
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeBg,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: badgeBorder),
                                  ),
                                  child: AppText(
                                    entry.statusLabel,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: badgeFg,
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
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

  // Compact dark/accent rounded chip UI build cheyyan.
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
  final Color subtextColor;

  const _AttendanceStatCard({
    required this.label,
    required this.countText,
    required this.subtext,
    this.subtextColor = AppColors.textSecondary,
  });

  // Title, large count number, muted/accent caption text render cheyyan.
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
            color: subtextColor,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// Quick Actions grid-inum Attendance History-inum upayogikkunna uniform rounded action button.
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

  // Centered optional icon-um bold label-um ulla action button build cheyyan.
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

// Uniform app_theme tokens upayogikkunna activity row widget.
class _AttendanceActivityItem extends StatelessWidget {
  final String initials;
  final String name;
  final String subtitle;
  final String statusLabel;
  final Color statusColor;
  final bool isActive;

  const _AttendanceActivityItem({
    required this.initials,
    required this.name,
    required this.subtitle,
    required this.statusLabel,
    required this.statusColor,
    required this.isActive,
  });

  // Circular initials avatar, name/subtitle, uniform active/neutral status pill build cheyyan.
  @override
  Widget build(BuildContext context) {
    final seasonColors = context.seasonColors;
    final Color surfaceBg = isActive
        ? statusColor.withValues(alpha: 0.16)
        : AppColors.background;
    final Color pillBorder = isActive
        ? statusColor.withValues(alpha: 0.35)
        : seasonColors.borderHighlight;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: surfaceBg,
            shape: BoxShape.circle,
            border: isActive ? null : Border.all(color: pillBorder),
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
            color: surfaceBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pillBorder),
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
