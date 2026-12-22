import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// Member attendance records-um members_box-um mathram listen cheyyunna dedicated controller.
class MemberAttendanceController extends ChangeNotifier {
  final Box<dynamic>? _attendanceBoxOverride;
  final Box<dynamic>? _membersBoxOverride;
  final DateTime Function() _clock;

  ValueListenable<Box<dynamic>>? _attendanceListenable;
  ValueListenable<Box<dynamic>>? _membersListenable;

  DateTime _selectedDate = DateTime.now();
  bool _isDisposed = false;
  String _lastSnapshotSignature = '';

  List<({String key, AttendanceModel model})> _memberRecords = const [];
  List<MemberModel> _activeMembers = const [];

  // Optional Hive box overrides-um deterministic clock-um accept cheyyunna constructor.
  MemberAttendanceController({
    Box<dynamic>? attendanceBox,
    Box<dynamic>? membersBox,
    DateTime Function()? clock,
  })  : _attendanceBoxOverride = attendanceBox,
        _membersBoxOverride = membersBox,
        _clock = clock ?? DateTime.now {
    _selectedDate = AttendanceFormatters.dateOnly(_clock());
    _attachListeners();
    _syncFromHive(notify: false);
  }

  // Open Hive box resolve cheyyanulla safe helper.
  Box<dynamic>? _resolveBox(Box<dynamic>? override, String boxName) {
    if (override != null && override.isOpen) return override;
    if (Hive.isBoxOpen(boxName)) return Hive.box<dynamic>(boxName);
    return null;
  }

  Box<dynamic>? get _attendanceBox =>
      _resolveBox(_attendanceBoxOverride, HiveService.attendanceBoxName);
  Box<dynamic>? get _membersBox =>
      _resolveBox(_membersBoxOverride, HiveService.membersBoxName);

  // attendance_box-um members_box-um mathram .listenable() attach cheyyan.
  void _attachListeners() {
    final aBox = _attendanceBox;
    if (aBox != null) {
      _attendanceListenable = aBox.listenable();
      _attendanceListenable!.addListener(_onHiveChanged);
    }
    final mBox = _membersBox;
    if (mBox != null) {
      _membersListenable = mBox.listenable();
      _membersListenable!.addListener(_onHiveChanged);
    }
  }

  // External Hive writes / Backup restore nadakkumpol deduped cache refresh cheyyan.
  void _onHiveChanged() {
    if (_isDisposed) return;
    _syncFromHive(notify: true);
  }

  // Disposed state guard-ode notifyListeners safe aayi trigger cheyyan.
  void _safeNotify() {
    if (_isDisposed) return;
    notifyListeners();
  }

  // Hive boxes-il ninnu member attendance records-um active members-um parse cheythu signature change undengil mathram notify cheyyan.
  void _syncFromHive({required bool notify}) {
    final List<({String key, AttendanceModel model})> parsedRecords = [];
    final StringBuffer sig = StringBuffer();

    final aBox = _attendanceBox;
    if (aBox != null) {
      final keys = aBox.keys.map((k) => k.toString()).toList()..sort();
      for (final key in keys) {
        final raw = aBox.get(key);
        if (raw is Map) {
          final map = Map<dynamic, dynamic>.from(raw);
          map['id'] ??= key;
          final model = AttendanceModel.fromMap(map);
          if (model.isMember) {
            parsedRecords.add((key: key, model: model));
            sig
              ..write('A|')
              ..write(key)
              ..write('|')
              ..write(model.personId)
              ..write('|')
              ..write(model.personName)
              ..write('|')
              ..write(model.dateKey)
              ..write('|')
              ..write(model.checkInTime.microsecondsSinceEpoch)
              ..write('|')
              ..write(model.checkOutTime?.microsecondsSinceEpoch ?? -1)
              ..write(';');
          }
        }
      }
    }

    final List<MemberModel> members = [];
    final mBox = _membersBox;
    if (mBox != null) {
      final keys = mBox.keys.map((k) => k.toString()).toList()..sort();
      for (final key in keys) {
        final raw = mBox.get(key);
        if (raw is Map) {
          final map = Map<dynamic, dynamic>.from(raw);
          map['id'] ??= key;
          final member = MemberModel.fromMap(map);
          if (member.status.trim().toLowerCase() != 'removed') {
            members.add(member);
            sig
              ..write('M|')
              ..write(member.id)
              ..write('|')
              ..write(member.name)
              ..write('|')
              ..write(member.phone)
              ..write('|')
              ..write(member.photoPath ?? '')
              ..write('|')
              ..write(member.planName)
              ..write('|')
              ..write(member.planMonths)
              ..write('|')
              ..write(member.joinDate.microsecondsSinceEpoch)
              ..write('|')
              ..write(member.expiryDate.microsecondsSinceEpoch)
              ..write('|')
              ..write(member.status)
              ..write(';');
          }
        }
      }
    }

    final nextSignature = sig.toString();
    final hasChanged = nextSignature != _lastSnapshotSignature;
    _lastSnapshotSignature = nextSignature;
    _memberRecords = parsedRecords;
    _activeMembers = members;

    // Duplicate box.put + listener notification ozhivakkan actual change undengil mathram notify cheyyunnu.
    if (notify && hasChanged) _safeNotify();
  }

