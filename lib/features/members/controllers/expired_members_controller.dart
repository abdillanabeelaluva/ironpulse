import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/features/members/controllers/members_directory_controller.dart';

// ExpiredMembersScreen-il oro expired member row-um represent cheyyunna immutable data item.
class ExpiredMemberItem {
  final String id;
  final String name;
  final String initials;
  final String formattedPhone;
  final String planName;
  final String expiryDateText;
  final String overdueText;
  final double pendingAmount;
  final String pendingAmountText;
  final int overdueDays;
  final Uri whatsappUri;

  // ExpiredMemberItem fields initialize cheyyanulla constructor.
  const ExpiredMemberItem({
    required this.id,
    required this.name,
    required this.initials,
    required this.formattedPhone,
    required this.planName,
    required this.expiryDateText,
    required this.overdueText,
    required this.pendingAmount,
    required this.pendingAmountText,
    required this.overdueDays,
    required this.whatsappUri,
  });
}

// ExpiredMembersScreen-ile Hive data listening, overdue calculation, soft delete, undo logic handle cheyyunna controller.
class ExpiredMembersController extends ChangeNotifier {
  late final ValueListenable<Box<dynamic>> _membersListenable;
  List<ExpiredMemberItem> _expiredMembers = const [];

  // Hive membersBox listen cheyyathudanganum expired members list load cheyyanumulla constructor.
  ExpiredMembersController() {
    _membersListenable = HiveService.membersBox.listenable();
    _syncFromHive();
    _membersListenable.addListener(_onHiveChanged);
  }

  // Expired members-inte motham ennam edukkan.
  int get expiredCount => _expiredMembers.length;

  // Overdue expired members-inte unmodifiable list UI-lekk tharan.
  List<ExpiredMemberItem> get expiredMembers =>
      List.unmodifiable(_expiredMembers);

  // Hive membersBox data maarumpol expired members list puthukki UI-ye ariyikkan.
  void _onHiveChanged() {
    _syncFromHive();
    notifyListeners();
  }

  // Status removed allathaum expiryDate innathekkal munpullaathumaya members-ine sort cheythu cache cheyyan.
  void _syncFromHive() {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final gymName = HiveService.gymName;

    final List<ExpiredMemberItem> items = [];
    for (final member in readMembersFromHive()) {
      if (member.status.trim().toLowerCase() == 'removed') continue;

      final expiryLocal = member.expiryDate.toLocal();
      final expiryDateOnly = DateTime(
        expiryLocal.year,
        expiryLocal.month,
        expiryLocal.day,
      );
      if (!expiryDateOnly.isBefore(startOfToday)) continue;

      final overdueDays = startOfToday.difference(expiryDateOnly).inDays;
      final safeOverdue = overdueDays > 0 ? overdueDays : 1;
      final safeName =
          member.name.trim().isEmpty ? 'Member' : member.name.trim();
      final rawPhone = member.phone.trim();
      final formattedPhone = rawPhone.isEmpty ? 'No phone number' : rawPhone;
      final planLabel = member.planName.trim().isNotEmpty
          ? member.planName.trim()
          : (member.planMonths == 1
              ? '1 Month Plan'
              : '${member.planMonths} Months Plan');
      final pending = member.balanceDue > 0 ? member.balanceDue : 0.0;

      items.add(
        ExpiredMemberItem(
          id: member.id,
          name: safeName,
          initials: buildMemberInitials(safeName),
          formattedPhone: formattedPhone,
          planName: planLabel,
          expiryDateText: WhatsappService.formatDate(expiryDateOnly),
          overdueText: safeOverdue == 1
              ? 'Expired 1 day ago'
              : 'Expired $safeOverdue days ago',
          pendingAmount: pending,
          pendingAmountText: WhatsappService.formatRupees(pending),
          overdueDays: safeOverdue,
          whatsappUri: WhatsappService.buildExpiredReminderUri(
            name: safeName,
            phone: rawPhone,
            expiryDate: expiryDateOnly,
            overdueDays: safeOverdue,
            pendingBalance: pending,
            planName: planLabel,
            gymName: gymName,
          ),
        ),
      );
    }

    // Most recently expired aadyam kaanikkan sort cheyyunnu (tie-il name order).
    items.sort((a, b) {
      final byDays = a.overdueDays.compareTo(b.overdueDays);
      if (byDays != 0) return byDays;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    _expiredMembers = items;
  }

  // Raw map read-modify-write cheythu expired member-ne 'removed' aakki removedAt timestamp-ode soft-delete cheyyan.
  Future<String?> softDeleteExpiredMember(String memberId) async {
    final stored = HiveService.membersBox.get(memberId);
    if (stored is! Map) return null;

    final raw = Map<String, dynamic>.from(stored);
    raw['id'] ??= memberId;
    raw['status'] = 'removed';
    raw['removedAt'] = DateTime.now().toIso8601String();
    await HiveService.membersBox.put(memberId, raw);

    final name = (raw['name'] ?? '').toString().trim();
    return name.isEmpty ? 'Member' : name;
  }

  // Soft-delete undo cheyyumpol raw map-il status 'expired' aakki removedAt remove cheyyan.
  Future<void> undoSoftDelete(String memberId) async {
    final stored = HiveService.membersBox.get(memberId);
    if (stored is! Map) return;

    final raw = Map<String, dynamic>.from(stored);
    raw['id'] ??= memberId;
    raw['status'] = 'expired';
    raw.remove('removedAt');
    await HiveService.membersBox.put(memberId, raw);
  }

  // Screen close aakumpol Hive listener clean aayi dispose cheyyan.
  @override
  void dispose() {
    _membersListenable.removeListener(_onHiveChanged);
    super.dispose();
  }
}
