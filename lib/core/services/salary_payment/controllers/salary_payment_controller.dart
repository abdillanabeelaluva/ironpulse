import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../../features/trainers/models/trainer_model.dart';
import '../../../database/hive_service.dart';
import '../../whatsapp_service.dart';
import '../models/salary_payment_model.dart';
import 'upi_intent_service.dart';

// Trainer salary payment validation, Hive CRUD, direct UPI intent flow handle cheyyunna controller.
class SalaryPaymentController extends ChangeNotifier {
  final UpiIntentService _upiIntentService;
  final Box<dynamic>? _paymentsBoxOverride;
  final Box<dynamic>? _settingsBoxOverride;

  SalaryPaymentModel? _currentRecord;
  bool _isLoading = false;
  bool _isLaunchingUpi = false;
  String? _errorMessage;
  UpiLaunchResult? _lastUpiResult;

  ValueListenable<Box<dynamic>>? _paymentsListenable;
  Box<dynamic>? _listenedBox;
  String? _activeTrainerId;
  String? _activeTrainerName;
  String? _activeMonthKey;
  double _activeDefaultAmount = 0.0;
  bool _isDisposed = false;
  bool _suppressHiveSync = false;

  // Optional dependency injection-ode SalaryPaymentController create cheyyan.
  SalaryPaymentController({
    UpiIntentService? upiIntentService,
    Box<dynamic>? paymentsBox,
    Box<dynamic>? settingsBox,
  })  : _upiIntentService = upiIntentService ?? const UpiIntentService(),
        _paymentsBoxOverride = paymentsBox,
        _settingsBoxOverride = settingsBox {
    if (paymentsBox != null && paymentsBox.isOpen) {
      _attachPaymentsListener(paymentsBox);
    } else if (Hive.isBoxOpen(HiveService.trainerPaymentsBoxName)) {
      _attachPaymentsListener(Hive.box<dynamic>(HiveService.trainerPaymentsBoxName));
    }
  }

  // Nilavil load cheytha salary payment record.
  SalaryPaymentModel? get currentRecord => _currentRecord;

  // Loading indicator flag.
  bool get isLoading => _isLoading;

  // UPI app launch cheyyumpol true aakunna flag.
  bool get isLaunchingUpi => _isLaunchingUpi;

  // Validation allengil error message text.
  String? get errorMessage => _errorMessage;

  // Avasanam nadanna UPI launch result.
  UpiLaunchResult? get lastUpiResult => _lastUpiResult;

  // Trainer payments Hive box safe aayi open cheythu listener bind cheyyan.
  Future<Box<dynamic>> _ensurePaymentsBox() async {
    final override = _paymentsBoxOverride;
    if (override != null && override.isOpen) {
      _attachPaymentsListener(override);
      return override;
    }
    if (Hive.isBoxOpen(HiveService.trainerPaymentsBoxName)) {
      final box = Hive.box<dynamic>(HiveService.trainerPaymentsBoxName);
      _attachPaymentsListener(box);
      return box;
    }
    final opened = await Hive.openBox<dynamic>(HiveService.trainerPaymentsBoxName);
    _attachPaymentsListener(opened);
    return opened;
  }

  // trainer_payments_box listenable attach cheythu external updates UI-il sync cheyyan.
  void _attachPaymentsListener(Box<dynamic> box) {
    if (_isDisposed || !box.isOpen) return;
    if (identical(_listenedBox, box) && _paymentsListenable != null) return;
    _paymentsListenable?.removeListener(_onPaymentsBoxChanged);
    _listenedBox = box;
    _paymentsListenable = box.listenable();
    _paymentsListenable!.addListener(_onPaymentsBoxChanged);
  }