  // Selected calendar date (local date-only).
  DateTime get selectedDate => _selectedDate;

  // Active filter dateKey ('YYYY-MM-DD').
  String get selectedDateKey => AttendanceModel.buildDateKey(_selectedDate);

  // Today's local dateKey ('YYYY-MM-DD').
  String get todayDateKey => AttendanceModel.buildDateKey(_clock());

  // Selected date filter pill display text ('Today', 'Yesterday', 'dd MMM').
  String get dateFilterLabel =>
      AttendanceFormatters.formatDateLabel(_selectedDate, now: _clock());

  // Soft-deleted allatha active members list.
  List<MemberModel> get activeMembers => List.unmodifiable(_activeMembers);

  // Selected date filter update cheythu UI refresh cheyyan.
  void setSelectedDate(DateTime date) {
    final normalized = AttendanceFormatters.dateOnly(date);
    if (_selectedDate == normalized) return;
    _selectedDate = normalized;
    _safeNotify();
  }

  // Quick helper: today select cheyyan.
  void selectToday() => setSelectedDate(_clock());

  // Quick helper: yesterday select cheyyan.
  void selectYesterday() =>
      setSelectedDate(_clock().subtract(const Duration(days: 1)));

  // Specific dateKey-ile member records mathram filter cheythu edukkan.
  List<AttendanceModel> _recordsForDateKey(String dateKey) {
    return _memberRecords
        .where((entry) => entry.model.dateKey == dateKey)
        .map((entry) => entry.model)
        .toList();
  }

  // Specific member + dateKey-kku existing Hive record kandupidikkan.
  ({String key, AttendanceModel model})? _findExistingEntry({
    required String memberId,
    required String dateKey,
  }) {
    final normalizedId = memberId.trim();
    final expectedKey = AttendanceModel.buildRecordId(
      personType: 'member',
      personId: normalizedId,
      dateKey: dateKey,
    );

    for (final entry in _memberRecords) {
      if (entry.key == expectedKey || entry.model.id == expectedKey) {
        return entry;
      }
      if (entry.model.personId == normalizedId &&
          entry.model.dateKey == dateKey) {
        return entry;
      }
    }
    return null;
  }

  // Selected date-ile unique checked-in members count.
  int get membersPresentCount {
    final ids = <String>{};
    for (final r in _recordsForDateKey(selectedDateKey)) {
      ids.add(r.personId);
    }
    return ids.length;
  }

  // Selected date-ile member check-ins count.
  int get memberCheckInsCount => _recordsForDateKey(selectedDateKey).length;

  // Selected date-ile member check-outs count.
  int get memberCheckOutsCount =>
      _recordsForDateKey(selectedDateKey).where((r) => r.isCheckedOut).length;

