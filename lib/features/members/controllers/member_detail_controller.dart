import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/features/members/controllers/members_directory_controller.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// UI color mapping-nu vendiyulla BMI category enum.
enum BmiCategory { uncalculated, underweight, normal, overweight, obese }

// UI status badge color mapping-nu vendiyulla member membership status enum.
enum MemberDetailStatus { active, expiring, expired, removed }

// Payment History list-ile oro row-um represent cheyyunna immutable data item.
class MemberPaymentEntry {
  final String title;
  final String subtitle;
  final String amountText;

  // Payment entry details initialize cheyyanulla constructor.
  const MemberPaymentEntry({
    required this.title,
    required this.subtitle,
    required this.amountText,
  });
}

// MemberDetailScreen-ile Hive data listening, BMI math, payment filtering, raw-map mutations handle cheyyunna controller.
class MemberDetailController extends ChangeNotifier {
  final String? memberId;

  late final ValueListenable<Box<dynamic>> _membersListenable;
  late final ValueListenable<Box<dynamic>> _paymentsListenable;

  Map<String, dynamic>? _rawMap;
  MemberModel? _member;
  List<MemberPaymentEntry> _paymentEntries = const [];

  // Hive membersBox-um paymentsBox-um listen cheyyathudanganum data load cheyyanumulla constructor.
  MemberDetailController(this.memberId) {
    _membersListenable = HiveService.membersBox.listenable();
    _paymentsListenable = HiveService.paymentsBox.listenable();
    _syncFromHive();
    _membersListenable.addListener(_onHiveChanged);
    _paymentsListenable.addListener(_onHiveChanged);
  }

  // Hive boxes-il change varumpol cached member data-um payments list-um puthukki UI-ye ariyikkan.
  void _onHiveChanged() {
    _syncFromHive();
    notifyListeners();
  }

  // Hive boxes-il ninnu member raw map, MemberModel, payment history enniva sync cheyyan.
  void _syncFromHive() {
    final id = memberId?.trim();
    if (id == null || id.isEmpty) {
      _rawMap = null;
      _member = null;
      _paymentEntries = const [];
      return;
    }

    final stored = HiveService.membersBox.get(id);
    if (stored is Map) {
      final map = Map<String, dynamic>.from(stored);
      map['id'] ??= id;
      _rawMap = map;
      _member = MemberModel.fromMap(map);
    } else {
      _rawMap = null;
      _member = null;
    }

    _paymentEntries = _loadPaymentsForMember(id);
  }

