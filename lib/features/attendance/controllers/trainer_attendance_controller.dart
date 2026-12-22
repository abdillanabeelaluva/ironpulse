import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';

// Trainer attendance records-um trainers_box-um mathram listen cheyyunna dedicated controller.
class TrainerAttendanceController extends ChangeNotifier {
  final Box<dynamic>? _attendanceBoxOverride;
  final Box<dynamic>? _trainersBoxOverride;
  final DateTime Function() _clock;

  ValueListenable<Box<dynamic>>? _attendanceListenable;
  ValueListenable<Box<dynamic>>? _trainersListenable;

  DateTime _selectedDate = DateTime.now();
  bool _isDisposed = false;
  String _lastSnapshotSignature = '';

  List<({String key, AttendanceModel model})> _trainerRecords = const [];
  List<TrainerModel> _activeTrainers = const [];

  // Optional Hive box overrides-um deterministic clock-um accept cheyyunna constructor.
  TrainerAttendanceController({
    Box<dynamic>? attendanceBox,
    Box<dynamic>? trainersBox,
    DateTime Function()? clock,
  })  : _attendanceBoxOverride = attendanceBox,
        _trainersBoxOverride = trainersBox,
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
  Box<dynamic>? get _trainersBox =>
      _resolveBox(_trainersBoxOverride, HiveService.trainersBoxName);

