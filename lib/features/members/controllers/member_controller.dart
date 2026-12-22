import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ironpulse/core/constants/app_enums.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

// Add/Edit member form-inte validation, Hive save, photo pick logic handle cheyyunna controller.
class MemberController extends ChangeNotifier {
  // Input Controllers — orikkal create cheythu screen build-il recreate cheyyaruth.
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController weightController = TextEditingController();
  final TextEditingController heightController = TextEditingController();
  final TextEditingController allergiesController = TextEditingController();
  final TextEditingController injuryController = TextEditingController();
  final TextEditingController amountPaidController = TextEditingController();
  final FocusNode weightFocusNode = FocusNode();
  final FocusNode heightFocusNode = FocusNode();
  final ValueNotifier<int> bodyMetricsTick = ValueNotifier<int>(0);

  final ImagePicker _imagePicker = ImagePicker();

  final String? editingMemberId;
  MemberModel? _existingMember;
  Map<dynamic, dynamic>? _existingRawMap;
  double? _loadedTotalFee;
  String? _loadedPlanName;
  DateTime? _loadedJoinDate;
  DateTime? _loadedExpiryDate;
  bool _planModified = false;

  // Form States (Default null & 0)
  String? photoPath;
  BloodGroup? selectedBloodGroup;
  FitnessGoal? selectedFitnessGoal;
  PaymentMode? selectedPaymentMode;
  int? selectedPlanMonths;
  bool isPersonalTraining = false;
  String? selectedTrainer;
  bool isSaving = false;
  Uri? _pendingWhatsAppUri;

  final List<int> availablePlanMonths = const [1, 3, 6, 12];

  // Puthiya member save aayathinu shesham ready aaya WhatsApp receipt URI edukkan (consume cheythal clear aakum).
  Uri? get pendingWhatsAppUri => _pendingWhatsAppUri;

  // Pending WhatsApp receipt URI orikkal read cheythu clear cheyyan.
  Uri? consumePendingWhatsAppUri() {
    final uri = _pendingWhatsAppUri;
    _pendingWhatsAppUri = null;
    return uri;
  }

  // Puthiya member add cheyyanum allenkil memberId undengil Edit mode prefill cheyyanumulla constructor.
  MemberController({String? memberId}) : editingMemberId = memberId {
    weightController.addListener(_onBodyMetricsChanged);
    heightController.addListener(_onBodyMetricsChanged);
    if (memberId != null && memberId.trim().isNotEmpty) {
      _loadExistingMember(memberId);
    }
  }

  // Weight/Height type cheyyumpol BMI preview mathram refresh cheyyan (form fields rebuild cheyyilla).
  void _onBodyMetricsChanged() {
    bodyMetricsTick.value = bodyMetricsTick.value + 1;
  }

  // Weight, height text-il ninnu live BMI preview sentence undakkan.
  String get liveBmiText {
    final weight = double.tryParse(weightController.text.trim());
    final height = double.tryParse(heightController.text.trim());
    if (weight == null || height == null || weight <= 0 || height <= 0) {
      return 'Enter weight and height to see BMI';
    }
    final bmi = weight / ((height / 100) * (height / 100));
    return 'BMI ${bmi.toStringAsFixed(1)} • ${_bmiLabel(bmi)}';
  }

