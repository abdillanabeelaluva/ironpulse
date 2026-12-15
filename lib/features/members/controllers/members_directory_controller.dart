import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// UI color mapping-nu vendiyulla member expiry status enum (controller-il Color import illathe).
enum MemberBadgeStatus { active, expiring, expired }

// Member-inte perinte aadyathe 2 aksharangal eduthu avatar initials undakkan.
String buildMemberInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

// Member-inte plan-um PT trainer-um cherthu subtitle build cheyyan.
String buildMemberSubtitle(MemberModel member) {
  final String plan = member.planName.trim().isNotEmpty
      ? member.planName.trim()
      : (member.planMonths == 1 ? '1 Month' : '${member.planMonths} Months');
  final String trainer = member.assignedTrainer?.trim() ?? '';
  if (member.isPersonalTraining && trainer.isNotEmpty) {
    return '$plan • PT ($trainer)';
  }
  return member.isPersonalTraining ? '$plan • PT' : '$plan • Normal';
}

// Hive membersBox-il ninnum valid aaya ella MemberModel records-um parse cheythu edukkan.
List<MemberModel> readMembersFromHive() {
  final box = HiveService.membersBox;
  final List<MemberModel> members = [];
  for (final entry in box.toMap().entries) {
    final raw = entry.value;
    if (raw is Map) {
      final map = Map<dynamic, dynamic>.from(raw);
      map['id'] ??= entry.key.toString();
      members.add(MemberModel.fromMap(map));
    }
  }
  return members;
}

// Hive membersBox-il ninnum existing raw map copy eduthu partial updates-nu extra keys preserve cheyyan.
Map<String, dynamic> readRawMemberMap(String id, MemberModel? fallback) {
  final stored = HiveService.membersBox.get(id);
  if (stored is Map) {
    final map = Map<String, dynamic>.from(stored);
    map['id'] ??= id;
    return map;
  }
  return fallback?.toMap() ?? <String, dynamic>{'id': id};
}

// MembersDirectoryScreen-ile ella filtering, formatting, search, Hive database logic handle cheyyunna controller.
class MembersDirectoryController extends ChangeNotifier {
  final TextEditingController searchController = TextEditingController();
  final PageController pageController = PageController();

  final List<String> filterLabels = const [
    'All',
    'Active',
    'Expiring 3 Days',
    'Expired',
    'Pending Dues',
  ];

  int selectedTabIndex = 0;
  int selectedFilterIndex = 0;

  late final ValueListenable<Box<dynamic>> _membersListenable;

  List<MemberModel> _activeMembers = const [];
  List<MemberModel> _ptMembers = const [];
  List<MemberModel> _normalMembers = const [];
  int _removedCount = 0;

  // Hive membersBox listen cheyyathudanganum initial member lists load cheyyanumulla constructor.
  MembersDirectoryController() {
    _membersListenable = HiveService.membersBox.listenable();
    _syncFromHive();
    _membersListenable.addListener(_onHiveChanged);
  }

  // Active PT members-inte ennam edukkan.
  int get ptCount => _ptMembers.length;

  // Active Normal members-inte ennam edukkan.
  int get normalCount => _normalMembers.length;

  // Removed allatha motham active members-inte ennam edukkan.
  int get totalCount => _activeMembers.length;

  // Soft-delete cheytha removed members-inte ennam edukkan.
  int get removedCount => _removedCount;

  // Header-il kaanikkanulla PT, Normal, Total count subtitle text build cheyyan.
  String get headerSubtitle =>
      '$ptCount PT • $normalCount Normal ($totalCount Total)';

  // Selected tab anusarichu search bar hint text tharan.
  String get searchHint => selectedTabIndex == 0
      ? 'Search PT members by name or phone...'
      : 'Search normal members by name or phone...';

  // Active tab-il Hive-il oru member polum illengil true return cheyyan.
  bool get isTabEmpty => isTabEmptyFor(selectedTabIndex);

  // Specific tab-il (0 = PT, 1 = Normal) Hive-il member illengil true return cheyyan.
  bool isTabEmptyFor(int tabIndex) =>
      (tabIndex == 0 ? _ptMembers : _normalMembers).isEmpty;

  // Active tab, search query, filter pill enniva apply cheytha final members list edukkan.
  List<MemberModel> get displayedList => listForTab(selectedTabIndex);

  // Specific tab-ile search-um filter pill-um apply cheytha members list edukkan.
  List<MemberModel> listForTab(int tabIndex) {
    final tabMembers = tabIndex == 0 ? _ptMembers : _normalMembers;
    final today = _dateOnly(DateTime.now());
    return tabMembers
        .where(
          (member) =>
              matchesSearch(member) && _matchesFilterWithToday(member, today),
        )
        .toList();
  }

  // Hive box data maarumpol cached member lists puthukki UI-ye ariyikkan.
  void _onHiveChanged() {
    _syncFromHive();
    notifyListeners();
  }

