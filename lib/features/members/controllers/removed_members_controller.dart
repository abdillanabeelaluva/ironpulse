import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/features/members/controllers/members_directory_controller.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// RemovedMembersScreen-ile Hive data listening, restore, permanent delete logic handle cheyyunna controller.
class RemovedMembersController extends ChangeNotifier {
  late final ValueListenable<Box<dynamic>> _membersListenable;
  List<MemberModel> _removedMembers = const [];

  // Hive membersBox listen cheyyathudanganum removed members list load cheyyanumulla constructor.
  RemovedMembersController() {
    _membersListenable = HiveService.membersBox.listenable();
    _syncFromHive();
    _membersListenable.addListener(_onHiveChanged);
  }

  // Soft-delete cheytha members-inte unmodifiable list UI-lekk tharan.
  List<MemberModel> get removedMembers => List.unmodifiable(_removedMembers);

  // Removed members-inte motham ennam edukkan.
  int get removedCount => _removedMembers.length;

  // Shared helper upayogichu member initials edukkan.
  String buildInitials(String name) => buildMemberInitials(name);

  // Shared helper upayogichu member plan/trainer subtitle edukkan.
  String buildSubtitle(MemberModel member) => buildMemberSubtitle(member);

  // Hive box data maarumpol removed members list puthukki UI-ye ariyikkan.
  void _onHiveChanged() {
    _syncFromHive();
    notifyListeners();
  }

  // Hive membersBox-il ninnu soft-delete cheytha ('removed'/'Removed') members mathram parse cheythu cache cheyyan.
  void _syncFromHive() {
    _removedMembers = readMembersFromHive()
        .where((member) => member.status.trim().toLowerCase() == 'removed')
        .toList();
  }

  // Raw map read-modify-write cheythu soft-deleted member-ne thirichu 'Active' aakkan.
  Future<void> restoreMember(MemberModel member) async {
    final updatedMap = readRawMemberMap(member.id, member)
      ..['status'] = 'Active'
      ..remove('removedAt');
    await HiveService.membersBox.put(member.id, updatedMap);
  }

  // Member record Hive membersBox-il ninnu permanently delete cheythu member peru return cheyyan.
  Future<String?> permanentlyDeleteMember(String memberId) async {
    final stored = HiveService.membersBox.get(memberId);
    final rawName =
        stored is Map ? (stored['name'] ?? '').toString().trim() : '';
    await HiveService.membersBox.delete(memberId);
    return rawName.isEmpty ? 'Member' : rawName;
  }

  // Existing MemberModel signature vazhiyum permanent delete nadathan.
  Future<void> deletePermanently(MemberModel member) async {
    await permanentlyDeleteMember(member.id);
  }

  // Screen close aakumpol Hive listener remove cheyyan.
  @override
  void dispose() {
    _membersListenable.removeListener(_onHiveChanged);
    super.dispose();
  }
}
