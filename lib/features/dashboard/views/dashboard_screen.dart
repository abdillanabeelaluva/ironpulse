import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/dashboard/controllers/dashboard_controller.dart';
import 'package:ironpulse/features/dashboard/models/dashboard_model.dart';
import 'package:ironpulse/features/dashboard/views/add_new_person_sheet.dart';

class DashboardScreen extends StatelessWidget {
  DashboardScreen({super.key});

  final DashboardController _controller = DashboardController();

  // Amount Indian Rupee format-il (e.g., 14,500) format cheythu UI-il kaanikkan.
  String _formatAmount(double amount) =>
      NumberFormat('#,##0', 'en_IN').format(amount.round());

  // Home dashboard screeninte full UI (Hive data listen cheythu) build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller.dashboardListenable,
          builder: (context, _) {
            final DashboardModel data = _controller.data;
            final String gymName = data.gymName ?? 'IRON PULSE GYM';

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardHeader(
                    gymName: gymName,
                    activeMembersCount: data.activeMembersCount,
                    onSearchTap: _controller.toggleSearch,
                    onSettingsTap: () => _controller.openSettings(context),
                  ),
                  if (_controller.isSearchOpen.value) ...[
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Search Expiring Members',
                      hint: 'Search by name or phone...',
                      controller: _controller.searchController,
                      prefixIcon: Icons.search,
                      suffixIcon: IconButton(
                        onPressed: _controller.toggleSearch,
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  AppButton(
                    text: 'Add Member',
                    icon: Icons.add,
                    onPressed: () => _controller.openAddMember(context),
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    onTap: () => _controller.openPendingDues(context),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'Pending Dues',
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 6),
                              AppText(
                                '₹${_formatAmount(data.pendingDuesAmount)}',
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.errorRed,
                              ),
                            ],
                          ),
                        ),
                        AppButton(
                          text: 'Collect',
                          trailingIcon: Icons.arrow_forward,
                          width: 108,
                          height: 36,
                          borderRadius: 20,
                          fontSize: 12,
                          iconSize: 14,
                          color: AppColors.border,
                          iconColor: AppColors.errorRed,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onPressed: () => _controller.openPendingDues(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppCard(
                          onTap: () => _controller.openRevenueHistory(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'This Month Revenue',
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                maxLines: 1,
                              ),
                              const SizedBox(height: 8),
                              AppText(
                                '₹${_formatAmount(data.thisMonthRevenue)}',
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryOrange,
                              ),
                              const SizedBox(height: 6),
                              AppText(
                                data.revenueComparisonText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.successGreen,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppCard(
                          onTap: () => _controller.openRevenueHistory(context),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                'Last Month',
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                maxLines: 1,
                              ),
                              const SizedBox(height: 8),
                              AppText(
                                '₹${_formatAmount(data.lastMonthRevenue)}',
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                              const SizedBox(height: 6),
                              const AppText(
                                '12-Month History ›',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primaryOrange,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatSummaryCard(
                          value: '${data.expiringIn3DaysCount}',
                          label: 'Expiring\nin 3 Days',
                          valueColor: AppColors.primaryOrange,
                          onTap: () => _controller.openExpiringSoon(context),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatSummaryCard(
                          value: '${data.reAdmissionCount}',
                          label: '3-Mo\nRe-Admission',
                          valueColor: AppColors.textPrimary,
                          onTap: () => _controller.openRemovedMembers(context),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatSummaryCard(
                          value: '${data.pendingCount}',
                          label: 'Pending',
                          valueColor: AppColors.errorRed,
                          onTap: () => _controller.openPendingDues(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppText(
                        'Fees Expiring in 3 Days',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      GestureDetector(
                        onTap: () => _controller.openExpiringSoon(context),
                        child: AppText(
                          '${data.expiringIn3DaysCount} Members',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data.expiringMembers.isEmpty)
                    const AppCard(
                      width: double.infinity,
                      child: Center(
                        child: AppText(
                          'No fees expiring in the next 3 days',
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    for (int i = 0; i < data.expiringMembers.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _ExpiringMemberCard(
                        item: data.expiringMembers[i],
                        onCardTap: () => _controller.openMemberDetail(
                          context,
                          data.expiringMembers[i].id,
                        ),
                        onRenewTap: () => _controller.openFeeRenewal(
                          context,
                          data.expiringMembers[i].id,
                        ),
                      ),
                    ],
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const AddNewPersonSheet(),
        ),
        
        backgroundColor: AppColors.primaryOrange,
        foregroundColor: AppColors.textPrimary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: _DashboardBottomBar(
        onMembersTap: () => _controller.openMembersList(context),
        onAttendanceTap: () => _controller.openAttendance(context),
        onTrainersTap: () => _controller.openSettings(context),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String gymName;
  final int activeMembersCount;
  final VoidCallback onSearchTap;
  final VoidCallback onSettingsTap;

  const _DashboardHeader({
    required this.gymName,
    required this.activeMembersCount,
    required this.onSearchTap,
    required this.onSettingsTap,
  });

  // Top header-il gym logo, peru, active count, search/settings buttons build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 40,
          height: 40,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                gymName,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                maxLines: 1,
              ),
              const SizedBox(height: 2),
              AppText(
                '$activeMembersCount Active Members • Offline',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.successGreen,
                maxLines: 1,
              ),
            ],
          ),
        ),
        _HeaderIconButton(
          icon: Icons.search,
          onTap: onSearchTap,
        ),
        const SizedBox(width: 8),
        _HeaderIconButton(
          icon: Icons.settings_outlined,
          onTap: onSettingsTap,
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  // Header-ile circular search/settings icon button build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      width: 40,
      height: 40,
      borderRadius: 20,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Center(
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}

class _StatSummaryCard extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;
  final VoidCallback onTap;

  const _StatSummaryCard({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.onTap,
  });

  // Dashboard-ile 3 small summary stat cards (count + label) build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      height: 100,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppText(
            value,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
          const SizedBox(height: 6),
          AppText(
            label,
            fontSize: 11,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

class _ExpiringMemberCard extends StatelessWidget {
  final ExpiringMemberItem item;
  final VoidCallback onCardTap;
  final VoidCallback onRenewTap;

  const _ExpiringMemberCard({
    required this.item,
    required this.onCardTap,
    required this.onRenewTap,
  });

  // Fee expire aakan pokunna oro member card-um (call icon + Renew button) build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: onCardTap,
      child: Row(
        children: [
          AppCard(
            width: 40,
            height: 40,
            borderRadius: 20,
            padding: EdgeInsets.zero,
            color: AppColors.primaryOrange.withValues(alpha: 0.14),
            borderColor: AppColors.primaryOrange.withValues(alpha: 0.35),
            child: Center(
              child: AppText(
                item.initials,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryOrange,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  item.name,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  maxLines: 1,
                ),
                const SizedBox(height: 3),
                AppText(
                  item.subtitle,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primaryOrange,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppCard(
            width: 34,
            height: 34,
            borderRadius: 17,
            padding: EdgeInsets.zero,
            color: AppColors.successGreen.withValues(alpha: 0.12),
            borderColor: AppColors.successGreen.withValues(alpha: 0.35),
            child: const Center(
              child: Icon(
                Icons.call,
                size: 16,
                color: AppColors.successGreen,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppButton(
            text: 'Renew',
            width: 72,
            height: 34,
            borderRadius: 18,
            fontSize: 12,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onPressed: onRenewTap,
          ),
        ],
      ),
    );
  }
}

class _DashboardBottomBar extends StatelessWidget {
  final VoidCallback onMembersTap;
  final VoidCallback onAttendanceTap;
  final VoidCallback onTrainersTap;

  const _DashboardBottomBar({
    required this.onMembersTap,
    required this.onAttendanceTap,
    required this.onTrainersTap,
  });

  // Members, Attendance, Trainers navigation ullla bottom bar build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardSurface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.people_outline,
                  label: 'Members',
                  onTap: onMembersTap,
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.event_available_outlined,
                  label: 'Attendance',
                  onTap: onAttendanceTap,
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.groups_outlined,
                  label: 'Trainers',
                  onTap: onTrainersTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  // Bottom bar-ile oro icon + label tab item build cheyyan.
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: AppColors.textSecondary),
          const SizedBox(height: 4),
          AppText(
            label,
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
