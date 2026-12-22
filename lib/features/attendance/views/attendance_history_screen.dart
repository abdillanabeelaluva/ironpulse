import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/attendance/controllers/member_attendance_controller.dart';
import 'package:ironpulse/features/attendance/controllers/trainer_attendance_controller.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';

// Date/role filter-um uniform app_theme tokens-um ulla Attendance History screen (zero Hive imports).
class AttendanceHistoryScreen extends StatefulWidget {
  final MemberAttendanceController? memberController;
  final TrainerAttendanceController? trainerController;
  final DateTime? initialDate;
  final AttendanceRoleFilter initialRoleFilter;

  // Split member/trainer controllers accept cheyyunna constructor.
  const AttendanceHistoryScreen({
    super.key,
    this.memberController,
    this.trainerController,
    this.initialDate,
    this.initialRoleFilter = AttendanceRoleFilter.all,
  });

  // AttendanceHistoryScreen state object create cheyyan.
  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  late DateTime _selectedDate;
  late AttendanceRoleFilter _roleFilter;

  // Initial date & role filter controllers-il ninno default-il ninno initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _selectedDate = AttendanceFormatters.dateOnly(
      widget.initialDate ??
          widget.memberController?.selectedDate ??
          widget.trainerController?.selectedDate ??
          DateTime.now(),
    );
    _roleFilter = widget.initialRoleFilter;
  }

  // Date-only equality check helper.
  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Custom calendar date picker open cheythu selected date update cheyyan.
  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  // Randu controllers-il ninnum selected date & role filter match cheyyunna activities merge & sort cheyyan.
  List<AttendanceActivityViewData> _combinedActivities() {
    final List<AttendanceActivityViewData> items = [];
    if (_roleFilter == AttendanceRoleFilter.all ||
        _roleFilter == AttendanceRoleFilter.member) {
      items.addAll(
        widget.memberController?.memberActivitiesFor(_selectedDate) ?? const [],
      );
    }
    if (_roleFilter == AttendanceRoleFilter.all ||
        _roleFilter == AttendanceRoleFilter.trainer) {
      items.addAll(
        widget.trainerController?.trainerActivitiesFor(_selectedDate) ??
            const [],
      );
    }
    items.sort((a, b) => b.sortTimestamp.compareTo(a.sortTimestamp));
    return items;
  }

  // Filtered date/role stats, uniform accent chips, lazy ListView.separated history render cheyyan.
  @override
  Widget build(BuildContext context) {
    final Color accentColor = context.accentColor;
    final seasonColors = context.seasonColors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final bool isToday = _isSameDay(_selectedDate, today);
    final bool isYesterday = _isSameDay(_selectedDate, yesterday);
    final bool isCustomDate = !isToday && !isYesterday;

    final List<Listenable> listenables = [
      if (widget.memberController != null) widget.memberController!,
      if (widget.trainerController != null) widget.trainerController!,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge(listenables),
          builder: (context, _) {
            final items = _combinedActivities();
            final checkedOutCount =
                items.where((e) => e.checkOutTime != null).length;
            final String avgDurationText =
                AttendanceFormatters.averageDurationTextFromDurations(
              items.map((e) => e.duration),
            );
            final String dateSubtitle = AttendanceFormatters.formatDateLabel(
              _selectedDate,
              includeYear: true,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 16, 10),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.maybePop(context),
                        borderRadius: BorderRadius.circular(20),
                        child: const SizedBox(
                          width: 38,
                          height: 38,
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textPrimary,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Attendance History',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              maxLines: 1,
                            ),
                            const SizedBox(height: 2),
                            AppText(
                              dateSubtitle,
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
                // Date quick-select chips.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _HistoryFilterChip(
                        label: 'Today',
                        isSelected: isToday,
                        accentColor: accentColor,
                        onTap: () => setState(() => _selectedDate = today),
                      ),
                      const SizedBox(width: 8),
                      _HistoryFilterChip(
                        label: 'Yesterday',
                        isSelected: isYesterday,
                        accentColor: accentColor,
                        onTap: () => setState(() => _selectedDate = yesterday),
                      ),
                      const SizedBox(width: 8),
                      _HistoryFilterChip(
                        label: isCustomDate
                            ? AttendanceFormatters.formatDateLabel(
                                _selectedDate,
                              )
                            : 'Pick Date',
                        icon: Icons.calendar_today_outlined,
                        isSelected: isCustomDate,
                        accentColor: accentColor,
                        onTap: _pickCustomDate,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Role filter chips (All / Members / Trainers).
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _HistoryFilterChip(
                        label: 'All',
                        isSelected: _roleFilter == AttendanceRoleFilter.all,
                        accentColor: accentColor,
                        onTap: () => setState(
                          () => _roleFilter = AttendanceRoleFilter.all,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _HistoryFilterChip(
                        label: 'Members',
                        isSelected: _roleFilter == AttendanceRoleFilter.member,
                        accentColor: accentColor,
                        onTap: () => setState(
                          () => _roleFilter = AttendanceRoleFilter.member,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _HistoryFilterChip(
                        label: 'Trainers',
                        isSelected: _roleFilter == AttendanceRoleFilter.trainer,
                        accentColor: accentColor,
                        onTap: () => setState(
                          () => _roleFilter = AttendanceRoleFilter.trainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Compact day summary strip.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppCard(
                    borderRadius: 16,
                    color: seasonColors.cardTint,
                    borderColor: seasonColors.borderHighlight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SummaryMetric(
                            label: 'Check-ins',
                            value: '${items.length}',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: seasonColors.borderHighlight,
                        ),
                        Expanded(
                          child: _SummaryMetric(
                            label: 'Check-outs',
                            value: '$checkedOutCount',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: seasonColors.borderHighlight,
                        ),
                        Expanded(
                          child: _SummaryMetric(
                            label: 'Avg stay',
                            value: avgDurationText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Lazy ListView.separated history records list.
                Expanded(
                  child: items.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: AppCard(
                            width: double.infinity,
                            borderRadius: 18,
                            color: seasonColors.cardTint,
                            borderColor: seasonColors.borderHighlight,
                            padding: const EdgeInsets.symmetric(
                              vertical: 28,
                              horizontal: 16,
                            ),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  color: AppColors.textSecondary,
                                  size: 34,
                                ),
                                SizedBox(height: 10),
                                AppText(
                                  'No attendance records found',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 4),
                                AppText(
                                  'Try another date or filter option',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final bool isActive =
                                item.tone != AttendanceActivityTone.checkedOut;
                            final Color avatarBg = isActive
                                ? accentColor.withValues(alpha: 0.16)
                                : AppColors.background;
                            final Color fgColor = isActive
                                ? accentColor
                                : AppColors.textSecondary;
                            final Color pillBorder = isActive
                                ? accentColor.withValues(alpha: 0.35)
                                : seasonColors.borderHighlight;
                            final roleLabel = item.personType == 'trainer'
                                ? 'Trainer'
                                : 'Member';

                            return AppCard(
                              borderRadius: 16,
                              color: seasonColors.cardTint,
                              borderColor: seasonColors.borderHighlight,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: avatarBg,
                                          shape: BoxShape.circle,
                                          border: isActive
                                              ? null
                                              : Border.all(color: pillBorder),
                                        ),
                                        child: Center(
                                          child: AppText(
                                            item.initials,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: fgColor,
                                            maxLines: 1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            AppText(
                                              item.name,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              maxLines: 1,
                                            ),
                                            const SizedBox(height: 2),
                                            AppText(
                                              roleLabel,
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
                                          horizontal: 11,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: avatarBg,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(color: pillBorder),
                                        ),
                                        child: AppText(
                                          item.statusLabel,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: fgColor,
                                          maxLines: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: seasonColors.borderHighlight,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _TimeColumn(
                                            label: 'Check-in',
                                            value: item.checkInTimeText,
                                          ),
                                        ),
                                        Expanded(
                                          child: _TimeColumn(
                                            label: 'Check-out',
                                            value: item.checkOutTimeText,
                                          ),
                                        ),
                                        Expanded(
                                          child: _TimeColumn(
                                            label: 'Duration',
                                            value: item.durationText,
                                            alignEnd: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Reusable dark rounded filter chip for history date/role selection.
class _HistoryFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  const _HistoryFilterChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  // Selected / unselected pill chip build cheyyan.
  @override
  Widget build(BuildContext context) {
    final seasonColors = context.seasonColors;

    return AppCard(
      borderRadius: 20,
      color: isSelected
          ? accentColor.withValues(alpha: 0.16)
          : seasonColors.cardTint,
      borderColor: isSelected ? accentColor : seasonColors.borderHighlight,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 13,
              color: isSelected ? accentColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
          ],
          AppText(
            label,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? accentColor : AppColors.textSecondary,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

// Summary strip-ile single metric column widget.
class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({
    required this.label,
    required this.value,
  });

  // Centered value + label metric build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          value,
          fontSize: 16,
          fontWeight: FontWeight.w800,
          maxLines: 1,
        ),
        const SizedBox(height: 2),
        AppText(
          label,
          fontSize: 11,
          color: AppColors.textSecondary,
          maxLines: 1,
        ),
      ],
    );
  }
}

// Check-in / Check-out / Duration mini column widget.
class _TimeColumn extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _TimeColumn({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  // Compact time label + value render cheyyan.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        AppText(
          label,
          fontSize: 10.5,
          color: AppColors.textSecondary,
          maxLines: 1,
        ),
        const SizedBox(height: 2),
        AppText(
          value,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          maxLines: 1,
        ),
      ],
    );
  }
}
