import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/salary_payment/controllers/salary_payment_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';

// Add/Edit trainer save/update outcome UI layer-ilekk clean aayi return cheyyunna typed result.
class TrainerSaveResult {
  final TrainerModel? trainer;
  final String? error;

  // Saved trainer model allengil error message hold cheyyunna constructor.
  const TrainerSaveResult({this.trainer, this.error});

  // Save/update successful aayo enn check cheyyan.
  bool get isSuccess => error == null && trainer != null;
}

// Trainers Directory-ile Hive listening, filtering, search, PT client count, Add/Edit CRUD logic handle cheyyunna controller.
class TrainerController extends ChangeNotifier {
  static const List<String> filterOptions = [
    'All',
    'Salary Paid',
    'Salary Pending',
    'Morning Shift',
    'Evening Shift',
  ];

  final ImagePicker _imagePicker = ImagePicker();

  int selectedTabIndex = 0;
  String searchQuery = '';
  int selectedFilterIndex = 0;

  late final ValueListenable<Box<dynamic>> _trainersListenable;
  late final ValueListenable<Box<dynamic>> _membersListenable;

  List<TrainerModel> _allTrainers = const [];
  Map<String, int> _clientCountsByTrainerId = const {};
  Map<String, int> _clientCountsByAssignedName = const {};

  // Hive trainersBox-um membersBox-um listen cheythu initial trainer data load cheyyanulla constructor.
  TrainerController() {
    _trainersListenable = HiveService.trainersBox.listenable();
    _membersListenable = HiveService.membersBox.listenable();
    _syncFromHive();
    _trainersListenable.addListener(_onHiveChanged);
    _membersListenable.addListener(_onHiveChanged);
  }

  // Active (soft-deleted allatha) total coaches count edukkan.
  int get totalCount => ptCount + normalCount;

  // Currently selected filter chip label edukkan.
  String get selectedFilter => filterOptions[selectedFilterIndex];

  // Active (soft-deleted allatha) PT trainers-inte ennam edukkan.
  int get ptCount =>
      _allTrainers.where((t) => !t.isDeleted && t.trainerType == 'PT').length;

  // Active (soft-deleted allatha) Normal trainers-inte ennam edukkan.
  int get normalCount => _allTrainers
      .where((t) => !t.isDeleted && t.trainerType == 'Normal')
      .length;

  // Soft-delete cheytha trash trainers-inte ennam edukkan.
  int get deletedCount => _allTrainers.where((t) => t.isDeleted).length;