  // attendance_box-um trainers_box-um mathram .listenable() attach cheyyan.
  void _attachListeners() {
    final aBox = _attendanceBox;
    if (aBox != null) {
      _attendanceListenable = aBox.listenable();
      _attendanceListenable!.addListener(_onHiveChanged);
    }
    final tBox = _trainersBox;
    if (tBox != null) {
      _trainersListenable = tBox.listenable();
      _trainersListenable!.addListener(_onHiveChanged);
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

  // Hive boxes-il ninnu trainer attendance records-um active trainers-um parse cheythu signature change undengil mathram notify cheyyan.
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
          if (model.isTrainer) {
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

    final List<TrainerModel> trainers = [];
    final tBox = _trainersBox;
    if (tBox != null) {
      final keys = tBox.keys.map((k) => k.toString()).toList()..sort();
      for (final key in keys) {
        final raw = tBox.get(key);
        if (raw is Map) {
          final map = Map<dynamic, dynamic>.from(raw);
          map['id'] ??= key;
          final trainer = TrainerModel.fromMap(map);
          if (!trainer.isDeleted) {
            trainers.add(trainer);
            sig
              ..write('T|')
              ..write(trainer.id)
              ..write('|')
              ..write(trainer.name)
              ..write('|')
              ..write(trainer.phone)
              ..write('|')
              ..write(trainer.photoPath ?? '')
              ..write('|')
              ..write(trainer.isDeleted)
              ..write(';');
          }
        }
      }
    }

    final nextSignature = sig.toString();
    final hasChanged = nextSignature != _lastSnapshotSignature;
    _lastSnapshotSignature = nextSignature;
    _trainerRecords = parsedRecords;
    _activeTrainers = trainers;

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

  // Soft-deleted allatha active trainers list.
  List<TrainerModel> get activeTrainers => List.unmodifiable(_activeTrainers);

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

  // Specific dateKey-ile trainer records mathram filter cheythu edukkan.
  List<AttendanceModel> _recordsForDateKey(String dateKey) {
    return _trainerRecords
        .where((entry) => entry.model.dateKey == dateKey)
        .map((entry) => entry.model)
        .toList();
  }

  // Specific trainer + dateKey-kku existing Hive record kandupidikkan.
  ({String key, AttendanceModel model})? _findExistingEntry({
    required String trainerId,
    required String dateKey,
  }) {
    final normalizedId = trainerId.trim();
    final expectedKey = AttendanceModel.buildRecordId(
      personType: 'trainer',
      personId: normalizedId,
      dateKey: dateKey,
    );

    for (final entry in _trainerRecords) {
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

  // Selected date-ile unique checked-in trainers count.
  int get trainersPresentCount {
    final ids = <String>{};
    for (final r in _recordsForDateKey(selectedDateKey)) {
      ids.add(r.personId);
    }
    return ids.length;
  }

  // Selected date-ile trainer check-ins count.
  int get trainerCheckInsCount => _recordsForDateKey(selectedDateKey).length;

  // Selected date-ile trainer check-outs count.
  int get trainerCheckOutsCount =>
      _recordsForDateKey(selectedDateKey).where((r) => r.isCheckedOut).length;

  // Selected date-il ippozhum on-duty aayi ulla trainers count.
  int get trainersOnDutyOnSelectedDateCount =>
      _recordsForDateKey(selectedDateKey).where((r) => !r.isCheckedOut).length;

  // Combined avg stay calculation-nu vendi specific date-ile completed trainer durations return cheyyan.
  List<Duration?> trainerDurationsFor(DateTime date) {
    final key = AttendanceModel.buildDateKey(date);
    return _recordsForDateKey(key).map((r) => r.duration).toList(growable: false);
  }

  // Today ippozhum check-out cheyyathe on-duty aayi ulla trainers list (latest check-in first).
  List<AttendanceModel> get trainersCurrentlyOnDuty {
    final today = todayDateKey;
    final list = _recordsForDateKey(today).where((r) => !r.isCheckedOut).toList();
    list.sort((a, b) => b.checkInTime.compareTo(a.checkInTime));
    return list;
  }

  // Specific date-ile formatted trainer activity rows (latest-first).
  List<AttendanceActivityViewData> trainerActivitiesFor(DateTime date) {
    final key = AttendanceModel.buildDateKey(date);
    final list = _recordsForDateKey(key)
      ..sort((a, b) {
        final aTime = a.checkOutTime ?? a.checkInTime;
        final bTime = b.checkOutTime ?? b.checkInTime;
        return bTime.compareTo(aTime);
      });
    return list.map(AttendanceFormatters.toActivityViewData).toList(growable: false);
  }

  // Active trainer check-in picker rows (Not In first, with today's status).
  List<AttendancePersonEntry> get trainerPickerEntries {
    final today = todayDateKey;
    final entries = _activeTrainers.map((t) {
      final existing = _findExistingEntry(
        trainerId: t.id,
        dateKey: today,
      )?.model;
      return AttendancePersonEntry(
        id: t.id,
        name: t.name,
        phone: t.phone,
        personType: 'trainer',
        photoPath: t.photoPath,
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

  // Ippol check-out cheyyanulla active on-duty trainers list.
  List<AttendancePersonEntry> get checkedInTrainersToday => trainerPickerEntries
      .where((entry) => entry.status == AttendancePersonStatus.inGym)
      .toList(growable: false);

  // ID vechu active TrainerModel lookup cheyyan.
  TrainerModel? findActiveTrainerById(String trainerId) {
    for (final t in _activeTrainers) {
      if (t.id == trainerId) return t;
    }
    return null;
  }

  // Trainer-inte today attendance record cache-il ninnu edukkan (illenkil null).
  AttendanceModel? getTodayRecordForTrainer(String trainerId) {
    return _findExistingEntry(
      trainerId: trainerId,
      dateKey: todayDateKey,
    )?.model;
  }

  // Trainer today check-in cheythittundo enn check cheyyan (open allengil checked-out).
  bool isTrainerCheckedInToday(String trainerId) =>
      getTodayRecordForTrainer(trainerId) != null;

  // Active trainer-ne today check-in cheyyan (duplicate guard sahitham).
  Future<AttendanceActionResult> checkInTrainer(TrainerModel trainer) async {
    if (trainer.isDeleted) {
      return const AttendanceActionResult(
        success: false,
        message: 'Removed trainer cannot check in',
      );
    }

    final box = _attendanceBox;
    if (box == null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Attendance storage unavailable',
      );
    }

    final cleanId = trainer.id.trim();
    if (cleanId.isEmpty) {
      return const AttendanceActionResult(
        success: false,
        message: 'Invalid trainer ID',
      );
    }

    final now = _clock();
    final dateKey = AttendanceModel.buildDateKey(now);

    final existing = _findExistingEntry(trainerId: cleanId, dateKey: dateKey);
    if (existing != null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Already checked in today',
      );
    }

    final recordId = AttendanceModel.buildRecordId(
      personType: 'trainer',
      personId: cleanId,
      dateKey: dateKey,
    );
    final safeName =
        trainer.name.trim().isNotEmpty ? trainer.name.trim() : 'Trainer';

    final record = AttendanceModel(
      id: recordId,
      personId: cleanId,
      personName: safeName,
      personType: 'trainer',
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

  // Trainer-ne today check-out cheyyan (not checked in / already checked out safely reject cheyyum).
  Future<AttendanceActionResult> checkOutTrainer(String trainerId) async {
    final box = _attendanceBox;
    if (box == null) {
      return const AttendanceActionResult(
        success: false,
        message: 'Attendance storage unavailable',
      );
    }

    final cleanId = trainerId.trim();
    final now = _clock();
    final dateKey = AttendanceModel.buildDateKey(now);

    final existing = _findExistingEntry(trainerId: cleanId, dateKey: dateKey);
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

  // Controller close aakumpol listeners safe aayi remove cheyyan.
  @override
  void dispose() {
    _isDisposed = true;
    _attendanceListenable?.removeListener(_onHiveChanged);
    _trainersListenable?.removeListener(_onHiveChanged);
    _attendanceListenable = null;
    _trainersListenable = null;
    super.dispose();
  }
}
