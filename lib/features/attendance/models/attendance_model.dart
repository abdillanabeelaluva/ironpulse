import 'package:intl/intl.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// Role filter options shared across AttendanceScreen & AttendanceHistoryScreen.
enum AttendanceRoleFilter { all, member, trainer }

// Oru person-inte today check-in status represent cheyyunna enum.
enum AttendancePersonStatus { notIn, inGym, checkedOut }

// UI layer-il uniform theme tone mapping-nu vendiyulla activity enum (color import illathe).
enum AttendanceActivityTone { memberIn, trainerOnDuty, checkedOut }

// Check-in / Check-out action outcome represent cheyyunna immutable result class.
class AttendanceActionResult {
  final bool success;
  final String message;
  final AttendanceModel? record;

  // AttendanceActionResult initialize cheyyanulla constructor.
  const AttendanceActionResult({
    required this.success,
    required this.message,
    this.record,
  });
}

// Check-in / Check-out picker row-inu vendiyulla shared immutable data item.
class AttendancePersonEntry {
  final String id;
  final String name;
  final String phone;
  final String personType;
  final String? photoPath;
  final AttendancePersonStatus status;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final Duration? duration;

  // Picker row data initialize cheyyanulla constructor.
  const AttendancePersonEntry({
    required this.id,
    required this.name,
    required this.phone,
    required this.personType,
    this.photoPath,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.duration,
  });

  // Name-il ninnu 1-2 uppercase initials undakkan.
  String get initials => AttendanceFormatters.buildInitials(name);

  // Picker status badge text return cheyyan.
  String get statusLabel {
    switch (status) {
      case AttendancePersonStatus.notIn:
        return 'Not In';
      case AttendancePersonStatus.inGym:
        return personType == 'trainer' ? 'On Duty' : 'In Gym';
      case AttendancePersonStatus.checkedOut:
        return 'Checked Out';
    }
  }

  // Picker subtitle phone + today check-in/out status cherthu build cheyyan.
  String get subtitle {
    switch (status) {
      case AttendancePersonStatus.notIn:
        return phone.trim().isNotEmpty ? phone.trim() : 'Not checked in yet';
      case AttendancePersonStatus.inGym:
        final timeText = checkInTime != null
            ? AttendanceFormatters.formatTime(checkInTime!)
            : '--';
        return 'Checked in at $timeText';
      case AttendancePersonStatus.checkedOut:
        final outText = checkOutTime != null
            ? AttendanceFormatters.formatTime(checkOutTime!)
            : '--';
        final durText = AttendanceFormatters.formatDuration(duration);
        return 'Out at $outText • $durText';
    }
  }
}

// Recent Activity-ilum Attendance History-ilum display cheyyanulla formatted item.
class AttendanceActivityViewData {
  final String id;
  final String initials;
  final String name;
  final String subtitle;
  final String statusLabel;
  final AttendanceActivityTone tone;
  final String personType;
  final String dateKey;
  final DateTime checkInTime;
  final DateTime? checkOutTime;
  final Duration? duration;
  final String checkInTimeText;
  final String checkOutTimeText;
  final String durationText;

  // Formatted attendance activity item initialize cheyyanulla constructor.
  const AttendanceActivityViewData({
    required this.id,
    required this.initials,
    required this.name,
    required this.subtitle,
    required this.statusLabel,
    required this.tone,
    required this.personType,
    required this.dateKey,
    required this.checkInTime,
    this.checkOutTime,
    this.duration,
    required this.checkInTimeText,
    required this.checkOutTimeText,
    required this.durationText,
  });

  // Sort timestamp helper: check-out cheythengil checkOutTime, illel checkInTime.
  DateTime get sortTimestamp => checkOutTime ?? checkInTime;
}

// Dashboard low-attendance highlight-inu reusable aaya immutable item.
class LowAttendanceMemberItem {
  final MemberModel member;
  final int recentCheckInsCount;
  final int daysSinceJoin;

  // Low-attendance entry initialize cheyyanulla constructor.
  const LowAttendanceMemberItem({
    required this.member,
    required this.recentCheckInsCount,
    required this.daysSinceJoin,
  });
}

