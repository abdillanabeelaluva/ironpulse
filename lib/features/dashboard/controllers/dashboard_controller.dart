import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/features/dashboard/models/dashboard_model.dart';

// DashboardScreen-ile ella Hive data reading, calculations, navigation enniva nadathunna controller.
class DashboardController {
  // Search bar-il type cheyyunna text edukkanulla controller.
  final TextEditingController searchController = TextEditingController();

  // Top-ile search bar open aano closed aano enn UI-ye ariyikkanulla notifier.
  final ValueNotifier<bool> isSearchOpen = ValueNotifier<bool>(false);

  // Hive boxes-ilum search bar-ilum undakunna mattangal orumichu listen cheyyan.
  Listenable get dashboardListenable => Listenable.merge([
        HiveService.settingsBox.listenable(),
        HiveService.membersBox.listenable(),
        HiveService.paymentsBox.listenable(),
        searchController,
        isSearchOpen,
      ]);

  // Time ozhivakki innathe Year, Month, Day mathram edukkan (date comparison thettathirikkan).
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  // Hive boxes-il ninnu data eduthu complete DashboardModel build cheyyunna main getter.
  DashboardModel get data {
    // Settings box-il ninnu gym name edukkunnu (set cheythittillel null aakum).
    final rawName = HiveService.settingsBox.get('gym_name');
    final String? gymName =
        (rawName is String && rawName.trim().isNotEmpty) ? rawName : null;

    // Members box-um Payments box-um empty aanenkil ella counts-um 0 aayi return cheyyunnu.
    if (HiveService.membersBox.isEmpty && HiveService.paymentsBox.isEmpty) {
      return DashboardModel(gymName: gymName);
    }

    // Date comparisons-nu vendiya dates set cheyyunnu.
    final today = _today;
    final threeDaysLater = today.add(const Duration(days: 3));
    final ninetyDaysAgo = today.subtract(const Duration(days: 90));
    final query = searchController.text.trim().toLowerCase();

    // Removed aakatha ella active members-ineyum Hive-il ninnu filter cheythu edukkunnu.
    final activeMembers = HiveService.membersBox.values
        .whereType<Map<dynamic, dynamic>>()
        .where((m) => (m['status'] ?? 'Active') != 'Removed')
        .toList();

    // Calculations-nu vendiya temporary variables.
    int pendingCount = 0;
    double pendingDuesAmount = 0.0;
    int reAdmissionCount = 0;
    final List<ExpiringMemberItem> expiringList = [];

    // Oro active member-inteyum due date check cheythu pending, re-admission, expiring enniva ennunnu.
    for (final m in activeMembers) {
      final due = DateTime.tryParse(m['nextDueDate']?.toString() ?? '');
      final fee = (m['monthlyFee'] as num?)?.toDouble() ?? 0.0;

      if (due != null) {
        // Due date innathekkal munpaanenkil pending dues-il koottunnu.
        if (due.isBefore(today)) {
          pendingCount++;
          pendingDuesAmount += fee;

          // Re-admission rule ON aanenkilum 90 divasathil kooduthal overdue aanenkilum count koottunnu.
          if (HiveService.reAdmissionRule && due.isBefore(ninetyDaysAgo)) {
            reAdmissionCount++;
          }
        }

        // Due date innu muthal adutha 3 divasathinullil aanenkil expiring list-il add cheyyunnu.
        if (!due.isBefore(today) && !due.isAfter(threeDaysLater)) {
          final name = m['name']?.toString() ?? '';
          final phone = m['phone']?.toString() ?? '';

          // Search text empty aanenkilum name/phone match cheyyunnuvenkilum mathram list-il idunnu.
          if (query.isEmpty ||
              name.toLowerCase().contains(query) ||
              phone.toLowerCase().contains(query)) {
            expiringList.add(
              ExpiringMemberItem(
                id: m['id']?.toString() ?? '',
                name: name,
                phone: phone,
                subtitle: _formatExpirySubtitle(m, due, today),
                initials: _buildInitials(name),
              ),
            );
          }
        }
      }
    }

    // Ee masathekkum kazhinja masathekkum ulla month/year kandupidikkunnu.
    final now = DateTime.now();
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevYear = now.month == 1 ? now.year - 1 : now.year;

    double thisMonthRev = 0.0;
    double lastMonthRev = 0.0;

    // Payments box-ile oro payment-um nokki this month & last month revenue koottiyedukkunnu.
    for (final p
        in HiveService.paymentsBox.values.whereType<Map<dynamic, dynamic>>()) {
      final d = DateTime.tryParse(p['date']?.toString() ?? '');
      final amount = (p['amount'] as num?)?.toDouble() ?? 0.0;
      if (d != null) {
        if (d.month == now.month && d.year == now.year) {
          thisMonthRev += amount;
        } else if (d.month == prevMonth && d.year == prevYear) {
          lastMonthRev += amount;
        }
      }
    }

    // Kanakkakkiya ella values-um cherthu DashboardModel return cheyyunnu.
    return DashboardModel(
      gymName: gymName,
      activeMembersCount: activeMembers.length,
      pendingDuesAmount: pendingDuesAmount,
      thisMonthRevenue: thisMonthRev,
      lastMonthRevenue: lastMonthRev,
      revenueComparisonText: _comparisonText(thisMonthRev, lastMonthRev),
      expiringIn3DaysCount: expiringList.length,
      reAdmissionCount: reAdmissionCount,
      pendingCount: pendingCount,
      expiringMembers: expiringList,
    );
  }