  // External Hive writes / Backup Restore nadakkumpol cached salary payment record refresh cheyyan.
  void _onPaymentsBoxChanged() {
    if (_isDisposed || _suppressHiveSync) return;
    final box = _listenedBox;
    if (box == null || !box.isOpen) return;

    final trainerId = _activeTrainerId ?? _currentRecord?.trainerId;
    final monthKey = _activeMonthKey ?? _currentRecord?.monthKey;
    if (trainerId == null ||
        trainerId.trim().isEmpty ||
        monthKey == null ||
        monthKey.trim().isEmpty) {
      return;
    }

    final key = buildRecordId(trainerId, monthKey);
    final legacyKey = buildRecordId(trainerId, monthKey.replaceAll('_', '-'));
    final dynamic raw = box.get(key) ?? box.get(legacyKey);

    if (raw is Map) {
      final parsed = SalaryPaymentModel.fromMap(raw);
      _currentRecord = parsed.copyWith(
        id: key,
        trainerId: parsed.trainerId.isEmpty ? trainerId : parsed.trainerId,
        trainerName: parsed.trainerName.isEmpty
            ? (_activeTrainerName ?? _currentRecord?.trainerName ?? '')
            : parsed.trainerName,
        monthKey: monthKey,
      );
    } else {
      _currentRecord = SalaryPaymentModel(
        id: key,
        trainerId: trainerId,
        trainerName: _activeTrainerName ?? _currentRecord?.trainerName ?? '',
        amount: _activeDefaultAmount >= 0 ? _activeDefaultAmount : 0.0,
        monthKey: monthKey,
        note: 'Monthly Salary',
        status: PaymentStatus.pending,
        paymentMode: 'manual',
        updatedAt: DateTime.now(),
      );
    }
    notifyListeners();
  }

  // Settings box-il ninnu real gym name edukkan (set cheythittillenkil empty string).
  String get gymName {
    final override = _settingsBoxOverride;
    if (override != null && override.isOpen) {
      return (override.get('gym_name') ?? '').toString().trim();
    }
    if (!Hive.isBoxOpen(HiveService.settingsBoxName)) {
      return '';
    }
    return (HiveService.settingsBox.get('gym_name') ?? '').toString().trim();
  }