// Member / Trainer daily attendance record Hive-il JSON-safe map aayi store cheyyanulla model class.
class AttendanceModel {
  final String id;
  final String personId;
  final String personName;
  final String personType; // 'member' or 'trainer'
  final String dateKey; // 'YYYY-MM-DD' local calendar date
  final DateTime checkInTime;
  final DateTime? checkOutTime;

  // Attendance record fields initialize cheyyanulla constructor.
  const AttendanceModel({
    required this.id,
    required this.personId,
    required this.personName,
    required this.personType,
    required this.dateKey,
    required this.checkInTime,
    this.checkOutTime,
  });

  // Local DateTime-il ninnu 'YYYY-MM-DD' dateKey string undakkan.
  static String buildDateKey(DateTime date) {
    final local = date.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  // Deterministic attendance record key '${personType}_${personId}_${dateKey}' build cheyyan.
  static String buildRecordId({
    required String personType,
    required String personId,
    required String dateKey,
  }) {
    final normalizedType = normalizePersonType(personType);
    return '${normalizedType}_${personId.trim()}_$dateKey';
  }

  // Person type value safe aayi 'member' allenkil 'trainer' aakki normalize cheyyan.
  static String normalizePersonType(String rawType) =>
      rawType.trim().toLowerCase() == 'trainer' ? 'trainer' : 'member';

  // Person check-out cheytho enn ariyanulla helper getter.
  bool get isCheckedOut => checkOutTime != null;

  // Record member-inte aano enn check cheyyan.
  bool get isMember => normalizePersonType(personType) == 'member';

  // Record trainer-inte aano enn check cheyyan.
  bool get isTrainer => normalizePersonType(personType) == 'trainer';

  // Check-in-um check-out-um thammilulla session duration calculate cheyyan.
  Duration? get duration {
    final outTime = checkOutTime;
    if (outTime == null) return null;
    if (outTime.isBefore(checkInTime)) return Duration.zero;
    return outTime.difference(checkInTime);
  }

  // Updated copy undakkanulla immutable helper method.
  AttendanceModel copyWith({
    String? id,
    String? personId,
    String? personName,
    String? personType,
    String? dateKey,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    bool clearCheckOutTime = false,
  }) {
    return AttendanceModel(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      personName: personName ?? this.personName,
      personType: personType ?? this.personType,
      dateKey: dateKey ?? this.dateKey,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime:
          clearCheckOutTime ? null : (checkOutTime ?? this.checkOutTime),
    );
  }

  // BackupService-nu 100% compatible aaya JSON-safe Map (ISO-8601 strings & null) build cheyyan.
  Map<String, dynamic> toMap() {
    final normalizedType = normalizePersonType(personType);
    return <String, dynamic>{
      'id': id,
      'personId': personId,
      'personName': personName,
      'personType': normalizedType,
      'dateKey': dateKey,
      'checkInTime': checkInTime.toIso8601String(),
      'checkOutTime': checkOutTime?.toIso8601String(),
    };
  }

  // Stored Hive Map-il ninnu safely AttendanceModel parse cheyyan.
  factory AttendanceModel.fromMap(Map<dynamic, dynamic> map) {
    final parsedCheckIn = _parseDateTime(map['checkInTime']) ?? DateTime.now();
    final parsedCheckOut = _parseDateTime(map['checkOutTime']);
    final normalizedType =
        normalizePersonType((map['personType'] ?? 'member').toString());
    final personId = (map['personId'] ?? '').toString().trim();
    final rawDateKey = (map['dateKey'] ?? '').toString().trim();
    final resolvedDateKey =
        rawDateKey.isNotEmpty ? rawDateKey : buildDateKey(parsedCheckIn);
    final rawId = (map['id'] ?? '').toString().trim();
    final resolvedId = rawId.isNotEmpty
        ? rawId
        : buildRecordId(
            personType: normalizedType,
            personId: personId,
            dateKey: resolvedDateKey,
          );

    return AttendanceModel(
      id: resolvedId,
      personId: personId,
      personName: (map['personName'] ?? '').toString().trim(),
      personType: normalizedType,
      dateKey: resolvedDateKey,
      checkInTime: parsedCheckIn,
      checkOutTime: parsedCheckOut,
    );
  }

  // Dynamic ISO-8601 String allenkil DateTime value safely local DateTime aakkan.
  static DateTime? _parseDateTime(dynamic raw) {
    if (raw is DateTime) return raw.toLocal();
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim())?.toLocal();
    }
    return null;
  }
}

