// Gym trainer details Hive box-il store cheyyanum serialization-inum vendiyulla model class.
class TrainerModel {
  final String id;
  final String name;
  final String phone;
  final String trainerType;
  final double salaryAmount;
  final bool isSalaryPaid;
  final String shift;
  final String? shiftTiming;
  final String? photoPath;
  final String? upiId;
  final bool isDeleted;
  final DateTime? deletedAt;

  // Ella trainer fields-um backward-compatible defaults-ode initialize cheyyanulla constructor.
  const TrainerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.trainerType = 'PT',
    this.salaryAmount = 0.0,
    this.isSalaryPaid = false,
    this.shift = 'Morning',
    this.shiftTiming,
    this.photoPath,
    this.upiId,
    this.isDeleted = false,
    this.deletedAt,
  });

  // Shift category anusarichu default timing text return cheyyan.
  static String defaultShiftTimingFor(String shiftCategory) =>
      shiftCategory.trim().toLowerCase() == 'evening'
          ? '02:00 PM - 10:00 PM'
          : '06:00 AM - 02:00 PM';

  // Shift timing string-il ninnum Morning allengil Evening category kandupidikkan.
  static String inferShiftFromTiming(String? rawTiming) {
    final lower = (rawTiming ?? '').trim().toLowerCase();
    if (lower.isEmpty) return 'Morning';
    if (lower.contains('evening') ||
        lower.contains('night') ||
        lower.contains('afternoon')) {
      return 'Evening';
    }
    final match =
        RegExp(r'^(\d{1,2})(?::\d{2})?\s*(am|pm)?').firstMatch(lower);
    if (match != null) {
      final hour = int.tryParse(match.group(1) ?? '');
      final period = match.group(2);
      if (hour != null) {
        if (period == 'pm') return 'Evening';
        if (period == 'am') return 'Morning';
        if (hour >= 12) return 'Evening';
        return 'Morning';
      }
    }
    return 'Morning';
  }

  // UI-yil kaanikkanum Edit form-il prefill cheyyanumulla shift timing string edukkan.
  String get displayShiftTiming {
    final custom = shiftTiming?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    return defaultShiftTimingFor(shift);
  }

  // Puthiya values pass cheythu TrainerModel-inte updated copy undakkan.
  TrainerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? trainerType,
    double? salaryAmount,
    bool? isSalaryPaid,
    String? shift,
    String? shiftTiming,
    bool clearShiftTiming = false,
    String? photoPath,
    bool clearPhotoPath = false,
    String? upiId,
    bool clearUpiId = false,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return TrainerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      trainerType: trainerType ?? this.trainerType,
      salaryAmount: salaryAmount ?? this.salaryAmount,
      isSalaryPaid: isSalaryPaid ?? this.isSalaryPaid,
      shift: shift ?? this.shift,
      shiftTiming:
          clearShiftTiming ? null : (shiftTiming ?? this.shiftTiming),
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  // TrainerModel-ne Hive box / Map storage-nu anuyojyamaya Map aakki maattan.
  Map<String, dynamic> toMap() {
    final normalizedType =
        trainerType.trim().toLowerCase() == 'normal' ? 'Normal' : 'PT';
    final normalizedShift =
        shift.trim().toLowerCase() == 'evening' ? 'Evening' : 'Morning';

    return {
      'id': id,
      'name': name,
      'phone': phone,
      'trainerType': normalizedType,
      'isPersonalTrainer': normalizedType == 'PT',
      'salaryAmount': salaryAmount,
      'isSalaryPaid': isSalaryPaid,
      'shift': normalizedShift,
      'shiftTiming': displayShiftTiming,
      'photoPath': photoPath,
      'upiId': upiId,
      'isDeleted': isDeleted,
      'status': isDeleted ? 'Removed' : 'Active',
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  // Stored Hive Map-il ninnum backward-compatible defaults-ode TrainerModel parse cheyyan.
  factory TrainerModel.fromMap(Map<dynamic, dynamic> map) {
    final rawStatus = (map['status'] ?? '').toString().trim().toLowerCase();
    final bool deleted = map['isDeleted'] == true || rawStatus == 'removed';

    final String resolvedType;
    final rawType = (map['trainerType'] ?? '').toString().trim().toLowerCase();
    if (rawType == 'normal') {
      resolvedType = 'Normal';
    } else if (rawType == 'pt') {
      resolvedType = 'PT';
    } else if (map['isPersonalTrainer'] == false) {
      resolvedType = 'Normal';
    } else {
      resolvedType = 'PT';
    }

    final rawShift = (map['shift'] ?? '').toString().trim().toLowerCase();
    final rawShiftTiming = (map['shiftTiming'] ?? '').toString().trim();
    final String resolvedShift;
    if (rawShift == 'evening') {
      resolvedShift = 'Evening';
    } else if (rawShift == 'morning') {
      resolvedShift = 'Morning';
    } else {
      resolvedShift = inferShiftFromTiming(rawShiftTiming);
    }

    final rawSalary = map['salaryAmount'];
    final double parsedSalary = rawSalary is num
        ? rawSalary.toDouble()
        : (double.tryParse((rawSalary ?? '').toString().trim()) ?? 0.0);

    final rawDeletedAt = map['deletedAt'];
    DateTime? parsedDeletedAt;
    if (rawDeletedAt is DateTime) {
      parsedDeletedAt = rawDeletedAt;
    } else if (rawDeletedAt != null) {
      parsedDeletedAt = DateTime.tryParse(rawDeletedAt.toString().trim());
    }

    final rawPhoto = map['photoPath']?.toString().trim();
    final rawUpi = map['upiId']?.toString().trim();

    return TrainerModel(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      trainerType: resolvedType,
      salaryAmount: parsedSalary,
      isSalaryPaid: map['isSalaryPaid'] == true,
      shift: resolvedShift,
      shiftTiming: rawShiftTiming.isNotEmpty ? rawShiftTiming : null,
      photoPath: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      upiId: (rawUpi != null && rawUpi.isNotEmpty) ? rawUpi : null,
      isDeleted: deleted,
      deletedAt: parsedDeletedAt,
    );
  }
}
