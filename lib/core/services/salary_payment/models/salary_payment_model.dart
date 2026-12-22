// Trainer salary payment-inte nilavilulla status represent cheyyunna enum.
enum PaymentStatus {
  pending,
  paid,
}

// Offline trainer salary payment record-inte pure Dart data model.
class SalaryPaymentModel {
  // Unique payment record key: '${trainerId}_${monthKey}'.
  final String id;

  // Related trainer id.
  final String trainerId;

  // Payment record save cheytha trainer name.
  final String trainerName;

  // Salary payout amount in INR.
  final double amount;

  // Payout month identifier in 'YYYY_MM' format.
  final String monthKey;

  // Payment remark/note (default 'Monthly Salary').
  final String note;

  // Nilavilulla payment status (default pending).
  final PaymentStatus status;

  // Payment mode ('upi' allengil 'manual').
  final String paymentMode;

  // Optional UPI transaction/reference number allengil receipt reference.
  final String? utrRef;

  // Payment completed aaya timestamp (pending aanengil null).
  final DateTime? paidAt;

  // External UPI app thirichu thanna raw response string.
  final String? lastUpiResponse;

  // Internal snapshot of trainer UPI ID used at payout time (Pay UI-yil kaanikkilla).
  final String? upiIdSnapshot;

  // Record avasanam update cheytha samayam.
  final DateTime updatedAt;

  // Immutable SalaryPaymentModel instance create cheyyanulla constructor.
  const SalaryPaymentModel({
    required this.id,
    required this.trainerId,
    required this.trainerName,
    required this.amount,
    required this.monthKey,
    this.note = 'Monthly Salary',
    this.status = PaymentStatus.pending,
    this.paymentMode = 'manual',
    this.utrRef,
    this.paidAt,
    this.lastUpiResponse,
    this.upiIdSnapshot,
    required this.updatedAt,
  });

  // Payment completed aano ennu check cheyyanulla getter.
  bool get isPaid => status == PaymentStatus.paid;

  // Existing SalaryPaymentModel-il kurachu fields update cheythu puthiya copy tharan.
  SalaryPaymentModel copyWith({
    String? id,
    String? trainerId,
    String? trainerName,
    double? amount,
    String? monthKey,
    String? note,
    PaymentStatus? status,
    String? paymentMode,
    String? utrRef,
    bool clearUtrRef = false,
    DateTime? paidAt,
    bool clearPaidAt = false,
    String? lastUpiResponse,
    bool clearLastUpiResponse = false,
    String? upiIdSnapshot,
    bool clearUpiIdSnapshot = false,
    DateTime? updatedAt,
  }) {
    return SalaryPaymentModel(
      id: id ?? this.id,
      trainerId: trainerId ?? this.trainerId,
      trainerName: trainerName ?? this.trainerName,
      amount: amount ?? this.amount,
      monthKey: monthKey ?? this.monthKey,
      note: note ?? this.note,
      status: status ?? this.status,
      paymentMode: paymentMode ?? this.paymentMode,
      utrRef: clearUtrRef ? null : (utrRef ?? this.utrRef),
      paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
      lastUpiResponse: clearLastUpiResponse
          ? null
          : (lastUpiResponse ?? this.lastUpiResponse),
      upiIdSnapshot:
          clearUpiIdSnapshot ? null : (upiIdSnapshot ?? this.upiIdSnapshot),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Hive map storage-lekkku convert cheyyanulla serializer.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'trainerId': trainerId,
      'trainerName': trainerName,
      'amount': amount,
      'monthKey': monthKey,
      'note': note,
      'status': status.name,
      'paymentMode': _normalizeMode(paymentMode),
      'utrRef': utrRef,
      'paidAt': paidAt?.toIso8601String(),
      'lastUpiResponse': lastUpiResponse,
      'upiIdSnapshot': upiIdSnapshot,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  // Hive-il ninnu kittunna raw map-il ninnu null-safe & backward-compatible aayi parse cheyyan.
  factory SalaryPaymentModel.fromMap(Map<dynamic, dynamic> rawMap) {
    final map = Map<String, dynamic>.from(rawMap);
    final rawStatus = (map['status'] ?? 'pending').toString().trim().toLowerCase();
    final parsedStatus = rawStatus == PaymentStatus.paid.name
        ? PaymentStatus.paid
        : PaymentStatus.pending;

    final rawNote = (map['note'] ?? '').toString().trim();
    final rawMode = (map['paymentMode'] ?? 'manual').toString();
    final rawUtr = map['utrRef']?.toString().trim();
    final rawUpiResp = map['lastUpiResponse']?.toString().trim();
    final rawUpiSnapshot =
        (map['upiIdSnapshot'] ?? map['upiId'])?.toString().trim();

    return SalaryPaymentModel(
      id: (map['id'] ?? '').toString(),
      trainerId: (map['trainerId'] ?? '').toString(),
      trainerName: (map['trainerName'] ?? '').toString(),
      amount: _parseDouble(map['amount']),
      monthKey: (map['monthKey'] ?? '').toString(),
      note: rawNote.isEmpty ? 'Monthly Salary' : rawNote,
      status: parsedStatus,
      paymentMode: _normalizeMode(rawMode),
      utrRef: (rawUtr == null || rawUtr.isEmpty) ? null : rawUtr,
      paidAt: _parseDate(map['paidAt']),
      lastUpiResponse:
          (rawUpiResp == null || rawUpiResp.isEmpty) ? null : rawUpiResp,
      upiIdSnapshot: (rawUpiSnapshot == null || rawUpiSnapshot.isEmpty)
          ? null
          : rawUpiSnapshot,
      updatedAt: _parseDate(map['updatedAt']) ?? DateTime.now(),
    );
  }

  // Payment mode lowercase 'upi' allengil 'manual' aayi normalize cheyyan.
  static String _normalizeMode(String mode) {
    return mode.trim().toLowerCase() == 'upi' ? 'upi' : 'manual';
  }

  // Dynamic numeric value safely double-ilekku convert cheyyan.
  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

  // ISO date string allengil DateTime safely parse cheyyan.
  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }
}