// Both attendance controllers-ilum views-ilum duplicate illathe reuse cheyyunna pure formatting & mapping helpers.
class AttendanceFormatters {
  AttendanceFormatters._();

  // DateTime-il ninnu local year/month/day mathram edukkan.
  static DateTime dateOnly(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  // Date filter display label ('Today', 'Yesterday', or 'dd MMM').
  static String formatDateLabel(
    DateTime date, {
    DateTime? now,
    bool includeYear = false,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == -1) return 'Yesterday';
    return DateFormat(includeYear ? 'dd MMM yyyy' : 'dd MMM').format(target);
  }

  // Local time '06:45 AM' format-il return cheyyan.
  static String formatTime(DateTime time) =>
      DateFormat('hh:mm a').format(time.toLocal());

  // Session duration '1h 45m' / '45m' / '<1m' format-il return cheyyan.
  static String formatDuration(Duration? duration) {
    if (duration == null) return '—';
    final totalMinutes = duration.inMinutes;
    if (totalMinutes <= 0) {
      return duration.inSeconds > 0 ? '<1m' : '0m';
    }
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
    if (hours > 0) return '${hours}h';
    return '${minutes}m';
  }

  // Completed durations list-il ninnu formatted average stay string return cheyyan.
  static String averageDurationTextFromDurations(Iterable<Duration?> durations) {
    int totalSeconds = 0;
    int completedCount = 0;
    for (final d in durations) {
      if (d != null) {
        totalSeconds += d.inSeconds;
        completedCount++;
      }
    }
    if (completedCount == 0) return '—';
    final avgDuration = Duration(seconds: totalSeconds ~/ completedCount);
    return formatDuration(avgDuration);
  }

  // Name-il ninnu 1-2 uppercase avatar initials build cheyyan.
  static String buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // AttendanceModel-ne UI-ready formatted AttendanceActivityViewData aakkan.
  static AttendanceActivityViewData toActivityViewData(AttendanceModel model) {
    final checkInText = formatTime(model.checkInTime);
    final checkOutText =
        model.checkOutTime != null ? formatTime(model.checkOutTime!) : '—';
    final durText = formatDuration(model.duration);
    final roleWord = model.isTrainer ? 'Trainer' : 'Member';

    final String statusLabel;
    final AttendanceActivityTone tone;
    final String subtitle;
    if (model.isCheckedOut) {
      statusLabel = 'Out';
      tone = AttendanceActivityTone.checkedOut;
      subtitle = '$roleWord • $checkInText → $checkOutText ($durText)';
    } else if (model.isTrainer) {
      statusLabel = 'On duty';
      tone = AttendanceActivityTone.trainerOnDuty;
      subtitle = '$roleWord • $checkInText';
    } else {
      statusLabel = 'In gym';
      tone = AttendanceActivityTone.memberIn;
      subtitle = '$roleWord • $checkInText';
    }

    return AttendanceActivityViewData(
      id: model.id,
      initials: buildInitials(model.personName),
      name: model.personName.isNotEmpty ? model.personName : 'Unknown',
      subtitle: subtitle,
      statusLabel: statusLabel,
      tone: tone,
      personType: model.personType,
      dateKey: model.dateKey,
      checkInTime: model.checkInTime,
      checkOutTime: model.checkOutTime,
      duration: model.duration,
      checkInTimeText: checkInText,
      checkOutTimeText: checkOutText,
      durationText: durText,
    );
  }

  // Not In aadyam, pinne alphabetical order-il picker rows sort cheyyan.
  static int comparePickerEntries(
    AttendancePersonEntry a,
    AttendancePersonEntry b,
  ) {
    final statusOrder = a.status.index.compareTo(b.status.index);
    if (statusOrder != 0) return statusOrder;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