  // PaymentsBox-il ninnu ee member-inu mathramulla payment records sort cheythu edukkan.
  List<MemberPaymentEntry> _loadPaymentsForMember(String id) {
    final List<({DateTime date, MemberPaymentEntry entry})> items = [];

    for (final raw in HiveService.paymentsBox.values) {
      if (raw is! Map) continue;
      if ((raw['memberId'] ?? '').toString().trim() != id) continue;

      final amount = _toDouble(raw['amount']);
      final parsedDate = DateTime.tryParse(raw['date']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final planMonths = (raw['planMonths'] as num?)?.toInt();
      final rawType = (raw['type'] ?? '').toString().trim();
      final mode = (raw['paymentMode'] ?? 'Cash').toString().trim();

      final title = rawType.isNotEmpty
          ? (planMonths != null
              ? '${planMonths == 1 ? '1 Month' : '$planMonths Months'} ($rawType)'
              : rawType)
          : (planMonths != null
              ? (planMonths == 1 ? '1 Month Plan' : '$planMonths Months Plan')
              : 'Membership Payment');

      final subtitle = parsedDate.millisecondsSinceEpoch > 0
          ? '${_formatDate(parsedDate)} • $mode'
          : mode;

      final formattedAmount =
          '₹${NumberFormat('#,##0', 'en_IN').format(amount.round())}';

      items.add((
        date: parsedDate,
        entry: MemberPaymentEntry(
          title: title,
          subtitle: subtitle,
          amountText: formattedAmount,
        ),
      ));
    }

    items.sort((a, b) => b.date.compareTo(a.date));
    return items.map((item) => item.entry).toList();
  }

  // Parsed MemberModel object edukkan (illenkil null).
  MemberModel? get member => _member;

  // Valid member record Hive-il undo enn check cheyyan.
  bool get hasMember => _member != null;

  // Settings-il save cheytha gym name edukkan.
  String get gymName => HiveService.gymName;

  // App bar subtitle-il kaanikkanulla gym name-um short member ID-um build cheyyan.
  String get headerSubtitle {
    final id = _member?.id ?? memberId;
    if (id == null || id.trim().isEmpty) {
      return '$gymName • ID #--';
    }
    final shortId = id.length > 8 ? id.substring(id.length - 6) : id;
    return '$gymName • ID #$shortId';
  }

  // Hero card-il kaanikkanulla member peru edukkan.
  String get displayName {
    final name = _member?.name.trim() ?? '';
    return name.isNotEmpty ? name : 'Member Name';
  }

  // Hero card-il kaanikkanulla phone number edukkan.
  String get displayPhone {
    final phone = _member?.phone.trim() ?? '';
    return phone.isNotEmpty ? phone : '--';
  }

  // Hero card-il photo undo enn check cheyyan.
  String? get heroPhotoPath => _member?.photoPath;

  // DateTime-il ninnum Year, Month, Day mathram edukkan.
  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  // Membership expiry status enum calculate cheyyan.
  MemberDetailStatus get detailStatus {
    final m = _member;
    if (m == null) return MemberDetailStatus.active;
    if (m.status.trim().toLowerCase() == 'removed') {
      return MemberDetailStatus.removed;
    }

    final today = _dateOnly(DateTime.now());
    final days = _dateOnly(m.expiryDate).difference(today).inDays;
    if (days < 0) return MemberDetailStatus.expired;
    if (days <= 3) return MemberDetailStatus.expiring;
    return MemberDetailStatus.active;
  }

  // Hero status pill text build cheyyan.
  String get statusPillText {
    final m = _member;
    if (m == null) return 'Status • Expiry not set';
    if (m.status.trim().toLowerCase() == 'removed') return 'Removed • Inactive';

    final expiryText = _formatDate(m.expiryDate);
    if (detailStatus == MemberDetailStatus.expired) {
      return 'Expired • $expiryText';
    }
    return '${m.status} • Expires $expiryText';
  }

  // Assigned trainer peru label build cheyyan.
  String get assignedTrainerDisplay {
    final m = _member;
    if (m == null || !m.isPersonalTraining) return 'Not assigned';
    final trainer = m.assignedTrainer?.trim() ?? '';
    return trainer.isNotEmpty ? '$trainer (PT)' : 'Not assigned';
  }

  // TrainersBox-il ninnu assigned trainer-inte shift timing kandupidikkan.
  String get trainerShiftText {
    final m = _member;
    if (m == null || !m.isPersonalTraining) return '--:--';
    final trainerName = m.assignedTrainer?.trim().toLowerCase() ?? '';
    if (trainerName.isEmpty) return '--:--';

    for (final raw in HiveService.trainersBox.values) {
      if (raw is Map) {
        final name = (raw['name'] ?? '').toString().trim().toLowerCase();
        if (name == trainerName) {
          final shift = (raw['shiftTiming'] ?? '').toString().trim();
          if (shift.isNotEmpty) return shift;
        }
      }
    }
    return '--:--';
  }

  // Start weight raw map-ilo weightHistory-lo ninnu edukkan.
  double? get startWeight {
    final explicitStart = _toDouble(_rawMap?['startWeight']);
    if (explicitStart > 0) return explicitStart;

    final rawHistory = _rawMap?['weightHistory'];
    if (rawHistory is List && rawHistory.isNotEmpty) {
      final first = rawHistory.first;
      if (first is Map) {
        final w = _toDouble(first['weight']);
        if (w > 0) return w;
      }
    }

    return currentWeight;
  }

  // Ippozhathe body weight edukkan.
  double? get currentWeight {
    final w = _member?.weight ?? 0;
    return w > 0 ? w : null;
  }

  // Member height (cm) edukkan.
  double? get currentHeight {
    final h = _member?.height ?? 0;
    return h > 0 ? h : null;
  }

  // Start weight formatted text aayi tharan.
  String get startWeightText => _formatMetric(startWeight, 'kg', '-- kg');

  // Current weight formatted text aayi tharan.
  String get currentWeightText => _formatMetric(currentWeight, 'kg', '-- kg');

  // Start weight-um current weight-um thammilulla delta text build cheyyan.
  String get weightDeltaText {
    final start = startWeight;
    final current = currentWeight;
    if (start == null || current == null) return '-- kg';
    final diff = current - start;
    if (diff.abs() < 0.05) return '0 kg';
    final sign = diff > 0 ? '+' : '-';
    return '$sign${_formatNumber(diff.abs())} kg';
  }

  // Weight delta loss/neutral aano gain aano enn UI color-nu tharan (null = unrecorded).
  bool? get isWeightLossOrStable {
    final start = startWeight;
    final current = currentWeight;
    if (start == null || current == null) return null;
    return (current - start) <= 0.05;
  }

  // Height formatted text aayi tharan.
  String get heightText => _formatMetric(currentHeight, 'cm', '-- cm');

  // Weight (kg), Height (cm) upayogichu automatic BMI calculate cheyyan.
  double? get bmiValue {
    final w = currentWeight;
    final h = currentHeight;
    if (w == null || h == null || h <= 0) return null;
    final heightMeters = h / 100.0;
    return w / (heightMeters * heightMeters);
  }

  // Calculated BMI anusarichu BmiCategory enum decide cheyyan.
  BmiCategory get bmiCategory {
    final bmi = bmiValue;
    if (bmi == null) return BmiCategory.uncalculated;
    if (bmi < 18.5) return BmiCategory.underweight;
    if (bmi < 25.0) return BmiCategory.normal;
    if (bmi < 30.0) return BmiCategory.overweight;
    return BmiCategory.obese;
  }

  // BMI value-um category label-um chertha UI display text tharan.
  String get bmiDisplayText {
    final bmi = bmiValue;
    if (bmi == null) return '-- • Not calculated';
    final categoryLabel = switch (bmiCategory) {
      BmiCategory.uncalculated => 'Not calculated',
      BmiCategory.underweight => 'Underweight',
      BmiCategory.normal => 'Normal',
      BmiCategory.overweight => 'Overweight',
      BmiCategory.obese => 'Obese',
    };
    return '${bmi.toStringAsFixed(1)} • $categoryLabel';
  }

  // Fitness goal display text edukkan.
  String get fitnessGoalText => _member?.fitnessGoal?.label ?? 'Not set';

  // Blood group display text edukkan.
  String get bloodGroupText => _member?.bloodGroup?.label ?? 'Not recorded';

  // Allergies display text edukkan.
  String get allergiesText {
    final val = _member?.allergies?.trim() ?? '';
    return val.isNotEmpty ? val : 'Not recorded';
  }

  // Injury history display text edukkan.
  String get injuryHistoryText {
    final val = _member?.injuryHistory?.trim() ?? '';
    return val.isNotEmpty ? val : 'Not recorded';
  }

  // Weight update dialog prefill cheyyan current weight string tharan.
  String get weightInputValue =>
      currentWeight != null ? _formatNumber(currentWeight!) : '';

  // Height update dialog prefill cheyyan current height string tharan.
  String get heightInputValue =>
      currentHeight != null ? _formatNumber(currentHeight!) : '';

  // Raw map-il save cheytha AI dietPlan Map edukkan.
  Map<String, dynamic>? get dietPlan {
    final rawPlan = _rawMap?['dietPlan'];
    if (rawPlan is Map) {
      return Map<String, dynamic>.from(rawPlan);
    }
    return null;
  }

  // Raw map-il save cheytha trainer diet suggestion preference edukkan.
  String get dietSuggestion =>
      (_rawMap?['dietSuggestion'] ?? '').toString().trim();

  // Raw map-il save cheytha preferred diet output language edukkan.
  String get dietLanguage =>
      (_rawMap?['dietLanguage'] ?? '').toString().trim();

  // AI Diet card-il kaanikkanulla member personalization subtitle build cheyyan.
  String get aiDietSubtitle {
    final m = _member;
    if (m == null) return 'Personalized diet plan will appear once generated';
    final parts = <String>[
      if (currentWeight != null) currentWeightText,
      if (m.fitnessGoal != null) m.fitnessGoal!.label,
    ];
    if (parts.isEmpty) {
      return 'Personalized for ${m.name}';
    }
    return 'Personalized for ${m.name} • ${parts.join(' • ')}';
  }

  // AI Diet card-inum WhatsApp message-inum vendi fitness goal label (set allengil empty) edukkan.
  String get aiFitnessGoal => _member?.fitnessGoal?.label ?? '';

  // Filtered payment history rows edukkan.
  List<MemberPaymentEntry> get paymentEntries =>
      List.unmodifiable(_paymentEntries);

  // Payment count badge text build cheyyan.
  String get paymentCountText {
    final count = _paymentEntries.length;
    return '$count ${count == 1 ? 'Entry' : 'Entries'}';
  }

  // Before transformation photo path edukkan.
  String? get beforePhotoPath {
    final path = _rawMap?['beforePhotoPath']?.toString().trim() ?? '';
    return path.isNotEmpty ? path : null;
  }

  // After transformation photo path (illenkil member profile photo) edukkan.
  String? get afterPhotoPath {
    final afterPath = _rawMap?['afterPhotoPath']?.toString().trim() ?? '';
    if (afterPath.isNotEmpty) return afterPath;
    final profilePath = _member?.photoPath?.trim() ?? '';
    return profilePath.isNotEmpty ? profilePath : null;
  }

  // Before photo caption text build cheyyan.
  String get beforeWeightCaption => 'Before • $startWeightText';

  // After photo caption text build cheyyan.
  String get afterWeightCaption => 'After • $currentWeightText';

  // Transformation note display text edukkan.
  String get transformationNote {
    final note = _rawMap?['transformationNote']?.toString().trim() ?? '';
    return note.isNotEmpty ? note : 'No diet or transformation notes added yet.';
  }

  // Transformation note edit dialog prefill string edukkan.
  String get rawTransformationNoteInput =>
      _rawMap?['transformationNote']?.toString().trim() ?? '';

  // Raw map read-modify-write cheythu Weight, Height, StartWeight, WeightHistory enniva update cheyyan.
  Future<String?> updateWeightAndHeight(double weight, double height) async {
    final id = memberId?.trim();
    if (id == null || id.isEmpty || _member == null) {
      return 'Member record not found';
    }
    if (weight <= 0 || weight > 400) {
      return 'Enter a valid weight in kg';
    }
    if (height <= 0 || height > 300) {
      return 'Enter a valid height in cm';
    }

    final raw = readRawMemberMap(id, _member);
    final previousStart = _toDouble(raw['startWeight']);
    final previousWeight = _toDouble(raw['weight']);
    if (previousStart <= 0) {
      raw['startWeight'] = previousWeight > 0 ? previousWeight : weight;
    }

    final existingHistory = raw['weightHistory'];
    final List<dynamic> history = existingHistory is List
        ? List<dynamic>.from(existingHistory)
        : <dynamic>[];
    history.add(<String, dynamic>{
      'weight': weight,
      'height': height,
      'date': DateTime.now().toIso8601String(),
    });

    raw['weight'] = weight;
    raw['height'] = height;
    raw['weightHistory'] = history;

    await HiveService.membersBox.put(id, raw);
    return null;
  }

  // Raw map read-modify-write cheythu transformation/diet note save cheyyan.
  Future<void> updateTransformationNote(String note) async {
    final id = memberId?.trim();
    if (id == null || id.isEmpty || _member == null) return;

    final raw = readRawMemberMap(id, _member);
    final trimmed = note.trim();
    if (trimmed.isEmpty) {
      raw.remove('transformationNote');
    } else {
      raw['transformationNote'] = trimmed;
    }
    await HiveService.membersBox.put(id, raw);
  }

  // Member expiry status allengil pending dues anusarichu WhatsApp reminder URI WhatsappService vazhi undakkan.
  Uri? buildReminderWhatsAppUri() {
    final m = _member;
    if (m == null || m.status.trim().toLowerCase() == 'removed') return null;

    final gymName = HiveService.gymName;
    final status = detailStatus;
    if (status == MemberDetailStatus.expired) {
      final today = _dateOnly(DateTime.now());
      final overdueDays = today.difference(_dateOnly(m.expiryDate)).inDays;
      return WhatsappService.buildExpiredReminderUri(
        name: m.name,
        phone: m.phone,
        expiryDate: m.expiryDate,
        overdueDays: overdueDays > 0 ? overdueDays : 1,
        pendingBalance: m.balanceDue,
        planName: m.planName,
        gymName: gymName,
      );
    }

    if (status == MemberDetailStatus.expiring) {
      final today = _dateOnly(DateTime.now());
      final daysLeft = _dateOnly(m.expiryDate).difference(today).inDays;
      return WhatsappService.buildExpiringSoonReminderUri(
        name: m.name,
        phone: m.phone,
        daysLeft: daysLeft,
        expiryDate: m.expiryDate,
        pendingBalance: m.balanceDue,
        planName: m.planName,
        gymName: gymName,
      );
    }

    if (m.balanceDue > 0) {
      return WhatsappService.buildPendingFeeReminderUri(
        name: m.name,
        phone: m.phone,
        totalFee: m.totalFee,
        paidAmount: m.amountPaid,
        pendingBalance: m.balanceDue,
        expiryDate: m.expiryDate,
        gymName: gymName,
      );
    }

    return null;
  }

  // Raw map read-modify-write cheythu member-ne 'Removed' aakki soft-delete cheyyan.
  Future<void> softDeleteMember() async {
    final id = memberId?.trim();
    if (id == null || id.isEmpty || _member == null) return;

    final raw = readRawMemberMap(id, _member);
    raw['status'] = 'Removed';
    await HiveService.membersBox.put(id, raw);
  }

  // Dynamic Hive field safely double aakki maattan.
  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

  // Number integer aanengil decimal illathe clean format cheyyan.
  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  // Weight/Height value-um unit-um cherthu format cheyyan.
  String _formatMetric(double? value, String unit, String fallback) {
    if (value == null || value <= 0) return fallback;
    return '${_formatNumber(value)} $unit';
  }

  // Date DD MMM YYYY format-il string aakkan.
  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  // Screen close aakumpol Hive listeners clean aayi remove cheyyan.
  @override
  void dispose() {
    _membersListenable.removeListener(_onHiveChanged);
    _paymentsListenable.removeListener(_onHiveChanged);
    super.dispose();
  }
}