  // BMI number-ne category label aakki maattan.
  String _bmiLabel(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  // Controller edit mode-il aano enn ariyanulla getter.
  bool get isEditMode => _existingMember != null;

  // Hive membersBox-il ninnu existing member details eduthu ella form fields-um auto-fill cheyyan.
  void _loadExistingMember(String memberId) {
    final raw = HiveService.membersBox.get(memberId);
    if (raw is! Map) return;

    final map = Map<dynamic, dynamic>.from(raw);
    map['id'] ??= memberId;
    final member = MemberModel.fromMap(map);

    _existingRawMap = map;
    _existingMember = member;
    _loadedTotalFee = member.totalFee > 0 ? member.totalFee : null;
    _loadedPlanName = member.planName.trim().isNotEmpty
        ? member.planName.trim()
        : null;
    _loadedJoinDate = member.joinDate;
    _loadedExpiryDate = member.expiryDate;
    _planModified = false;

    nameController.text = member.name;
    phoneController.text = member.phone;
    photoPath = member.photoPath;
    weightController.text =
        member.weight > 0 ? _formatNumberInput(member.weight) : '';
    heightController.text =
        member.height > 0 ? _formatNumberInput(member.height) : '';
    selectedBloodGroup = member.bloodGroup;
    allergiesController.text = member.allergies ?? '';
    injuryController.text = member.injuryHistory ?? '';
    selectedFitnessGoal = member.fitnessGoal;
    selectedPlanMonths = member.planMonths;
    amountPaidController.text =
        member.amountPaid > 0 ? _formatNumberInput(member.amountPaid) : '';
    selectedPaymentMode = member.paymentMode;
    isPersonalTraining = member.isPersonalTraining;
    selectedTrainer = member.assignedTrainer;
  }

  // Double value decimal illatha samayath clean integer string aakki format cheyyan.
  String _formatNumberInput(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  // Settings-ile defaultMonthlyRate vechu plan options list undakkan (edit mode custom plan preserve sahitham).
  List<String> get planOptions {
    final monthlyRate = HiveService.defaultMonthlyRate;
    final List<String> options = monthlyRate <= 0
        ? <String>[]
        : availablePlanMonths.map((months) {
            final fee = monthlyRate * months;
            final label = months == 1 ? '1 Month' : '$months Months';
            return '$label Standard — ${_formatCurrency(fee)}';
          }).toList();

    if (isEditMode &&
        !_planModified &&
        _loadedPlanName != null &&
        !options.contains(_loadedPlanName)) {
      options.insert(0, _loadedPlanName!);
    }
    return options;
  }

  // Select cheytha plan months-nu matching aaya dropdown label edukkan.
  String? get selectedPlanLabel {
    if (selectedPlanMonths == null) return null;
    if (isEditMode && !_planModified && _loadedPlanName != null) {
      return _loadedPlanName;
    }
    final fee = HiveService.defaultMonthlyRate * selectedPlanMonths!;
    final label =
        selectedPlanMonths == 1 ? '1 Month' : '$selectedPlanMonths Months';
    return '$label Standard — ${_formatCurrency(fee)}';
  }

  // Hive trainersBox-il ninnum active trainers list edukkan (assigned trainer preserve cheyyum).
  List<String> get trainerOptions {
    final trainers = <String>[];
    for (final raw in HiveService.trainersBox.values) {
      if (raw is Map && (raw['status'] ?? 'Active') == 'Active') {
        final name = (raw['name'] ?? '').toString().trim();
        if (name.isNotEmpty) {
          trainers.add(name);
        }
      }
    }
    final existingTrainer = selectedTrainer?.trim() ?? '';
    if (existingTrainer.isNotEmpty && !trainers.contains(existingTrainer)) {
      trainers.add(existingTrainer);
    }
    return trainers;
  }

  // Select cheytha plan months anusarichu total fee calculate cheyyan.
  double get totalPlanFee {
    if (selectedPlanMonths == null) return 0;
    if (isEditMode && !_planModified && _loadedTotalFee != null) {
      return _loadedTotalFee!;
    }
    return HiveService.defaultMonthlyRate * selectedPlanMonths!;
  }

  // Amount paid text field-il ninnum double value edukkan.
  double get amountPaid =>
      double.tryParse(amountPaidController.text.trim()) ?? 0;

  // Total fee-il ninnum paid amount kurachu balance due calculate cheyyan.
  double get balanceDue {
    final due = totalPlanFee - amountPaid;
    return due > 0 ? due : 0;
  }

  // Select cheytha plan months vechu expiry date calculate cheyyan.
  DateTime? get calculatedExpiryDate {
    if (selectedPlanMonths == null) return null;
    if (isEditMode && !_planModified && _loadedExpiryDate != null) {
      return _loadedExpiryDate;
    }
    return _addMonths(_loadedJoinDate ?? DateTime.now(), selectedPlanMonths!);
  }

  // Plan fee section title label build cheyyan.
  String get planFeeLabel => selectedPlanMonths == null
      ? 'Total Plan Fee'
      : 'Total Plan Fee · ${selectedPlanMonths == 1 ? '1 Month' : '$selectedPlanMonths Months'}';

  // Total plan fee formatted currency text aayi edukkan.
  String get totalPlanFeeText => _formatCurrency(totalPlanFee);

  // Plan validity + expiry date text build cheyyan.
  String? get validityText {
    final expiry = calculatedExpiryDate;
    if (expiry == null || selectedPlanMonths == null) return null;
    final duration =
        selectedPlanMonths == 1 ? '1 Month' : '$selectedPlanMonths Months';
    return '$duration Validity · Expires ${_formatDate(expiry)}';
  }

  // Balance due formatted currency text aayi edukkan.
  String get balanceDueText => _formatCurrency(balanceDue);

  // Total fee vs amount paid breakdown text build cheyyan.
  String get paymentBreakdownText =>
      '${_formatCurrency(totalPlanFee)} - ${_formatCurrency(amountPaid)} paid';

  // Profile photo path set cheythu UI update cheyyan.
  void setPhotoPath(String? path) {
    photoPath = path;
    notifyListeners();
  }

  // Camera-il ninnum optional member photo capture cheyyan.
  Future<void> pickPhotoFromCamera() => _pickPhoto(ImageSource.camera);

  // Gallery-il ninnum optional member photo choose cheyyan.
  Future<void> pickPhotoFromGallery() => _pickPhoto(ImageSource.gallery);

  // Select cheytha member photo remove cheyyan.
  void clearPhoto() => setPhotoPath(null);

  // ImagePicker vazhi optional photo eduthu path save cheyyan (illengilum form submit aakum).
  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );
      if (file != null) {
        setPhotoPath(file.path);
      }
    } catch (_) {
      // Photo optional aayath kond error vannalum form submit cheyyunnath block aavilla.
    }
  }

  // Blood group chip select/unselect cheyyan.
  void selectBloodGroup(String label) {
    final parsed = BloodGroup.fromString(label);
    selectedBloodGroup = selectedBloodGroup == parsed ? null : parsed;
    notifyListeners();
  }

  // Fitness goal chip select/unselect cheyyan.
  void selectFitnessGoal(String label) {
    final parsed = FitnessGoal.fromString(label);
    selectedFitnessGoal = selectedFitnessGoal == parsed ? null : parsed;
    notifyListeners();
  }

  // Dropdown-il select cheytha label-il ninnum plan months kandupidikkan.
  void selectPlanByLabel(String? label) {
    if (label == null) {
      selectedPlanMonths = null;
      _planModified = true;
    } else if (isEditMode && !_planModified && label == _loadedPlanName) {
      return;
    } else {
      _planModified = true;
      _loadedTotalFee = null;
      _loadedPlanName = null;
      final monthlyRate = HiveService.defaultMonthlyRate;
      final standardOptions = monthlyRate <= 0
          ? const <String>[]
          : availablePlanMonths.map((months) {
              final fee = monthlyRate * months;
              final unit = months == 1 ? '1 Month' : '$months Months';
              return '$unit Standard — ${_formatCurrency(fee)}';
            }).toList();
      final index = standardOptions.indexOf(label);
      selectedPlanMonths = index != -1 ? availablePlanMonths[index] : null;
    }
    notifyListeners();
  }

  // UPI / Cash payment mode select cheyyan.
  void selectPaymentMode(String label) {
    selectedPaymentMode = PaymentMode.fromString(label);
    notifyListeners();
  }

  // Amount paid maattumpol balance due UI refresh cheyyan.
  void onAmountPaidChanged(String _) {
    notifyListeners();
  }

  // Personal Training / Normal training type toggle cheyyan.
  void setTrainingType(bool isPt) {
    isPersonalTraining = isPt;
    if (!isPt) {
      selectedTrainer = null;
    }
    notifyListeners();
  }

  // Assigned trainer select cheyyan.
  void selectTrainer(String? trainer) {
    selectedTrainer = trainer;
    notifyListeners();
  }

  // Member form-ile required fields validate cheythu error string (illenkil null) return cheyyan.
  String? validateMemberForm() {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty) return 'Please enter member name';
    if (phone.isEmpty) return 'Please enter phone number';
    if (selectedPlanMonths == null) return 'Please select a membership plan';
    if (selectedPaymentMode == null) return 'Please select a payment mode';
    if (amountPaid < 0) return 'Amount paid cannot be negative';
    if (amountPaid > totalPlanFee) {
      return 'Amount paid cannot exceed total plan fee';
    }
    return null;
  }

  // Form values-il ninnu MemberModel object build cheyyan (Add & Update randinum shared helper).
  MemberModel _buildMemberModel({
    required String id,
    required DateTime joinDate,
    required DateTime expiryDate,
    required String status,
  }) {
    return MemberModel(
      id: id,
      name: nameController.text.trim(),
      phone: phoneController.text.trim(),
      photoPath: photoPath,
      weight: double.tryParse(weightController.text.trim()) ?? 0,
      height: double.tryParse(heightController.text.trim()) ?? 0,
      bloodGroup: selectedBloodGroup,
      allergies: allergiesController.text.trim().isEmpty
          ? null
          : allergiesController.text.trim(),
      injuryHistory: injuryController.text.trim().isEmpty
          ? null
          : injuryController.text.trim(),
      fitnessGoal: selectedFitnessGoal,
      planMonths: selectedPlanMonths!,
      planName: selectedPlanLabel ?? '',
      totalFee: totalPlanFee,
      amountPaid: amountPaid,
      balanceDue: balanceDue,
      paymentMode: selectedPaymentMode,
      joinDate: joinDate,
      expiryDate: expiryDate,
      isPersonalTraining: isPersonalTraining,
      assignedTrainer: isPersonalTraining ? selectedTrainer : null,
      status: status,
    );
  }

  // Puthiya member-ne validate cheythu Hive membersBox & paymentsBox-il save cheythu WhatsApp receipt URI ready aakkan.
  Future<String?> addMember() async {
    _pendingWhatsAppUri = null;
    final validationError = validateMemberForm();
    if (validationError != null) return validationError;

    isSaving = true;
    notifyListeners();

    try {
      final now = DateTime.now();
      final memberId = 'MEM_${now.millisecondsSinceEpoch}';
      final expiry = _addMonths(now, selectedPlanMonths!);

      final member = _buildMemberModel(
        id: memberId,
        joinDate: now,
        expiryDate: expiry,
        status: 'Active',
      );

      // Member data membersBox-il save cheyyunnu.
      await HiveService.membersBox.put(member.id, member.toMap());

      // Fee payment nadannittundel paymentsBox-ilum save cheyyunnu.
      if (amountPaid > 0) {
        final paymentId = 'PAY_${now.millisecondsSinceEpoch}';
        await HiveService.paymentsBox.put(paymentId, {
          'id': paymentId,
          'memberId': member.id,
          'memberName': member.name,
          'amount': amountPaid,
          'paymentMode': selectedPaymentMode!.label,
          'planMonths': selectedPlanMonths,
          'date': now.toIso8601String(),
          'type': 'New Admission',
        });
      }

      _pendingWhatsAppUri = buildAdmissionWhatsAppUri(
        memberId: member.id,
        name: member.name,
        phone: member.phone,
        planName: member.planName,
        joinDate: member.joinDate,
        expiryDate: member.expiryDate,
        totalFee: member.totalFee,
        paidAmount: member.amountPaid,
        pendingAmount: member.balanceDue,
        paymentMethod: member.paymentMode?.label,
        isPersonalTraining: member.isPersonalTraining,
        assignedTrainer: member.assignedTrainer,
      );

      return null;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // Edit mode-il ulla existing raw Hive map-il puthiya fields merge cheythu overwrite cheyyan (WhatsApp URI null aakum).
  Future<String?> updateMember() async {
    _pendingWhatsAppUri = null;
    final existing = _existingMember;
    if (existing == null) return 'Member record not found';

    final validationError = validateMemberForm();
    if (validationError != null) return validationError;

    isSaving = true;
    notifyListeners();

    try {
      final joinDate = _loadedJoinDate ?? existing.joinDate;
      final expiryDate = _planModified
          ? _addMonths(joinDate, selectedPlanMonths!)
          : (_loadedExpiryDate ?? _addMonths(joinDate, selectedPlanMonths!));

      final updatedMember = _buildMemberModel(
        id: existing.id,
        joinDate: joinDate,
        expiryDate: expiryDate,
        status: existing.status,
      );

      final latestRaw = HiveService.membersBox.get(existing.id);
      final Map<String, dynamic> mergedMap;
      if (latestRaw is Map) {
        mergedMap = Map<String, dynamic>.from(latestRaw);
      } else if (_existingRawMap != null) {
        mergedMap = Map<String, dynamic>.from(_existingRawMap!);
      } else {
        mergedMap = <String, dynamic>{};
      }
      mergedMap.addAll(updatedMember.toMap());

      await HiveService.membersBox.put(existing.id, mergedMap);
      return null;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // Puthiya member admission receipt WhatsApp URI WhatsappService vazhi undakkan.
  Uri buildAdmissionWhatsAppUri({
    required String memberId,
    required String name,
    required String phone,
    required String planName,
    required DateTime joinDate,
    required DateTime expiryDate,
    required double totalFee,
    required double paidAmount,
    required double pendingAmount,
    String? paymentMethod,
    bool isPersonalTraining = false,
    String? assignedTrainer,
  }) {
    return WhatsappService.buildAdmissionReceiptUri(
      memberId: memberId,
      name: name,
      phone: phone,
      planName: planName,
      joinDate: joinDate,
      expiryDate: expiryDate,
      totalFee: totalFee,
      paidAmount: paidAmount,
      pendingAmount: pendingAmount,
      paymentMethod: paymentMethod,
      isPersonalTraining: isPersonalTraining,
      assignedTrainer: assignedTrainer,
    );
  }

  // Date-ilekk exact months kootti valid day return cheyyan.
  DateTime _addMonths(DateTime date, int months) {
    final totalMonths = date.month + months;
    final year = date.year + (totalMonths - 1) ~/ 12;
    final month = ((totalMonths - 1) % 12) + 1;
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    final day = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;
    return DateTime(year, month, day);
  }

  // Rupee amount clean string aayi format cheyyan.
  String _formatCurrency(double amount) {
    if (amount == amount.roundToDouble()) {
      return '₹${amount.toInt()}';
    }
    return '₹${amount.toStringAsFixed(2)}';
  }

  // Date DD MMM YYYY format-il string aakkan.
  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  // Controller close aakumpol listeners, TextEditingControllers, FocusNodes, ValueNotifier enniva dispose cheyyan.
  @override
  void dispose() {
    weightController.removeListener(_onBodyMetricsChanged);
    heightController.removeListener(_onBodyMetricsChanged);
    nameController.dispose();
    phoneController.dispose();
    weightController.dispose();
    heightController.dispose();
    allergiesController.dispose();
    injuryController.dispose();
    amountPaidController.dispose();
    weightFocusNode.dispose();
    heightFocusNode.dispose();
    bodyMetricsTick.dispose();
    super.dispose();
  }
}
