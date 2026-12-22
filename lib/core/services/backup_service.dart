import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';

// Native SAF file save / pick outcome represent cheyyunna enum.
enum BackupFileStatus {
  saved,
  picked,
  cancelled,
  unsupportedPlatform,
  error,
}

// MethodChannel backup/export/pick call result hold cheyyunna model.
class BackupFileResult {
  final BackupFileStatus status;
  final String message;
  final String content;
  final String fileName;

  // BackupFileResult instance create cheyyanulla constructor.
  const BackupFileResult({
    required this.status,
    required this.message,
    this.content = '',
    this.fileName = '',
  });
}

// Hive restore action-inte outcome return cheyyunna summary object.
class BackupRestoreResult {
  final bool isSuccess;
  final int restoredBoxCount;
  final int restoredEntryCount;
  final String message;

  // BackupRestoreResult instance create cheyyanulla constructor.
  const BackupRestoreResult({
    required this.isSuccess,
    this.restoredBoxCount = 0,
    this.restoredEntryCount = 0,
    required this.message,
  });
}

typedef BackupChannelInvoker = Future<dynamic> Function(
  String method,
  Map<String, dynamic> arguments,
);

// Hive JSON backup export/restore-um 12-month financial CSV export-um native SAF vazhi handle cheyyunna service.
class BackupService {
  // MainActivity.kt-il register cheythittulla SAF file MethodChannel name.
  static const MethodChannel _channel =
      MethodChannel('com.ironpulse/backup_files');

  static const String appIdentifier = 'IronPulse';
  static const int currentSchemaVersion = 1;

  // Always included core Hive boxes.
  static const List<String> coreBoxNames = <String>[
    HiveService.settingsBoxName,
    HiveService.membersBoxName,
    HiveService.paymentsBoxName,
    HiveService.trainersBoxName,
    HiveService.trainerPaymentsBoxName,
  ];

  // Optional Hive boxes included when non-empty.
  static const List<String> optionalBoxNames = <String>[
    HiveService.attendanceBoxName,
    HiveService.expensesBoxName,
  ];

  // Ella known Hive box names restore validation-nu vendi list cheyyunnu.
  static const List<String> allKnownBoxNames = <String>[
    ...coreBoxNames,
    ...optionalBoxNames,
  ];

  final BackupChannelInvoker? _invokerOverride;
  final bool Function()? _isAndroidOverride;
  final Map<String, Box<dynamic>>? boxOverrides;

  // Production-ilum unit testing-inum injectable dependencies accept cheyyunna constructor.
  const BackupService({
    BackupChannelInvoker? invoker,
    bool Function()? isAndroidChecker,
    this.boxOverrides,
  })  : _invokerOverride = invoker,
        _isAndroidOverride = isAndroidChecker;

  // Current platform Android (non-web) aano enn check cheyyan.
  bool get _isAndroid {
    final override = _isAndroidOverride;
    if (override != null) return override();
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  // Test override allengil Hive-il ninnu open box edukkan (open allengil null).
  Box<dynamic>? _getOpenBoxIfPresent(String boxName) {
    final override = boxOverrides?[boxName];
    if (override != null && override.isOpen) {
      return override;
    }
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return null;
  }

  // Restore cheyyumpol box open cheythu tharan.
  Future<Box<dynamic>> _ensureBox(String boxName) async {
    final override = boxOverrides?[boxName];
    if (override != null && override.isOpen) {
      return override;
    }
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return Hive.openBox<dynamic>(boxName);
  }

  // Ella populated Hive boxes-um versioned JSON map aakki export cheyyan.
  Map<String, dynamic> buildBackupPayload({DateTime? exportedAt}) {
    final Map<String, dynamic> boxesPayload = <String, dynamic>{};

    for (final boxName in coreBoxNames) {
      final box = _getOpenBoxIfPresent(boxName);
      if (box != null) {
        boxesPayload[boxName] = _exportBoxMap(box);
      }
    }

    for (final boxName in optionalBoxNames) {
      final box = _getOpenBoxIfPresent(boxName);
      if (box != null && box.isNotEmpty) {
        boxesPayload[boxName] = _exportBoxMap(box);
      }
    }

    return <String, dynamic>{
      'app': appIdentifier,
      'version': currentSchemaVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'boxes': boxesPayload,
    };
  }

  // JSON-safe formatted backup payload string generate cheyyan.
  String buildBackupJson({DateTime? exportedAt}) {
    return const JsonEncoder.withIndent('  ')
        .convert(buildBackupPayload(exportedAt: exportedAt));
  }

  // Corrupted allengil wrong JSON file reject cheythu valid backup mathram parse cheyyan.
  Map<String, dynamic>? validateAndParseBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) return null;

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return null;