  // Selected date-il ippozhum gym-il ulla members count.
  int get membersInGymOnSelectedDateCount =>
      _recordsForDateKey(selectedDateKey).where((r) => !r.isCheckedOut).length;

  // Combined avg stay calculation-nu vendi specific date-ile completed member durations return cheyyan.
  List<Duration?> memberDurationsFor(DateTime date) {
    final key = AttendanceModel.buildDateKey(date);
    return _recordsForDateKey(key).map((r) => r.duration).toList(growable: false);
  }

  // Today ippozhum check-out cheyyathe gym-il ulla members list (latest check-in first).
  List<AttendanceModel> get membersCurrentlyInGym {
    final today = todayDateKey;
    final list = _recordsForDateKey(today).where((r) => !r.isCheckedOut).toList();
    list.sort((a, b) => b.checkInTime.compareTo(a.checkInTime));
    return list;
  }

  // Specific date-ile formatted member activity rows (latest-first).
  List<AttendanceActivityViewData> memberActivitiesFor(DateTime date) {
    final key = AttendanceModel.buildDateKey(date);
    final list = _recordsForDateKey(key)
      ..sort((a, b) {
        final aTime = a.checkOutTime ?? a.checkInTime;
        final bTime = b.checkOutTime ?? b.checkInTime;
        return bTime.compareTo(aTime);
      });
    return list.map(AttendanceFormatters.toActivityViewData).toList(growable: false);
  }

  // Active member check-in picker rows (Not In first, with today's status).
  List<AttendancePersonEntry> get memberPickerEntries {
    final today = todayDateKey;
    final entries = _activeMembers.map((m) {
      final existing = _findExistingEntry(
        memberId: m.id,
        dateKey: today,
      )?.model;
      return AttendancePersonEntry(
        id: m.id,
        name: m.name,
        phone: m.phone,
        personType: 'member',
        photoPath: m.photoPath,
        status: existing == null
            ? AttendancePersonStatus.notIn
            : (existing.isCheckedOut
                ? AttendancePersonStatus.checkedOut
                : AttendancePersonStatus.inGym),
        checkInTime: existing?.checkInTime,
        checkOutTime: existing?.checkOutTime,
        duration: existing?.duration,
      );
    }).toList();
    entries.sort(AttendanceFormatters.comparePickerEntries);
    return entries;
  }

  // Ippol check-out cheyyanulla active in-gym members list.
  List<AttendancePersonEntry> get checkedInMembersToday => memberPickerEntries
      .where((entry) => entry.status == AttendancePersonStatus.inGym)
      .toList(growable: false);

  // ID vechu active MemberModel lookup cheyyan.
  MemberModel? findActiveMemberById(String memberId) {
    for (final m in _activeMembers) {
      if (m.id == memberId) return m;
    }
    return null;
  }

  // Member-inte today attendance record cache-il ninnu edukkan (illenkil null).
  AttendanceModel? getTodayRecordForMember(String memberId) {
    return _findExistingEntry(
      memberId: memberId,
      dateKey: todayDateKey,
    )?.model;
  }

  // Member today check-in cheythittundo enn check cheyyan (open allengil checked-out).
  bool isMemberCheckedInToday(String memberId) =>
      getTodayRecordForMember(memberId) != null;

  // Member expiry date-um today-um thammilulla days left calculate cheyyan (negative = expired).
  int daysLeftForMember(MemberModel member) =>
      AttendanceFormatters.dateOnly(member.expiryDate)
          .difference(AttendanceFormatters.dateOnly(_clock()))
          .inDays;

  // Active member-ne today check-in cheyyan (duplicate guard sahitham).
  Future<AttendanceActionResult> checkInMember(MemberModel member) async {
    if (member.status.trim().toLowerCase() == 'removed') {
      return const AttendanceActionResult(
        success: false,
        message: 'Removed member cannot check in',
      );
    }

    final box = _attendanceBox;
    if (box == null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Attendance storage unavailable',
      );
    }

    final cleanId = member.id.trim();
    if (cleanId.isEmpty) {
      return const AttendanceActionResult(
        success: false,
        message: 'Invalid member ID',
      );
    }