  // Hive membersBox-il ninnu active, PT, Normal, removed counts parse cheythu cache cheyyan.
  void _syncFromHive() {
    final List<MemberModel> active = [];
    final List<MemberModel> pt = [];
    final List<MemberModel> normal = [];
    int removed = 0;

    for (final member in readMembersFromHive()) {
      if (member.status.trim().toLowerCase() == 'removed') {
        removed++;
      } else {
        active.add(member);
        if (member.isPersonalTraining) {
          pt.add(member);
        } else {
          normal.add(member);
        }
      }
    }

    _activeMembers = active;
    _ptMembers = pt;
    _normalMembers = normal;
    _removedCount = removed;
  }

  // DateTime-il ninnum Year, Month, Day mathram edukkan.
  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  // PT / Normal tab tap cheyyumpol tab index maatti PageView smooth aayi slide cheyyan.
  void setTab(int index) {
    if (selectedTabIndex == index) return;
    selectedTabIndex = index;
    notifyListeners();
    if (pageController.hasClients && pageController.page?.round() != index) {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // PageView horizontal aayi slide cheyyumpol active tab index update cheyyan.
  void onPageChanged(int index) {
    if (selectedTabIndex == index) return;
    selectedTabIndex = index;
    notifyListeners();
  }

  // Horizontal filter pill select cheythu UI refresh cheyyan.
  void setFilter(int index) {
    if (selectedFilterIndex == index) return;
    selectedFilterIndex = index;
    notifyListeners();
  }

  // Search box text maarumpol live list refresh cheyyan.
  void onSearchChanged(String query) {
    notifyListeners();
  }

  // Search text clear cheythu list reset cheyyan.
  void clearSearch() {
    searchController.clear();
    notifyListeners();
  }

  // Member expiry date-um innathe divasavum thammilulla days difference calculate cheyyan.
  int daysUntilExpiry(MemberModel member) =>
      _daysUntilExpiryWithToday(member, _dateOnly(DateTime.now()));

  // Precomputed today vechu member expiry days difference fast aayi calculate cheyyan.
  int _daysUntilExpiryWithToday(MemberModel member, DateTime today) =>
      _dateOnly(member.expiryDate).difference(today).inDays;

  // Selected filter pill anusarichu member match aakunno enn check cheyyan.
  bool matchesFilter(MemberModel member) =>
      _matchesFilterWithToday(member, _dateOnly(DateTime.now()));

  // Precomputed today vechu selected filter pill match cheyyunno enn check cheyyan.
  bool _matchesFilterWithToday(MemberModel member, DateTime today) {
    final days = _daysUntilExpiryWithToday(member, today);
    switch (selectedFilterIndex) {
      case 1:
        return days > 3;
      case 2:
        return days >= 0 && days <= 3;
      case 3:
        return days < 0;
      case 4:
        return member.balanceDue > 0;
      default:
        return true;
    }
  }

  // Search text-umayi member name (case-insensitive) allenkil phone (space illathe) match cheyyan.
  bool matchesSearch(MemberModel member) {
    final query = searchController.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    final compactQuery = query.replaceAll(' ', '');
    final nameMatches = member.name.toLowerCase().contains(query);
    final phoneMatches = member.phone
        .replaceAll(' ', '')
        .toLowerCase()
        .contains(compactQuery);
    return nameMatches || phoneMatches;
  }

  // Shared helper upayogichu member initials edukkan.
  String buildInitials(String name) => buildMemberInitials(name);

  // Shared helper upayogichu member plan/trainer subtitle edukkan.
  String resolveSubtitle(MemberModel member) => buildMemberSubtitle(member);

  // Remaining days anusarichu badge label-um UI status enum-um tharan.
  ({String label, MemberBadgeStatus status}) resolveStatusBadge(int days) {
    if (days < 0) {
      return (label: 'Expired', status: MemberBadgeStatus.expired);
    }
    if (days <= 3) {
      return (
        label: days == 0 ? 'Today' : '${days}d Left',
        status: MemberBadgeStatus.expiring,
      );
    }
    return (label: 'Active', status: MemberBadgeStatus.active);
  }

  // Raw map read-modify-write cheythu member-ne 'Removed' aakki soft-delete cheyyan (extra keys preserve cheyyum).
  Future<Map<String, dynamic>> softDeleteMember(MemberModel member) async {
    final previousMap = readRawMemberMap(member.id, member);
    final updatedMap = Map<String, dynamic>.from(previousMap)
      ..['status'] = 'Removed';
    await HiveService.membersBox.put(member.id, updatedMap);
    return previousMap;
  }

  // Soft-delete undo cheythu pazhaya raw member record thirichu Hive-il save cheyyan.
  Future<void> undoRemove(String id, Map<String, dynamic> previousMap) async {
    await HiveService.membersBox.put(id, Map<String, dynamic>.from(previousMap));
  }

  // Screen close aakumpol Hive listener, searchController, pageController enniva clean aayi dispose cheyyan.
  @override
  void dispose() {
    _membersListenable.removeListener(_onHiveChanged);
    searchController.dispose();
    pageController.dispose();
    super.dispose();
  }
}