  // Current month key 'YYYY_MM' format-il generate cheyyan.
  static String currentMonthKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final month = dt.month.toString().padLeft(2, '0');
    return '${dt.year}_$month';
  }

  // Trainer-um monthKey-um chernna single record key undakkan.
  static String buildRecordId(String trainerId, String monthKey) =>
      '${trainerId}_$monthKey';

  // 'YYYY_MM' (or legacy 'YYYY-MM') string 'December 2026' format-il display label aakkan.
  static String formatMonthLabel(String monthKey) {
    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final normalized = monthKey.replaceAll('-', '_');
    final parts = normalized.split('_');
    if (parts.length != 2) return monthKey;
    final year = parts[0];
    final monthIndex = int.tryParse(parts[1]);
    if (monthIndex == null || monthIndex < 1 || monthIndex > 12) {
      return monthKey;
    }
    return '${months[monthIndex - 1]} $year';
  }

  // Header subtitle real gym name undengil athum, allengil month payout label-um tharan.
  String payoutSubtitleFor(String monthKey) {
    final label = '${formatMonthLabel(monthKey)} Payout';
    final name = gymName;
    if (name.isEmpty) return label;
    return '$name • $label';
  }

  // Amount real rupee symbol-ode Indian comma format-il display cheyyan.
  static String formatAmountDisplay(double amount) {
    if (amount <= 0) return '\u20B90';
    if (amount == amount.roundToDouble()) {
      return WhatsappService.formatRupees(amount);
    }
    final fixed = amount.toStringAsFixed(2);
    final dotIndex = fixed.indexOf('.');
    final intVal = double.tryParse(fixed.substring(0, dotIndex)) ?? 0;
    final decimalPart = fixed.substring(dotIndex);
    return '${WhatsappService.formatRupees(intVal)}$decimalPart';
  }

  // TextField pre-fill cheyyan editable numeric string undakkan.
  static String formatEditableAmount(double amount) {
    if (amount <= 0) return '';
    if (amount == amount.roundToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  // Date DD MMM YYYY format-il display cheyyan.
  static String formatDateDisplay(DateTime date) =>
      WhatsappService.formatDate(date);

  // Payment mode clean UI display label ('UPI' / 'Manual') aakki maattan.
  static String formatPaymentModeLabel(String paymentMode) =>
      paymentMode.trim().toLowerCase() == 'upi' ? 'UPI' : 'Manual';

  // Trainer details header-inu real role + shift text undakkan.
  static String formatTrainerSubtitle(TrainerModel trainer) {
    final role =
        trainer.trainerType == 'PT' ? 'Personal Trainer' : 'Normal Trainer';
    return '$role • ${trainer.displayShiftTiming}';
  }

  // Trainer phone display-nu real phone allengil neutral fallback tharan.
  static String formatTrainerPhone(TrainerModel trainer) {
    final trimmed = trainer.phone.trim();
    return trimmed.isEmpty ? 'Phone not recorded' : trimmed;
  }

  // Trainer UPI ID display-nu real value allengil 'Not added' label tharan.
  static String formatTrainerUpiLabel(TrainerModel trainer) {
    final trimmed = trainer.upiId?.trim() ?? '';
    return trimmed.isEmpty ? 'UPI ID: Not added' : 'UPI ID: $trimmed';
  }

  // Avatar-nu trainer name-il ninnu 1-2 initials undakkan.
  static String formatTrainerInitials(TrainerModel trainer) {
    final words = trainer.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'TR';
    if (words.length == 1) {
      return words.first
          .substring(0, words.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  // Trainer-nu WhatsApp message ayakkanulla URI undakkan (phone valid aanengil mathram).
  static Uri? buildTrainerMessageUri(TrainerModel trainer) {
    final cleanPhone = WhatsappService.normalizeIndianPhone(trainer.phone);
    if (cleanPhone.isEmpty) return null;
    final name = trainer.name.trim().isEmpty ? 'Coach' : trainer.name.trim();
    return WhatsappService.buildChatOrPickerUri(
      phone: trainer.phone,
      message: 'Hi $name,',
    );
  }

  // Static shared UPI validation helper (optional field check-inum reuse cheyyan).
  static String? validateUpiFormat(
    String? rawUpiId, {
    bool allowEmpty = false,
  }) {
    final trimmed = (rawUpiId ?? '').trim();
    if (trimmed.isEmpty) {
      return allowEmpty ? null : 'Enter trainer UPI ID (e.g. name@okaxis)';
    }
    final regex = RegExp(r'^[a-zA-Z0-9._\-]{2,}@[a-zA-Z0-9.\-]{2,}$');
    if (!regex.hasMatch(trimmed) ||
        trimmed.endsWith('.') ||
        trimmed.endsWith('-')) {
      return 'Enter a valid UPI ID (e.g. name@okaxis)';
    }
    return null;
  }

  // Salary amount positive number aano ennu validate cheyyan.
  String? validateAmount(String rawAmount) {
    final trimmed = rawAmount.trim();
    if (trimmed.isEmpty) {
      return 'Enter salary amount';
    }
    final parsed = double.tryParse(trimmed.replaceAll(',', ''));
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid amount greater than 0';
    }
    return null;
  }

  // Basic name@handle UPI format validate cheyyan.
  String? validateUpiId(String? rawUpiId) =>
      validateUpiFormat(rawUpiId, allowEmpty: false);

  // Trainer-nte saved UPI ID valid aano ennu check cheyyan.
  bool hasValidUpiId(String? rawUpiId) =>
      rawUpiId != null && validateUpiId(rawUpiId) == null;

  // Editable amount string double aayi parse cheyyan.
  double parseAmount(String rawValue) {
    return double.tryParse(rawValue.trim().replaceAll(',', '')) ?? 0.0;
  }

  // Previous feedback clear cheyyan.
  void clearFeedback() {
    _errorMessage = null;
    _lastUpiResult = null;
    notifyListeners();
  }

  // Trainer-nu ee month-le payment record Hive-il ninnu load cheyyan (allenkil default pending create cheyyan).
  Future<SalaryPaymentModel> loadOrCreateForMonth({
    required String trainerId,
    required String trainerName,
    double defaultAmount = 1000.0,
    String? monthKey,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final resolvedMonth = (monthKey != null && monthKey.trim().isNotEmpty)
        ? monthKey.trim()
        : currentMonthKey();
    _activeTrainerId = trainerId;
    _activeTrainerName = trainerName;
    _activeMonthKey = resolvedMonth;
    _activeDefaultAmount = defaultAmount;

    final key = buildRecordId(trainerId, resolvedMonth);
    final legacyKey = buildRecordId(trainerId, resolvedMonth.replaceAll('_', '-'));

    final box = await _ensurePaymentsBox();
    final dynamic raw = box.get(key) ?? box.get(legacyKey);

    if (raw is Map) {
      final parsed = SalaryPaymentModel.fromMap(raw);
      final normalized = parsed.copyWith(
        id: key,
        trainerId: parsed.trainerId.isEmpty ? trainerId : parsed.trainerId,
        trainerName:
            parsed.trainerName.isEmpty ? trainerName : parsed.trainerName,
        monthKey: resolvedMonth,
      );
      _currentRecord = normalized;
      _isLoading = false;
      notifyListeners();
      return normalized;
    }

    final initialRecord = SalaryPaymentModel(
      id: key,
      trainerId: trainerId,
      trainerName: trainerName,
      amount: defaultAmount >= 0 ? defaultAmount : 0.0,
      monthKey: resolvedMonth,
      note: 'Monthly Salary',
      status: PaymentStatus.pending,
      paymentMode: 'manual',
      updatedAt: DateTime.now(),
    );

    _currentRecord = initialRecord;
    _isLoading = false;
    notifyListeners();
    return initialRecord;
  }

  // Saved trainer UPI ID upayogichu direct Android UPI app launch cheyyan (blindly paid mark cheyyilla).
  Future<UpiLaunchResult> initiateDirectUpiPayment({
    required SalaryPaymentModel record,
    required String savedTrainerUpiId,
    required double amount,
    required String note,
  }) async {
    final trimmedUpi = savedTrainerUpiId.trim();
    final trimmedNote = note.trim().isEmpty ? 'Monthly Salary' : note.trim();

    if (amount <= 0) {
      const invalidAmount = UpiLaunchResult(
        status: UpiLaunchStatus.unknown,
        message: 'Enter a valid amount greater than 0.',
      );
      _errorMessage = invalidAmount.message;
      _lastUpiResult = invalidAmount;
      notifyListeners();
      return invalidAmount;
    }

    final upiErr = validateUpiId(trimmedUpi);
    if (upiErr != null) {
      final invalidUpi = UpiLaunchResult(
        status: UpiLaunchStatus.unknown,
        message: upiErr,
      );
      _errorMessage = invalidUpi.message;
      _lastUpiResult = invalidUpi;
      notifyListeners();
      return invalidUpi;
    }

    _errorMessage = null;
    _lastUpiResult = null;
    _isLaunchingUpi = true;
    notifyListeners();

    // Launch mumpu Pending + paymentMode: 'upi' + updated amount/note/upiIdSnapshot save cheyyuka.
    final pendingRecord = record.copyWith(
      amount: amount,
      note: trimmedNote,
      status: PaymentStatus.pending,
      paymentMode: 'upi',
      upiIdSnapshot: trimmedUpi,
      clearPaidAt: true,
      updatedAt: DateTime.now(),
    );
    await _saveRecord(pendingRecord);

    final result = await _upiIntentService.launchUpiPayment(
      upiId: trimmedUpi,
      payeeName: record.trainerName,
      amount: amount,
      note: trimmedNote,
    );

    _lastUpiResult = result;
    final String? returnedRef = result.approvalRef.isNotEmpty
        ? result.approvalRef
        : (result.txnId.isNotEmpty ? result.txnId : pendingRecord.utrRef);

    if (result.status == UpiLaunchStatus.success) {
      await _saveRecord(
        pendingRecord.copyWith(
          status: PaymentStatus.paid,
          paymentMode: 'upi',
          utrRef: returnedRef,
          lastUpiResponse:
              result.rawResponse.isNotEmpty ? result.rawResponse : null,
          paidAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    } else {
      // Unknown, cancelled, submitted, failure, or missing callbacks stays Pending until user confirms.
      await _saveRecord(
        pendingRecord.copyWith(
          utrRef: returnedRef,
          lastUpiResponse:
              result.rawResponse.isNotEmpty ? result.rawResponse : null,
          updatedAt: DateTime.now(),
        ),
      );
    }

    _isLaunchingUpi = false;
    notifyListeners();
    return result;
  }

  // Record Paid aayi Hive-il register cheyyan (manual allengil UPI confirmation shesham).
  Future<SalaryPaymentModel> markAsPaid(
    SalaryPaymentModel record, {
    double? amount,
    String? note,
    String? utrRef,
    DateTime? paidAt,
    String paymentMode = 'manual',
  }) async {
    final trimmedNote = (note ?? record.note).trim();
    final trimmedMode =
        paymentMode.trim().toLowerCase() == 'upi' ? 'upi' : 'manual';
    final cleanedUtr = (utrRef ?? record.utrRef)?.trim();

    final updated = record.copyWith(
      amount: amount ?? record.amount,
      note: trimmedNote.isEmpty ? 'Monthly Salary' : trimmedNote,
      status: PaymentStatus.paid,
      paymentMode: trimmedMode,
      utrRef: (cleanedUtr != null && cleanedUtr.isNotEmpty) ? cleanedUtr : null,
      clearUtrRef: cleanedUtr == null || cleanedUtr.isEmpty,
      paidAt: paidAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _errorMessage = null;
    await _saveRecord(updated);
    notifyListeners();
    return updated;
  }

  // Paid aaya payment record-ne veendum Pending aakki revert cheyyan.
  Future<SalaryPaymentModel> markAsPending(SalaryPaymentModel record) async {
    final updated = record.copyWith(
      status: PaymentStatus.pending,
      clearPaidAt: true,
      updatedAt: DateTime.now(),
    );

    _errorMessage = null;
    await _saveRecord(updated);
    notifyListeners();
    return updated;
  }

  // Existing payment record same key-il in-place overwrite cheythu update cheyyan (no duplicates).
  Future<SalaryPaymentModel> updatePaymentRecord(
    SalaryPaymentModel updated,
  ) async {
    final resolvedKey = updated.id.trim().isNotEmpty
        ? updated.id.trim()
        : buildRecordId(updated.trainerId, updated.monthKey);
    final trimmedNote = updated.note.trim();
    final cleanedUtr = updated.utrRef?.trim();

    final normalized = updated.copyWith(
      id: resolvedKey,
      note: trimmedNote.isEmpty ? 'Monthly Salary' : trimmedNote,
      paymentMode:
          updated.paymentMode.trim().toLowerCase() == 'upi' ? 'upi' : 'manual',
      utrRef: (cleanedUtr != null && cleanedUtr.isNotEmpty) ? cleanedUtr : null,
      clearUtrRef: cleanedUtr == null || cleanedUtr.isEmpty,
      paidAt: updated.status == PaymentStatus.paid
          ? (updated.paidAt ?? DateTime.now())
          : null,
      clearPaidAt: updated.status == PaymentStatus.pending,
      updatedAt: DateTime.now(),
    );

    _errorMessage = null;
    await _saveRecord(normalized);
    notifyListeners();
    return normalized;
  }

  // Hive 'trainer_payments_box'-il save cheythu current month isSalaryPaid flag sync cheyyan.
  Future<void> _saveRecord(SalaryPaymentModel record) async {
    final box = await _ensurePaymentsBox();
    _suppressHiveSync = true;
    try {
      await box.put(record.id, record.toMap());
      _currentRecord = record;

      if (record.monthKey == currentMonthKey() &&
          Hive.isBoxOpen(HiveService.trainersBoxName)) {
        final trainersBox = HiveService.trainersBox;
        final existingRaw = trainersBox.get(record.trainerId);
        if (existingRaw is Map) {
          final rawMap = Map<String, dynamic>.from(existingRaw);
          rawMap['isSalaryPaid'] = record.isPaid;
          await trainersBox.put(record.trainerId, rawMap);
        }
      }
    } finally {
      _suppressHiveSync = false;
    }
  }

  // Controller dispose cheyyumpol trainer_payments_box Hive listener safely unsubscribe cheyyan.
  @override
  void dispose() {
    _isDisposed = true;
    _paymentsListenable?.removeListener(_onPaymentsBoxChanged);
    _paymentsListenable = null;
    _listenedBox = null;
    super.dispose();
  }
}