    final now = _clock();
    final dateKey = AttendanceModel.buildDateKey(now);

    final existing = _findExistingEntry(memberId: cleanId, dateKey: dateKey);
    if (existing != null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Already checked in today',
      );
    }

    final recordId = AttendanceModel.buildRecordId(
      personType: 'member',
      personId: cleanId,
      dateKey: dateKey,
    );
    final safeName = member.name.trim().isNotEmpty ? member.name.trim() : 'Member';

    final record = AttendanceModel(
      id: recordId,
      personId: cleanId,
      personName: safeName,
      personType: 'member',
      dateKey: dateKey,
      checkInTime: now,
    );

    await box.put(record.id, record.toMap());
    _syncFromHive(notify: true);

    return AttendanceActionResult(
      success: true,
      message: '$safeName checked in at ${AttendanceFormatters.formatTime(now)}',
      record: record,
    );
  }

  // Member-ne today check-out cheyyan (not checked in / already checked out safely reject cheyyum).
  Future<AttendanceActionResult> checkOutMember(String memberId) async {
    final box = _attendanceBox;
    if (box == null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Attendance storage unavailable',
      );
    }

    final cleanId = memberId.trim();
    final now = _clock();
    final dateKey = AttendanceModel.buildDateKey(now);

    final existing = _findExistingEntry(memberId: cleanId, dateKey: dateKey);
    if (existing == null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Not checked in today',
      );
    }
    if (existing.model.isCheckedOut) {
      return const AttendanceActionResult(
        success: false,
        message: 'Already checked out today',
      );
    }

    final updated = existing.model.copyWith(checkOutTime: now);
    await box.put(existing.key, updated.toMap());
    _syncFromHive(notify: true);

    return AttendanceActionResult(
      success: true,
      message:
          '${updated.personName} checked out (${AttendanceFormatters.formatDuration(updated.duration)})',
      record: updated,
    );
  }

  // Dashboard reuse-nu: joined >= 7 days ago & < 3 check-ins in last 14 days ulla active members list.
  List<LowAttendanceMemberItem> get lowAttendanceMembers {
    final today = AttendanceFormatters.dateOnly(_clock());
    final windowStart = today.subtract(const Duration(days: 13));
    final windowStartKey = AttendanceModel.buildDateKey(windowStart);
    final todayKey = AttendanceModel.buildDateKey(today);

    final Map<String, Set<String>> checkInDatesByMember = <String, Set<String>>{};
    for (final entry in _memberRecords) {
      final record = entry.model;
      if (record.dateKey.compareTo(windowStartKey) < 0 ||
          record.dateKey.compareTo(todayKey) > 0) {
        continue;
      }
      checkInDatesByMember
          .putIfAbsent(record.personId, () => <String>{})
          .add(record.dateKey);
    }

    final List<LowAttendanceMemberItem> lowList = [];
    for (final member in _activeMembers) {
      final daysSinceJoin =
          today.difference(AttendanceFormatters.dateOnly(member.joinDate)).inDays;
      if (daysSinceJoin < 7) continue;
      final count = checkInDatesByMember[member.id]?.length ?? 0;
      if (count < 3) {
        lowList.add(
          LowAttendanceMemberItem(
            member: member,
            recentCheckInsCount: count,
            daysSinceJoin: daysSinceJoin,
          ),
        );
      }
    }

    lowList.sort((a, b) {
      final countCompare =
          a.recentCheckInsCount.compareTo(b.recentCheckInsCount);
      if (countCompare != 0) return countCompare;
      return a.member.name.toLowerCase().compareTo(b.member.name.toLowerCase());
    });
    return lowList;
  }

  // Controller close aakumpol listeners safe aayi remove cheyyan.
  @override
  void dispose() {
    _isDisposed = true;
    _attendanceListenable?.removeListener(_onHiveChanged);
    _membersListenable?.removeListener(_onHiveChanged);
    _attendanceListenable = null;
    _membersListenable = null;
    super.dispose();
  }
}
