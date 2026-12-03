import 'package:flutter/material.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  // Home dashboard screeninte full UI (stats, revenue, expiring list, bottom bar) build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _DashboardHeader(),
              const SizedBox(height: 18),
              AppButton(
                text: 'Add Member',
                icon: Icons.add,
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.addMember),
              ),
              const SizedBox(height: 14),
              AppCard(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.pendingDues),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            'Pending Dues',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 6),
                          AppText(
                            '₹14,500',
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
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.pendingDues),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.revenue),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            'This Month Revenue',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            maxLines: 1,
                          ),
                          SizedBox(height: 8),
                          AppText(
                            '₹86,000',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryOrange,
                          ),
                          SizedBox(height: 6),
                          AppText(
                            '+8.9% vs last mo',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.successGreen,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppCard(
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.revenue),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            'Last Month',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            maxLines: 1,
                          ),
                          SizedBox(height: 8),
                          AppText(
                            '₹79,000',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          SizedBox(height: 6),
                          AppText(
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
                      value: '6',
                      label: 'Expiring\nin 3 Days',
                      valueColor: AppColors.primaryOrange,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.expiringSoon),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatSummaryCard(
                      value: '2',
                      label: '3-Mo\nRe-Admission',
                      valueColor: AppColors.textPrimary,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.removedMembers,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatSummaryCard(
                      value: '4',
                      label: 'Pending',
                      valueColor: AppColors.errorRed,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.pendingDues),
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
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.expiringSoon),
                    child: const AppText(
                      '6 Members',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryOrange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _ExpiringMemberCard(
                initials: 'RK',
                name: 'Rohan Kulkarni',
                plan: 'Monthly',
                expiryText: 'Expires Tomorrow',
              ),
              const SizedBox(height: 10),
              const _ExpiringMemberCard(
                initials: 'AS',
                name: 'Ananya Sharma',
                plan: 'Quarterly',
                expiryText: '2 Days Left',
              ),
              const SizedBox(height: 10),
              const _ExpiringMemberCard(
                initials: 'VN',
                name: 'Vikram Nair',
                plan: 'Monthly + PT',
                expiryText: '3 Days Left',
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.addMember),
        backgroundColor: AppColors.primaryOrange,
        foregroundColor: AppColors.textPrimary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const _DashboardBottomBar(),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader();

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
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'IRON PULSE GYM',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                maxLines: 1,
              ),
              SizedBox(height: 2),
              AppText(
                '142 Active Members • Offline',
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
          onTap: () => Navigator.pushNamed(context, AppRoutes.membersList),
        ),
        const SizedBox(width: 8),
        _HeaderIconButton(
          icon: Icons.settings_outlined,
          onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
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
  final String initials;
  final String name;
  final String plan;
  final String expiryText;

  const _ExpiringMemberCard({
    required this.initials,
    required this.name,
    required this.plan,
    required this.expiryText,
  });

  // Fee expire aakan pokunna oro member card-um (call icon + Renew button) build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: () => Navigator.pushNamed(context, AppRoutes.memberDetail),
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
                initials,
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
                  name,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  maxLines: 1,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    AppText(
                      '$plan • ',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    Flexible(
                      child: AppText(
                        expiryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryOrange,
                        maxLines: 1,
                      ),
                    ),
                  ],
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
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.feeRenewal),
          ),
        ],
      ),
    );
  }
}

class _DashboardBottomBar extends StatelessWidget {
  const _DashboardBottomBar();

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
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.membersList),
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.event_available_outlined,
                  label: 'Attendance',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.attendance),
                ),
              ),
              Expanded(
                child: _BottomNavItem(
                  icon: Icons.groups_outlined,
                  label: 'Trainers',
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.settings),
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