      final root = Map<String, dynamic>.from(decoded);
      if (root['app'] != appIdentifier) return null;

      final rawVersion = root['version'];
      if (rawVersion is! int && rawVersion is! num) return null;
      if (rawVersion.toInt() < 1) return null;

      final rawBoxes = root['boxes'];
      if (rawBoxes is! Map) return null;

      final Map<String, dynamic> validatedBoxes = <String, dynamic>{};
      for (final entry in rawBoxes.entries) {
        final boxKey = entry.key.toString();
        if (!allKnownBoxNames.contains(boxKey)) continue;
        if (entry.value is! Map) {
          return null;
        }
        final boxEntries = <String, dynamic>{};
        for (final item in (entry.value as Map).entries) {
          boxEntries[item.key.toString()] = item.value;
        }
        validatedBoxes[boxKey] = boxEntries;
      }

      if (validatedBoxes.isEmpty && rawBoxes.isNotEmpty) {
        // Backup JSON contains only unknown box keys and no recognizable IronPulse data.
        return null;
      }

      return <String, dynamic>{
        'app': appIdentifier,
        'version': rawVersion.toInt(),
        'exportedAt': (root['exportedAt'] ?? '').toString(),
        'boxes': validatedBoxes,
      };
    } catch (_) {
      return null;
    }
  }

  // Validated backup map-il ninnum known Hive boxes clear cheythu clean entries restore cheyyan.
  Future<BackupRestoreResult> restoreBackup(
    Map<String, dynamic> parsedBackup,
  ) async {
    if (parsedBackup['app'] != appIdentifier ||
        parsedBackup['boxes'] is! Map) {
      return const BackupRestoreResult(
        isSuccess: false,
        message: 'Invalid IronPulse backup format.',
      );
    }

    final boxesMap = Map<String, dynamic>.from(parsedBackup['boxes'] as Map);
    int restoredBoxes = 0;
    int restoredEntries = 0;

    try {
      for (final boxName in allKnownBoxNames) {
        final rawBoxData = boxesMap[boxName];
        if (rawBoxData is! Map) continue;

        final box = await _ensureBox(boxName);
        final Map<String, dynamic> entriesToRestore = <String, dynamic>{};
        for (final entry in rawBoxData.entries) {
          entriesToRestore[entry.key.toString()] =
              _sanitizeRestoredValue(entry.value);
        }

        await box.clear();
        if (entriesToRestore.isNotEmpty) {
          await box.putAll(entriesToRestore);
        }
        restoredBoxes++;
        restoredEntries += entriesToRestore.length;
      }

      return BackupRestoreResult(
        isSuccess: true,
        restoredBoxCount: restoredBoxes,
        restoredEntryCount: restoredEntries,
        message:
            'Restored $restoredEntries records across $restoredBoxes boxes.',
      );
    } catch (_) {
      return const BackupRestoreResult(
        isSuccess: false,
        message: 'Could not restore backup data.',
      );
    }
  }

  // Real Hive payment data (payments_box + trainer_payments_box) vechu 12-month CSV report undakkan.
  String buildTwelveMonthReportCsv({DateTime? referenceDate}) {
    final anchor = referenceDate ?? DateTime.now();
    final List<DateTime> months = List<DateTime>.generate(
      12,
      (index) => DateTime(anchor.year, anchor.month - (11 - index), 1),
    );

    final Map<String, double> memberTotals = <String, double>{};
    final Map<String, int> memberPaidCounts = <String, int>{};
    final Map<String, double> trainerTotals = <String, double>{};
    final Map<String, int> trainerPaidCounts = <String, int>{};

    for (final m in months) {
      final key = _monthBucketKey(m.year, m.month);
      memberTotals[key] = 0.0;
      memberPaidCounts[key] = 0;
      trainerTotals[key] = 0.0;
      trainerPaidCounts[key] = 0;
    }

    // 1. Member collections from payments_box (and direct legacy members_box amounts if unlinked).
    final paymentsBox = _getOpenBoxIfPresent(HiveService.paymentsBoxName);
    final Set<String> recordedMemberIds = <String>{};
    bool hasUnlinkedPayment = false;

    if (paymentsBox != null) {
      for (final raw in paymentsBox.values) {
        if (raw is! Map) continue;
        final map = Map<dynamic, dynamic>.from(raw);
        final memberId = (map['memberId'] ?? '').toString().trim();
        if (memberId.isNotEmpty) {
          recordedMemberIds.add(memberId);
        } else {
          hasUnlinkedPayment = true;
        }
        final amount = _parseDouble(
          map['amount'] ?? map['amountPaid'] ?? map['paidAmount'],
        );
        final date = _parseDate(
          map['date'] ?? map['paymentDate'] ?? map['paidDate'] ?? map['createdAt'],
        );
        if (date != null && amount > 0) {
          final bucket = _monthBucketKey(date.year, date.month);
          if (memberTotals.containsKey(bucket)) {
            memberTotals[bucket] = (memberTotals[bucket] ?? 0.0) + amount;
            memberPaidCounts[bucket] = (memberPaidCounts[bucket] ?? 0) + 1;
          }
        }
      }
    }

    final membersBox = _getOpenBoxIfPresent(HiveService.membersBoxName);
    if (!hasUnlinkedPayment && membersBox != null) {
      for (final raw in membersBox.values) {
        if (raw is! Map) continue;
        final map = Map<dynamic, dynamic>.from(raw);
        final memberId = (map['id'] ?? '').toString().trim();
        if (memberId.isNotEmpty && recordedMemberIds.contains(memberId)) {
          continue;
        }
        final paid = _parseDouble(map['amountPaid']);
        final joinDate = _parseDate(map['joinDate'] ?? map['createdAt']);
        if (paid > 0 && joinDate != null) {
          final bucket = _monthBucketKey(joinDate.year, joinDate.month);
          if (memberTotals.containsKey(bucket)) {
            memberTotals[bucket] = (memberTotals[bucket] ?? 0.0) + paid;
            memberPaidCounts[bucket] = (memberPaidCounts[bucket] ?? 0) + 1;
          }
        }
      }
    }

    // 2. Trainer salaries paid from trainer_payments_box.
    final trainerPaymentsBox =
        _getOpenBoxIfPresent(HiveService.trainerPaymentsBoxName);
    if (trainerPaymentsBox != null) {
      for (final raw in trainerPaymentsBox.values) {
        if (raw is! Map) continue;
        final map = Map<dynamic, dynamic>.from(raw);
        final status = (map['status'] ?? '').toString().trim().toLowerCase();
        if (status != 'paid') continue;

        final amount = _parseDouble(map['amount']);
        if (amount <= 0) continue;

        final paidDate = _parseDate(map['paidAt']);
        final bucket = paidDate != null
            ? _monthBucketKey(paidDate.year, paidDate.month)
            : _normalizeMonthKeyBucket((map['monthKey'] ?? '').toString());
        if (bucket != null && trainerTotals.containsKey(bucket)) {
          trainerTotals[bucket] = (trainerTotals[bucket] ?? 0.0) + amount;
          trainerPaidCounts[bucket] = (trainerPaidCounts[bucket] ?? 0) + 1;
        }
      }
    }

    final buffer = StringBuffer();
    buffer.writeln(
      [
        'Month',
        'Member Collections (INR)',
        'Trainer Salaries Paid (INR)',
        'Net (INR)',
        'Paid Member Count',
        'Paid Trainer Count',
      ].map(_escapeCsvCell).join(','),
    );

    for (final m in months) {
      final bucket = _monthBucketKey(m.year, m.month);
      final memberSum = memberTotals[bucket] ?? 0.0;
      final trainerSum = trainerTotals[bucket] ?? 0.0;
      final net = memberSum - trainerSum;
      final mCount = memberPaidCounts[bucket] ?? 0;
      final tCount = trainerPaidCounts[bucket] ?? 0;

      buffer.writeln(
        [
          _formatMonthLabel(m),
          _formatCsvNumber(memberSum),
          _formatCsvNumber(trainerSum),
          _formatCsvNumber(net),
          mCount.toString(),
          tCount.toString(),
        ].map(_escapeCsvCell).join(','),
      );
    }

    return buffer.toString().trimRight();
  }

  // Native Android SAF vazhi user choose cheyyunna location-il text/JSON/CSV file save cheyyan.
  Future<BackupFileResult> saveTextFile({
    required String fileName,
    required String mimeType,
    required String content,
  }) async {
    if (!_isAndroid) {
      return const BackupFileResult(
        status: BackupFileStatus.unsupportedPlatform,
        message: 'File export is supported on Android devices via Storage Access Framework.',
      );
    }

    final args = <String, dynamic>{
      'fileName': fileName,
      'mimeType': mimeType,
      'content': content,
    };

    try {
      final dynamic raw = _invokerOverride != null
          ? await _invokerOverride('saveTextFile', args)
          : await _channel.invokeMethod<dynamic>('saveTextFile', args);
      final map = raw is Map ? raw : const <dynamic, dynamic>{};
      final rawStatus = (map['status'] ?? '').toString().trim().toLowerCase();
      final msg = (map['message'] ?? '').toString().trim();

      switch (rawStatus) {
        case 'saved':
          return BackupFileResult(
            status: BackupFileStatus.saved,
            message: msg.isNotEmpty ? msg : 'Exported $fileName',
            fileName: fileName,
          );
        case 'cancelled':
          return BackupFileResult(
            status: BackupFileStatus.cancelled,
            message: msg.isNotEmpty ? msg : 'Export cancelled.',
          );
        default:
          return BackupFileResult(
            status: BackupFileStatus.error,
            message: msg.isNotEmpty ? msg : 'Failed to save file.',
          );
      }
    } on MissingPluginException {
      return const BackupFileResult(
        status: BackupFileStatus.unsupportedPlatform,
        message: 'File export bridge is unavailable on this platform.',
      );
    } on PlatformException catch (e) {
      return BackupFileResult(
        status: BackupFileStatus.error,
        message: (e.message != null && e.message!.trim().isNotEmpty)
            ? e.message!.trim()
            : 'Unable to open Android file saver.',
      );
    } catch (_) {
      return const BackupFileResult(
        status: BackupFileStatus.error,
        message: 'Unexpected error during export.',
      );
    }
  }

  // Native Android SAF vazhi user select cheyyunna backup JSON file content pick cheyyan.
  Future<BackupFileResult> pickTextFile({
    String mimeType = 'application/json',
  }) async {
    if (!_isAndroid) {
      return const BackupFileResult(
        status: BackupFileStatus.unsupportedPlatform,
        message: 'File restore picker is supported on Android devices only.',
      );
    }

    final args = <String, dynamic>{'mimeType': mimeType};

    try {
      final dynamic raw = _invokerOverride != null
          ? await _invokerOverride('pickTextFile', args)
          : await _channel.invokeMethod<dynamic>('pickTextFile', args);
      final map = raw is Map ? raw : const <dynamic, dynamic>{};
      final rawStatus = (map['status'] ?? '').toString().trim().toLowerCase();
      final msg = (map['message'] ?? '').toString().trim();
      final content = (map['content'] ?? '').toString();
      final fileName = (map['fileName'] ?? '').toString().trim();

      switch (rawStatus) {
        case 'picked':
          return BackupFileResult(
            status: BackupFileStatus.picked,
            message: msg.isNotEmpty ? msg : 'Backup file selected.',
            content: content,
            fileName: fileName,
          );
        case 'cancelled':
          return BackupFileResult(
            status: BackupFileStatus.cancelled,
            message: msg.isNotEmpty ? msg : 'Backup restore cancelled.',
          );
        default:
          return BackupFileResult(
            status: BackupFileStatus.error,
            message: msg.isNotEmpty ? msg : 'Could not read backup file.',
          );
      }
    } on MissingPluginException {
      return const BackupFileResult(
        status: BackupFileStatus.unsupportedPlatform,
        message: 'File picker bridge is unavailable on this platform.',
      );
    } on PlatformException catch (e) {
      return BackupFileResult(
        status: BackupFileStatus.error,
        message: (e.message != null && e.message!.trim().isNotEmpty)
            ? e.message!.trim()
            : 'Unable to open Android file picker.',
      );
    } catch (_) {
      return const BackupFileResult(
        status: BackupFileStatus.error,
        message: 'Unexpected error while reading backup file.',
      );
    }
  }

  // Hive box entries string-keyed JSON-safe map aakki export cheyyan.
  Map<String, dynamic> _exportBoxMap(Box<dynamic> box) {
    final Map<String, dynamic> result = <String, dynamic>{};
    for (final entry in box.toMap().entries) {
      result[entry.key.toString()] = _toJsonSafe(entry.value);
    }
    return result;
  }

  // DateTime / dynamic Hive values safe aayi JSON-compatible structures aakki maattan.
  dynamic _toJsonSafe(dynamic value) {
    if (value == null || value is bool || value is num || value is String) {
      return value;
    }
    if (value is DateTime) {
      return value.toIso8601String();
    }
    if (value is Map) {
      final map = <String, dynamic>{};
      for (final entry in value.entries) {
        map[entry.key.toString()] = _toJsonSafe(entry.value);
      }
      return map;
    }
    if (value is Iterable) {
      return value.map(_toJsonSafe).toList();
    }
    return value.toString();
  }

  // Decoded JSON entry Hive-ilekku thirichu vekkan string-keyed maps/lists clean aakkan.
  dynamic _sanitizeRestoredValue(dynamic value) {
    if (value == null || value is bool || value is num || value is String) {
      return value;
    }
    if (value is Map) {
      final map = <String, dynamic>{};
      for (final entry in value.entries) {
        map[entry.key.toString()] = _sanitizeRestoredValue(entry.value);
      }
      return map;
    }
    if (value is List) {
      return value.map(_sanitizeRestoredValue).toList();
    }
    return value.toString();
  }

  // Year-month lookup key 'YYYY-MM' build cheyyan.
  static String _monthBucketKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  // SalaryPaymentModel monthKey ('2026_12' or '2026-12') bucket key aakkan.
  static String? _normalizeMonthKeyBucket(String raw) {
    final parts = raw.trim().replaceAll('_', '-').split('-');
    if (parts.length != 2) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null || m < 1 || m > 12) return null;
    return _monthBucketKey(y, m);
  }

  // CSV month label 'Dec 2026' build cheyyan.
  static String _formatMonthLabel(DateTime date) {
    const months = <String>[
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
    return '${months[date.month - 1]} ${date.year}';
  }

  // Clean integer/decimal number CSV string aakkan.
  static String _formatCsvNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  // RFC 4180 CSV cell quoting & escaping safely apply cheyyan.
  static String _escapeCsvCell(String cell) {
    final needsQuotes = cell.contains(',') ||
        cell.contains('"') ||
        cell.contains('\n') ||
        cell.contains('\r');
    if (!needsQuotes) return cell;
    return '"${cell.replaceAll('"', '""')}"';
  }

  // Dynamic numeric value double aayi parse cheyyan.
  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

  // Dynamic DateTime/ISO string parse cheyyan.
  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }
}