  // Plan type, PT status, bakki divasangal enniva cherthu subtitle string undakkan.
  String _formatExpirySubtitle(
      Map<dynamic, dynamic> m, DateTime due, DateTime today) {
    final plan = m['planType']?.toString() ?? 'Monthly';
    final ptTag = m['hasPersonalTrainer'] == true ? ' • PT' : '';
    final daysLeft = due.difference(today).inDays;

    final status = daysLeft == 0
        ? 'Expires Today'
        : daysLeft == 1
            ? 'Expires Tomorrow'
            : '$daysLeft Days Left';
    return '$plan$ptTag • $status';
  }

  // Member-inte perinte aadyathe 2 aksharangal eduthu initials undakkan (e.g., 'Rohan Nair' -> 'RN').
  String _buildInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // Kazhinja masavum ee masavum thammilulla revenue difference percentage-il calculate cheyyan.
  String _comparisonText(double current, double previous) {
    if (previous <= 0 && current <= 0) return '0% vs last mo';
    if (previous <= 0) return '+100% vs last mo';
    final diff = ((current - previous) / previous) * 100;
    final sign = diff >= 0 ? '+' : '';
    return '$sign${diff.toStringAsFixed(1)}% vs last mo';
  }

  // Top search icon click cheyyumpol search box open/close cheyyan.
  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (!isSearchOpen.value) searchController.clear();
  }

  // Settings screen-ilekk pokan.
  void openSettings(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.settings);

  // Add Member screen-ilekk pokan.
  void openAddMember(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.addMember);

  // Pending Dues screen-ilekk pokan.
  void openPendingDues(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.pendingDues);

  // 12-Month Revenue History screen-ilekk pokan.
  void openRevenueHistory(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.revenue);

  // Expiring Soon screen-ilekk pokan.
  void openExpiringSoon(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.expiringSoon);

  // Removed Members / Re-Admission screen-ilekk pokan.
  void openRemovedMembers(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.removedMembers);

  // Full Members List screen-ilekk pokan.
  void openMembersList(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.membersList);

  // Daily Attendance screen-ilekk pokan.
  void openAttendance(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.attendance);

  // Fee Renewal screen-ilekk pokan (optional memberId pass cheyyam).
  void openFeeRenewal(BuildContext context, [String? memberId]) =>
      Navigator.pushNamed(context, AppRoutes.feeRenewal, arguments: memberId);

  // Member Detail profile screen-ilekk pokan.
  void openMemberDetail(BuildContext context, String memberId) =>
      Navigator.pushNamed(context, AppRoutes.memberDetail, arguments: memberId);

  // Screen close aakumpol controllers dispose cheythu memory leak ozhivakkan.
  void dispose() {
    searchController.dispose();
    isSearchOpen.dispose();
  }
}
