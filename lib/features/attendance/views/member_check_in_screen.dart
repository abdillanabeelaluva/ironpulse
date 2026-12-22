import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/attendance/controllers/member_attendance_controller.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// Trainer Check-in.png mockup Member Check-in layout aakki adapt cheytha screen (zero Hive imports, uniform app_theme tokens).
class MemberCheckInScreen extends StatefulWidget {
  final MemberModel? initialMember;
  final MemberAttendanceController controller;

  // Selected member-um dedicated MemberAttendanceController-um accept cheyyunna constructor.
  const MemberCheckInScreen({
    super.key,
    this.initialMember,
    required this.controller,
  });

  // MemberCheckInScreen-inu search-um selected member state-um manage cheyyunna state create cheyyan.
  @override
  State<MemberCheckInScreen> createState() => _MemberCheckInScreenState();
}

class _MemberCheckInScreenState extends State<MemberCheckInScreen> {
  final TextEditingController _searchController = TextEditingController();
  MemberModel? _selectedMember;
  bool _isSubmitting = false;

  // Initial selected member assign cheyyan.
  @override
  void initState() {
    super.initState();
    _selectedMember = widget.initialMember;
  }

  // Screen close aakumpol search controller cleanly dispose cheyyan.
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Member ID compact aayi card subtitle-il kaanikkan format cheyyan.
  String _formatShortId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return '--';
    return trimmed.length > 10 ? trimmed.substring(trimmed.length - 8) : trimmed;
  }

  // Member plan label fallback-ode resolve cheyyan.
  String _planLabel(MemberModel member) {
    final name = member.planName.trim();
    if (name.isNotEmpty) return name;
    return member.planMonths == 1 ? 'Monthly' : '${member.planMonths} Months';
  }

  // Member remaining days display text build cheyyan.
  String _daysLeftLabel(int daysLeft) {
    if (daysLeft < 0) return '${-daysLeft}d ago';
    if (daysLeft == 0) return 'Today';
    return '${daysLeft}d';
  }

  // Search query match cheyyunna active members filter cheyyan (name, phone, ID).
  List<MemberModel> _matchingMembers() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final compactQuery = query.replaceAll(' ', '');
    return widget.controller.activeMembers.where((m) {
      final nameMatch = m.name.toLowerCase().contains(query);
      final phoneMatch =
          m.phone.replaceAll(' ', '').toLowerCase().contains(compactQuery);
      final idMatch = m.id.toLowerCase().contains(query);
      return nameMatch || phoneMatch || idMatch;
    }).toList(growable: false);
  }

  // Confirm Check-in tap: controller vazhi Hive save + duplicate guard feedback + pop on success.
  Future<void> _handleConfirmCheckIn() async {
    final member = _selectedMember;
    if (member == null || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    final result = await widget.controller.checkInMember(member);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final Color accentColor = context.accentColor;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              result.success ? accentColor : AppColors.errorRed,
          content: AppText(result.message),
        ),
      );

    if (result.success) {
      Navigator.pop(context, result);
    }
  }

  // Avatar (real photo with cacheWidth: 160 or tinted initials circle) build cheyyan.
  Widget _buildAvatar({
    required String name,
    required String? photoPath,
    required Color backgroundColor,
    required Color foregroundColor,
    double size = 56,
  }) {
    final cleanPath = photoPath?.trim() ?? '';
    final initials = AttendanceFormatters.buildInitials(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: cleanPath.isNotEmpty
            ? Image.file(
                File(cleanPath),
                width: size,
                height: size,
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppText(
                    initials,
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w700,
                    color: foregroundColor,
                    maxLines: 1,
                  ),
                ),
              )
            : Center(
                child: AppText(
                  initials,
                  fontSize: size * 0.34,
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                  maxLines: 1,
                ),
              ),
      ),
    );
  }

  // Live selected member card, verification rows, members in gym card, bottom CTAs render cheyyan.
  @override
  Widget build(BuildContext context) {
    final Color accentColor = context.accentColor;
    final seasonColors = context.seasonColors;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final member = _selectedMember;
            final AttendanceModel? todayRecord = member != null
                ? widget.controller.getTodayRecordForMember(member.id)
                : null;
            final int? daysLeft = member != null
                ? widget.controller.daysLeftForMember(member)
                : null;
            final bool isMembershipActive = daysLeft != null && daysLeft >= 0;
            final bool hasValidId = member != null && member.id.trim().isNotEmpty;
            final List<MemberModel> searchResults = _matchingMembers();
            final List<AttendanceModel> inGymMembers =
                widget.controller.membersCurrentlyInGym;

            final String statusLabel;
            final Color statusBg;
            final Color statusFg;
            final Color? statusBorder;
            if (todayRecord == null) {
              statusLabel = 'Not in';
              statusBg = AppColors.background;
              statusFg = AppColors.textSecondary;
              statusBorder = seasonColors.borderHighlight;
            } else if (todayRecord.isCheckedOut) {
              statusLabel = 'Checked out';
              statusBg = AppColors.background;
              statusFg = AppColors.textSecondary;
              statusBorder = seasonColors.borderHighlight;
            } else {
              statusLabel = 'In gym';
              statusBg = accentColor.withValues(alpha: 0.16);
              statusFg = accentColor;
              statusBorder = accentColor.withValues(alpha: 0.35);
            }

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Back chevron, bold title, muted subtitle.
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
                                    'Member Check-in',
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    maxLines: 1,
                                  ),
                                  SizedBox(height: 3),
                                  AppText(
                                    'Mark member entry',
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Search bar to switch active member inline.
                        TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by name, phone or ID',
                            hintStyle: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                            ),
                            filled: true,
                            fillColor: seasonColors.cardTint,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    icon: const Icon(
                                      Icons.close,
                                      color: AppColors.textSecondary,
                                      size: 18,
                                    ),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: seasonColors.borderHighlight,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: seasonColors.borderHighlight,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: accentColor,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        // Inline search dropdown results when user types a query.
                        if (_searchController.text.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          AppCard(
                            width: double.infinity,
                            borderRadius: 14,
                            color: seasonColors.cardTint,
                            borderColor: seasonColors.borderHighlight,
                            padding: const EdgeInsets.all(10),
                            child: searchResults.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: AppText(
                                      'No matching active members',
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                      textAlign: TextAlign.center,
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (int i = 0;
                                          i < searchResults.length;
                                          i++) ...[
                                        if (i > 0)
                                          Divider(
                                            color: seasonColors.borderHighlight,
                                            height: 12,
                                          ),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: () {
                                            setState(() {
                                              _selectedMember =
                                                  searchResults[i];
                                              _searchController.clear();
                                            });
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                              horizontal: 4,
                                            ),
                                            child: Row(
                                              children: [
                                                _buildAvatar(
                                                  name: searchResults[i].name,
                                                  photoPath: searchResults[i]
                                                      .photoPath,
                                                  backgroundColor: accentColor
                                                      .withValues(alpha: 0.16),
                                                  foregroundColor: accentColor,
                                                  size: 36,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      AppText(
                                                        searchResults[i].name,
                                                        fontSize: 13.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        maxLines: 1,
                                                      ),
                                                      AppText(
                                                        '${_formatShortId(searchResults[i].id)} | ${_planLabel(searchResults[i])}',
                                                        fontSize: 11.5,
                                                        color: AppColors
                                                            .textSecondary,
                                                        maxLines: 1,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        // Selected Member Card matching mockup structure (pill below subtitle + 3-col metrics).
                        AppCard(
                          width: double.infinity,
                          borderRadius: 18,
                          color: seasonColors.cardTint,
                          borderColor: seasonColors.borderHighlight,
                          padding: const EdgeInsets.all(16),
                          child: member == null
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.person_search_outlined,
                                        color: AppColors.textSecondary,
                                        size: 32,
                                      ),
                                      SizedBox(height: 8),
                                      AppText(
                                        'No member selected',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      SizedBox(height: 4),
                                      AppText(
                                        'Search above to pick an active member',
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildAvatar(
                                          name: member.name,
                                          photoPath: member.photoPath,
                                          backgroundColor:
                                              accentColor.withValues(alpha: 0.16),
                                          foregroundColor: accentColor,
                                          size: 56,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              AppText(
                                                member.name,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                maxLines: 1,
                                              ),
                                              const SizedBox(height: 3),
                                              AppText(
                                                '${_formatShortId(member.id)} | ${_planLabel(member)}',
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                                maxLines: 1,
                                              ),
                                              const SizedBox(height: 10),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: statusBg,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: statusBorder,
                                                  ),
                                                ),
                                                child: AppText(
                                                  statusLabel,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: statusFg,
                                                  maxLines: 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Divider(
                                      color: seasonColors.borderHighlight,
                                      height: 28,
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _InfoMetricColumn(
                                            label: 'Plan',
                                            value: _planLabel(member),
                                          ),
                                        ),
                                        Expanded(
                                          child: _InfoMetricColumn(
                                            label: 'Days left',
                                            value: _daysLeftLabel(daysLeft ?? 0),
                                            valueColor: isMembershipActive
                                                ? AppColors.textPrimary
                                                : AppColors.errorRed,
                                          ),
                                        ),
                                        Expanded(
                                          child: _InfoMetricColumn(
                                            label: 'Phone',
                                            value:
                                                member.phone.trim().isNotEmpty
                                                    ? member.phone.trim()
                                                    : '—',
                                            alignEnd: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 20),
                        // Verification checklist rows matching mockup's compact dark/orange icon rows.
                        _VerificationCheckRow(
                          label: 'ID verified',
                          isPassed: hasValidId,
                          accentColor: accentColor,
                        ),
                        const SizedBox(height: 12),
                        _VerificationCheckRow(
                          label: isMembershipActive
                              ? 'Membership active'
                              : 'Membership expired',
                          isPassed: isMembershipActive,
                          accentColor: accentColor,
                          failColor: AppColors.errorRed,
                        ),
                        const SizedBox(height: 12),
                        _VerificationCheckRow(
                          label: todayRecord == null
                              ? 'Entry confirmed'
                              : 'Already checked in today',
                          isPassed: member != null && todayRecord == null,
                          accentColor: accentColor,
                        ),
                        const SizedBox(height: 24),
                        // Live "Members in gym" card with heading inside card matching mockup.
                        AppCard(
                          width: double.infinity,
                          borderRadius: 18,
                          color: seasonColors.cardTint,
                          borderColor: seasonColors.borderHighlight,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'Members in gym',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                              const SizedBox(height: 14),
                              if (inGymMembers.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(
                                          Icons.groups_outlined,
                                          color: AppColors.textSecondary,
                                          size: 26,
                                        ),
                                        SizedBox(height: 6),
                                        AppText(
                                          'No members currently in gym',
                                          fontSize: 13,
                                          color: AppColors.textSecondary,
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                for (int i = 0;
                                    i < inGymMembers.length;
                                    i++) ...[
                                  if (i > 0)
                                    Divider(
                                      color: seasonColors.borderHighlight,
                                      height: 20,
                                    ),
                                  Builder(
                                    builder: (context) {
                                      final record = inGymMembers[i];
                                      final activeMatch = widget.controller
                                          .findActiveMemberById(
                                        record.personId,
                                      );
                                      final planText = activeMatch != null
                                          ? _planLabel(activeMatch)
                                          : 'Member';
                                      final fullTime =
                                          AttendanceFormatters.formatTime(
                                        record.checkInTime,
                                      );
                                      final shortTime =
                                          fullTime.split(' ').first;
                                      return Row(
                                        children: [
                                          _buildAvatar(
                                            name: record.personName,
                                            photoPath: activeMatch?.photoPath,
                                            backgroundColor: accentColor
                                                .withValues(alpha: 0.16),
                                            foregroundColor: accentColor,
                                            size: 38,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                AppText(
                                                  record.personName,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  maxLines: 1,
                                                ),
                                                const SizedBox(height: 2),
                                                AppText(
                                                  '$planText | $fullTime',
                                                  fontSize: 11.5,
                                                  color:
                                                      AppColors.textSecondary,
                                                  maxLines: 1,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          AppText(
                                            shortTime,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                            maxLines: 1,
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Bottom pinned actions (solid orange Confirm Check-in + dark Cancel).
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppButton(
                          key: const Key('confirm_member_checkin_btn'),
                          text: 'Confirm Check-in',
                          color: accentColor,
                          textColor: AppColors.textPrimary,
                          borderRadius: 14,
                          height: 52,
                          isLoading: _isSubmitting,
                          onPressed: (member == null || _isSubmitting)
                              ? null
                              : _handleConfirmCheckIn,
                        ),
                        const SizedBox(height: 10),
                        AppCard(
                          width: double.infinity,
                          borderRadius: 14,
                          color: seasonColors.cardTint,
                          borderColor: seasonColors.borderHighlight,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onTap: () => Navigator.pop(context),
                          child: const Center(
                            child: AppText(
                              'Cancel',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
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

// Selected member card 3-column metadata metric widget.
class _InfoMetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  const _InfoMetricColumn({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
  });

  // Label + bold value compact column build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        AppText(
          label,
          fontSize: 11,
          color: AppColors.textSecondary,
          maxLines: 1,
        ),
        const SizedBox(height: 4),
        AppText(
          value,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: valueColor ?? AppColors.textPrimary,
          maxLines: 1,
        ),
      ],
    );
  }
}

// Verification checklist row matching mockup's tinted rounded-square orange check icon + label.
class _VerificationCheckRow extends StatelessWidget {
  final String label;
  final bool isPassed;
  final Color accentColor;
  final Color? failColor;

  const _VerificationCheckRow({
    required this.label,
    required this.isPassed,
    required this.accentColor,
    this.failColor,
  });

  // Compact borderless leading badge + label verification row build cheyyan.
  @override
  Widget build(BuildContext context) {
    final Color iconColor =
        isPassed ? accentColor : (failColor ?? AppColors.textSecondary);

    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(
            isPassed ? Icons.check_rounded : Icons.error_outline_rounded,
            size: 15,
            color: iconColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AppText(
            label,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: isPassed
                ? AppColors.textSecondary
                : (failColor ?? AppColors.textSecondary),
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}