  // Trash archive-il kaanikkanulla deleted trainers list edukkan.
  List<TrainerModel> get deletedTrainers => List.unmodifiable(
        _allTrainers.where((t) => t.isDeleted).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ),
      );

  // Active tab, search query, filter chip enniva cherthu filtered trainers list edukkan.
  List<TrainerModel> get filteredTrainers {
    final targetType = selectedTabIndex == 0 ? 'PT' : 'Normal';
    final query = searchQuery.trim().toLowerCase();
    final compactQuery = query.replaceAll(' ', '');
    final filter = selectedFilter;

    final list = _allTrainers.where((trainer) {
      if (trainer.isDeleted) return false;
      if (trainer.trainerType != targetType) return false;

      if (query.isNotEmpty) {
        final nameMatch = trainer.name.toLowerCase().contains(query);
        final phoneMatch = trainer.phone
            .replaceAll(' ', '')
            .toLowerCase()
            .contains(compactQuery);
        if (!nameMatch && !phoneMatch) return false;
      }

      switch (filter) {
        case 'Salary Paid':
          return trainer.isSalaryPaid;
        case 'Salary Pending':
          return !trainer.isSalaryPaid;
        case 'Morning Shift':
          return trainer.shift.toLowerCase() == 'morning';
        case 'Evening Shift':
          return trainer.shift.toLowerCase() == 'evening';
        default:
          return true;
      }
    }).toList();

    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(list);
  }

  // Active tab (0 = PT, 1 = Normal) maatti UI refresh cheyyan.
  void setTab(int index) {
    final clamped = index == 1 ? 1 : 0;
    if (selectedTabIndex == clamped) return;
    selectedTabIndex = clamped;
    notifyListeners();
  }

  // Live search query maatti UI list filter cheyyan.
  void setSearchQuery(String query) {
    if (searchQuery == query) return;
    searchQuery = query;
    notifyListeners();
  }

  // Filter chip index select cheythu UI refresh cheyyan.
  void setFilterIndex(int index) {
    if (index < 0 || index >= filterOptions.length) return;
    if (selectedFilterIndex == index) return;
    selectedFilterIndex = index;
    notifyListeners();
  }

  // Filter chip label name vechu select cheyyan.
  void setFilter(String filterLabel) {
    final index = filterOptions.indexOf(filterLabel);
    if (index != -1) {
      setFilterIndex(index);
    }
  }

  // Screen return aakumpol Hive-il ninnu state manually refresh cheyyan.
  void refresh() {
    _syncFromHive();
    notifyListeners();
  }

  // Non-deleted PT members-il ee trainer-inu assign cheythittulla active clients ennam edukkan.
  int clientCountFor(TrainerModel trainer) {
    if (trainer.trainerType != 'PT') return 0;
    final idCount = _clientCountsByTrainerId[trainer.id] ?? 0;
    final normalizedName = trainer.name.trim().toLowerCase();
    final nameCount = normalizedName.isNotEmpty
        ? (_clientCountsByAssignedName[normalizedName] ?? 0)
        : 0;
    return idCount + nameCount;
  }

  // Salary double value comma-formatted whole rupee string aakki format cheyyan.
  String formatSalaryAmount(double amount) {
    final rounded = amount < 0 ? 0 : amount.round();
    final digits = rounded.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '$formattedRest,$lastThree';
  }

  // Edit mode-il salary TextEditingController pre-fill cheyyan clean numeric text return cheyyan.
  String formatSalaryInput(double amount) {
    if (amount <= 0) return '';
    if (amount == amount.roundToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toString();
  }

  // Hive box maarumpol trainers-um member PT client counts-um rebuild cheythu UI notify cheyyan.
  void _onHiveChanged() {
    _syncFromHive();
    notifyListeners();
  }

  // Hive trainersBox-um membersBox-um read cheythu local cache puthukkan.
  void _syncFromHive() {
    final List<TrainerModel> parsedTrainers = [];
    for (final entry in HiveService.trainersBox.toMap().entries) {
      final raw = entry.value;
      if (raw is Map) {
        final map = Map<dynamic, dynamic>.from(raw);
        if ((map['id'] ?? '').toString().trim().isEmpty) {
          map['id'] = entry.key.toString();
        }
        parsedTrainers.add(TrainerModel.fromMap(map));
      }
    }

    final Map<String, TrainerModel> trainersById = {
      for (final trainer in parsedTrainers) trainer.id: trainer,
    };
    final Map<String, int> countsById = {};
    final Map<String, int> countsByName = {};

    for (final raw in HiveService.membersBox.values) {
      if (raw is! Map) continue;
      final status = (raw['status'] ?? 'Active').toString().trim().toLowerCase();
      if (status == 'removed' || raw['isDeleted'] == true) continue;

      final isPt = raw['isPersonalTraining'] == true ||
          raw['hasPersonalTrainer'] == true;
      if (!isPt) continue;

      final trainerId = (raw['trainerId'] ?? '').toString().trim();
      final assignedName =
          (raw['assignedTrainer'] ?? '').toString().trim().toLowerCase();

      if (trainerId.isNotEmpty && trainersById.containsKey(trainerId)) {
        countsById[trainerId] = (countsById[trainerId] ?? 0) + 1;
      } else if (assignedName.isNotEmpty) {
        countsByName[assignedName] = (countsByName[assignedName] ?? 0) + 1;
      }
    }

    _allTrainers = parsedTrainers;
    _clientCountsByTrainerId = countsById;
    _clientCountsByAssignedName = countsByName;
  }

  // Stored trainersBox-il ninnu key allenkil id match cheythu raw Hive map kandupidikkan.
  Map<dynamic, dynamic>? _readRawTrainerMap(String trainerId) {
    final direct = HiveService.trainersBox.get(trainerId);
    if (direct is Map) {
      final map = Map<dynamic, dynamic>.from(direct);
      if ((map['id'] ?? '').toString().trim().isEmpty) {
        map['id'] = trainerId;
      }
      return map;
    }

    for (final entry in HiveService.trainersBox.toMap().entries) {
      if (entry.value is Map) {
        final map = Map<dynamic, dynamic>.from(entry.value as Map);
        final entryId = (map['id'] ?? entry.key).toString().trim();
        if (entryId == trainerId) {
          if ((map['id'] ?? '').toString().trim().isEmpty) {
            map['id'] = trainerId;
          }
          return map;
        }
      }
    }
    return null;
  }

  // Stored record key kandupidichu existing entry in-place overwrite cheyyan.
  Object? _resolveHiveKey(String trainerId) {
    if (HiveService.trainersBox.containsKey(trainerId)) {
      return trainerId;
    }
    for (final entry in HiveService.trainersBox.toMap().entries) {
      if (entry.value is Map) {
        final map = entry.value as Map;
        final entryId = (map['id'] ?? entry.key).toString().trim();
        if (entryId == trainerId) {
          return entry.key;
        }
      }
    }
    return trainerId;
  }

  // Trainer ID vechu existing Hive record parse cheythu edukkan.
  TrainerModel? findTrainerById(String trainerId) {
    final raw = _readRawTrainerMap(trainerId.trim());
    if (raw == null) return null;
    return TrainerModel.fromMap(raw);
  }

  // Camera allenkil Gallery-il ninnum optional trainer photo eduthu file path return cheyyan.
  Future<String?> pickPhotoPath({required bool fromCamera}) async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1080,
      );
      return file?.path;
    } catch (_) {
      return null;
    }
  }

  // Trainer form required fields-um optional salary number-um optional UPI ID-um validate cheythu error message (illenkil null) return cheyyan.
  String? validateTrainerForm({
    required String name,
    required String phone,
    String salaryText = '',
    String upiId = '',
  }) {
    if (name.trim().isEmpty) return 'Please enter trainer name';
    if (phone.trim().isEmpty) return 'Please enter phone number';

    final trimmedSalary = salaryText.trim();
    if (trimmedSalary.isNotEmpty) {
      final parsed = double.tryParse(trimmedSalary);
      if (parsed == null || parsed < 0) {
        return 'Enter a valid salary amount';
      }
    }

    final upiError = SalaryPaymentController.validateUpiFormat(
      upiId,
      allowEmpty: true,
    );
    if (upiError != null) return upiError;

    return null;
  }

  // Project convention (TR_<timestamp>) anusarichu collision-free unique trainer ID undakkan.
  String _generateUniqueTrainerId() {
    var counter = DateTime.now().millisecondsSinceEpoch;
    while (HiveService.trainersBox.containsKey('TR_$counter')) {
      counter++;
    }
    return 'TR_$counter';
  }

  // UI form submit cheyyumpol Add allengil Edit mode anusarichu controller logic dispatch cheyyan.
  Future<TrainerSaveResult> submitTrainerForm({
    TrainerModel? existingTrainer,
    required String name,
    required String phone,
    required bool isPersonalTrainer,
    required String shiftTiming,
    String salaryText = '',
    String upiId = '',
    String? photoPath,
    bool clearPhotoPath = false,
  }) async {
    final trimmedSalary = salaryText.trim();
    final double resolvedSalary = trimmedSalary.isEmpty
        ? 0.0
        : (double.tryParse(trimmedSalary) ?? 0.0);
    final trimmedUpi = upiId.trim();

    if (existingTrainer != null) {
      return updateTrainer(
        existingTrainer: existingTrainer,
        name: name,
        phone: phone,
        isPersonalTrainer: isPersonalTrainer,
        shiftTiming: shiftTiming,
        salaryAmount: resolvedSalary,
        upiId: trimmedUpi.isEmpty ? null : trimmedUpi,
        clearUpiId: trimmedUpi.isEmpty,
        photoPath: photoPath,
        clearPhotoPath: clearPhotoPath,
      );
    }

    return addTrainer(
      name: name,
      phone: phone,
      isPersonalTrainer: isPersonalTrainer,
      shiftTiming: shiftTiming,
      salaryAmount: resolvedSalary,
      upiId: trimmedUpi.isEmpty ? null : trimmedUpi,
      photoPath: photoPath,
    );
  }

  // Puthiya trainer validate cheythu unique ID generate cheythu Hive trainersBox-il add cheyyan.
  Future<TrainerSaveResult> addTrainer({
    required String name,
    required String phone,
    bool isPersonalTrainer = true,
    String shiftTiming = '',
    double salaryAmount = 0.0,
    bool isSalaryPaid = false,
    String? upiId,
    String? photoPath,
  }) async {
    final trimmedUpi = upiId?.trim() ?? '';
    final validationError = validateTrainerForm(
      name: name,
      phone: phone,
      upiId: trimmedUpi,
    );
    if (validationError != null) {
      return TrainerSaveResult(error: validationError);
    }
    if (salaryAmount < 0) {
      return const TrainerSaveResult(error: 'Enter a valid salary amount');
    }

    final rawTiming = shiftTiming.trim();
    final resolvedShift = TrainerModel.inferShiftFromTiming(rawTiming);
    final effectiveTiming = rawTiming.isNotEmpty
        ? rawTiming
        : TrainerModel.defaultShiftTimingFor(resolvedShift);

    final trainer = TrainerModel(
      id: _generateUniqueTrainerId(),
      name: name.trim(),
      phone: phone.trim(),
      trainerType: isPersonalTrainer ? 'PT' : 'Normal',
      salaryAmount: salaryAmount,
      isSalaryPaid: isSalaryPaid,
      shift: resolvedShift,
      shiftTiming: effectiveTiming,
      upiId: trimmedUpi.isEmpty ? null : trimmedUpi,
      photoPath: (photoPath != null && photoPath.trim().isNotEmpty)
          ? photoPath.trim()
          : null,
    );

    await saveTrainer(trainer);
    return TrainerSaveResult(trainer: trainer);
  }

  // Existing trainer details validate cheythu duplicate undakkathe existing Hive key-il overwrite cheyyan.
  Future<TrainerSaveResult> updateTrainer({
    required TrainerModel existingTrainer,
    required String name,
    required String phone,
    bool? isPersonalTrainer,
    String? shiftTiming,
    double? salaryAmount,
    bool? isSalaryPaid,
    String? upiId,
    bool clearUpiId = false,
    String? photoPath,
    bool clearPhotoPath = false,
  }) async {
    final trimmedUpi = upiId?.trim() ?? '';
    final validationError = validateTrainerForm(
      name: name,
      phone: phone,
      upiId: clearUpiId ? '' : trimmedUpi,
    );
    if (validationError != null) {
      return TrainerSaveResult(error: validationError);
    }
    if (salaryAmount != null && salaryAmount < 0) {
      return const TrainerSaveResult(error: 'Enter a valid salary amount');
    }

    final existingMap = _readRawTrainerMap(existingTrainer.id);
    final latest = existingMap != null
        ? TrainerModel.fromMap(existingMap)
        : existingTrainer;

    final resolvedIsPt = isPersonalTrainer ?? (latest.trainerType == 'PT');
    final rawTiming = (shiftTiming ?? latest.displayShiftTiming).trim();
    final resolvedShift = TrainerModel.inferShiftFromTiming(rawTiming);
    final effectiveTiming = rawTiming.isNotEmpty
        ? rawTiming
        : TrainerModel.defaultShiftTimingFor(resolvedShift);

    final updated = latest.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      trainerType: resolvedIsPt ? 'PT' : 'Normal',
      salaryAmount: salaryAmount ?? latest.salaryAmount,
      isSalaryPaid: isSalaryPaid ?? latest.isSalaryPaid,
      shift: resolvedShift,
      shiftTiming: effectiveTiming,
      upiId: trimmedUpi.isEmpty ? null : trimmedUpi,
      clearUpiId: clearUpiId,
      photoPath: photoPath,
      clearPhotoPath: clearPhotoPath,
    );

    await saveTrainer(updated, existingFallbackMap: existingMap);
    return TrainerSaveResult(trainer: updated);
  }

  // Trainer record-ne existing key-il raw map merge vazhi Hive trainersBox-il save/update cheyyan (box.add upayogikkilla).
  Future<void> saveTrainer(
    TrainerModel trainer, {
    Map<dynamic, dynamic>? existingFallbackMap,
  }) async {
    final hiveKey = _resolveHiveKey(trainer.id);
    final existing = HiveService.trainersBox.get(hiveKey) ?? existingFallbackMap;
    final Map<String, dynamic> merged = existing is Map
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    merged.addAll(trainer.toMap());
    await HiveService.trainersBox.put(hiveKey, merged);
    _syncFromHive();
    notifyListeners();
  }

  // Trainer ID vechu existing record read cheythu updater apply cheythu save cheyyanulla shared helper.
  Future<void> _updateExistingTrainerRecord(
    String trainerId,
    TrainerModel Function(TrainerModel current) updater,
  ) async {
    final map = _readRawTrainerMap(trainerId);
    if (map == null) return;
    final current = TrainerModel.fromMap(map);
    await saveTrainer(updater(current), existingFallbackMap: map);
  }

  // Trainer salary Paid / Pending status toggle cheythu Hive-il save cheyyan.
  Future<void> toggleSalaryPaid(String trainerId) =>
      _updateExistingTrainerRecord(
        trainerId,
        (current) => current.copyWith(isSalaryPaid: !current.isSalaryPaid),
      );

  // Trainer-ne soft-delete cheythu trash archive-ilekk mattan.
  Future<void> softDeleteTrainer(String trainerId) =>
      _updateExistingTrainerRecord(
        trainerId,
        (current) => current.copyWith(
          isDeleted: true,
          deletedAt: DateTime.now(),
        ),
      );

  // Trash archive-il ninnu trainer-ne thirichu active directory-ilekk restore cheyyan.
  Future<void> restoreTrainer(String trainerId) =>
      _updateExistingTrainerRecord(
        trainerId,
        (current) => current.copyWith(
          isDeleted: false,
          clearDeletedAt: true,
        ),
      );

  // Trash archive-il ninnum trainer record permanently delete cheyyan.
  Future<void> permanentlyDeleteTrainer(String trainerId) async {
    final hiveKey = _resolveHiveKey(trainerId);
    await HiveService.trainersBox.delete(hiveKey);
    _syncFromHive();
    notifyListeners();
  }

  // Screen close aakumpol Hive box listeners cleanly remove cheyyan.
  @override
  void dispose() {
    _trainersListenable.removeListener(_onHiveChanged);
    _membersListenable.removeListener(_onHiveChanged);
    super.dispose();
  }
}
