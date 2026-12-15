import 'package:url_launcher/url_launcher.dart';

// App-ile ella WhatsApp phone normalization, message templates, URI building, launching ennivayum centralize cheyyunna service.
class WhatsappService {
  // Instance create cheyyathe static helpers mathram use cheyyanulla private constructor.
  WhatsappService._();

  // Phone number-ile non-digits neekki leading 0 ozhivakki 10-digit Indian numbers-nu 91 cherthu valid digits tharan.
  static String normalizeIndianPhone(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length == 10) {
      digits = '91$digits';
    }
    if (digits.length >= 10 && digits.length <= 15) {
      return digits;
    }
    return '';
  }

  // Valid phone undengil direct member chat URI allengil WhatsApp contact picker URI undakkan.
  static Uri buildChatOrPickerUri({
    required String phone,
    required String message,
  }) {
    final cleanPhone = normalizeIndianPhone(phone);
    final encoded = Uri.encodeComponent(message);
    if (cleanPhone.isNotEmpty) {
      return Uri.parse('https://wa.me/$cleanPhone?text=$encoded');
    }
    return Uri.parse('https://wa.me/?text=$encoded');
  }

  // Test environment-il external WhatsApp launch mock cheyyanulla optional override.
  static Future<bool> Function(Uri uri)? launcherOverride;

  // Generated WhatsApp URI external app vazhi open cheythu success/failure boolean return cheyyan.
  static Future<bool> openWhatsApp(Uri uri) async {
    final override = launcherOverride;
    if (override != null) {
      try {
        return await override(uri);
      } catch (_) {
        return false;
      }
    }
    try {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  // Puthiya member admission welcome & fee receipt WhatsApp URI undakkan.
  static Uri buildAdmissionReceiptUri({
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
    final safeName = _safeName(name);
    final basePlan = planName.trim().isEmpty ? 'Standard Plan' : planName.trim();
    final ptTag = isPersonalTraining &&
            !basePlan.toLowerCase().contains('personal training')
        ? '$basePlan (Personal Training)'
        : basePlan;

    final totalText = formatRupees(totalFee);
    final paidText = formatRupees(paidAmount);
    final pendingSafe = pendingAmount > 0 ? pendingAmount : 0.0;
    final pendingText = formatRupees(pendingSafe);

    final String statusText;
    if (pendingSafe <= 0) {
      statusText = '*PAID IN FULL*';
    } else if (paidAmount > 0) {
      statusText = '*PARTIAL PAYMENT*';
    } else {
      statusText = '*PAYMENT PENDING*';
    }

    final lines = <String>[
      '*IRON PULSE GYM — WELCOME & FEE RECEIPT*',
      '',
      'Hi *$safeName*, welcome to Iron Pulse Gym!',
      '',
      'Member ID: $memberId',
      'Plan: $ptTag',
    ];

    if (isPersonalTraining &&
        assignedTrainer != null &&
        assignedTrainer.trim().isNotEmpty) {
      lines.add('Trainer: ${assignedTrainer.trim()}');
    }

    lines.addAll([
      'Start Date: ${formatDate(joinDate)}',
      'Expiry Date: ${formatDate(expiryDate)}',
      '',
      'Payment Summary:',
      'Total Fee: $totalText',
      'Paid Amount: $paidText',
      'Pending Balance: $pendingText',
    ]);

    if (paymentMethod != null && paymentMethod.trim().isNotEmpty) {
      lines.add('Payment Mode: ${paymentMethod.trim()}');
    }

    lines.add('Status: $statusText');
    lines.add('');
    lines.add(
      pendingSafe > 0
          ? 'Please clear the pending balance of $pendingText at the desk.'
          : 'You are all set—let\'s stay consistent and crush your fitness goals!',
    );

    return buildChatOrPickerUri(phone: phone, message: lines.join('\n'));
  }

  // Personalized gym diet plan warm coach-style WhatsApp share URI undakkan.
  static Uri buildDietPlanUri({
    required String phone,
    required String memberName,
    double weight = 0,
    String fitnessGoal = '',
    required Map<String, dynamic> dietPlan,
  }) {
    final safeName = _safeName(memberName);
    final goal = fitnessGoal.trim().isEmpty ? 'fitness' : fitnessGoal.trim();
    final targetSummary =
        (dietPlan['targetSummary'] ?? 'Your daily meal focus').toString();
    final breakfast = (dietPlan['breakfast'] ?? 'Not set yet').toString();
    final lunch = (dietPlan['lunch'] ?? 'Not set yet').toString();
    final dinner = (dietPlan['dinner'] ?? 'Not set yet').toString();
    final weightLine = weight > 0
        ? ' You are at ${_formatWeight(weight)} right now, so keep the portions practical.'
        : '';

    final message = '''
Hi $safeName, here is your updated $goal diet plan.$weightLine Follow this through the day and leave out anything that does not suit you.

Target: $targetSummary
Breakfast: $breakfast
Lunch: $lunch
Dinner: $dinner
'''.trim();

    return buildChatOrPickerUri(phone: phone, message: message);
  }

  // Pending balance fee ullavarkku payment reminder WhatsApp URI undakkan.
  static Uri buildPendingFeeReminderUri({
    required String name,
    required String phone,
    required double totalFee,
    required double paidAmount,
    required double pendingBalance,
    DateTime? expiryDate,
    String gymName = 'IRON PULSE GYM',
  }) {
    final safeName = _safeName(name);
    final safeGym = _safeGymName(gymName);
    final pendingSafe = pendingBalance > 0 ? pendingBalance : 0.0;
    final pendingText = formatRupees(pendingSafe);

    final lines = <String>[
      '*$safeGym — PAYMENT REMINDER*',
      '',
      'Hi *$safeName*,',
      'Friendly reminder regarding your gym fee balance.',
      '',
      'Total Fee: ${formatRupees(totalFee)}',
      'Paid Amount: ${formatRupees(paidAmount)}',
      'Pending Balance: $pendingText',
    ];

    if (expiryDate != null) {
      lines.add('Expiry Date: ${formatDate(expiryDate)}');
    }

    lines.addAll([
      '',
      'Please clear the pending balance of $pendingText at the gym desk at your earliest convenience.',
    ]);

    return buildChatOrPickerUri(phone: phone, message: lines.join('\n'));
  }

  // 3 divasathinullil plan expire aakunnath ariyikkanulla WhatsApp reminder URI undakkan.
  static Uri buildExpiringSoonReminderUri({
    required String name,
    required String phone,
    required int daysLeft,
    DateTime? expiryDate,
    double pendingBalance = 0,
    String planName = '',
    String gymName = 'IRON PULSE GYM',
  }) {
    final safeName = _safeName(name);
    final safeGym = _safeGymName(gymName);
    final safeDays = daysLeft < 0 ? 0 : daysLeft;
    final whenText = safeDays == 0
        ? 'expires today'
        : (safeDays == 1
            ? 'expires tomorrow'
            : 'expires in $safeDays days');

    final lines = <String>[
      '*$safeGym — PLAN EXPIRY REMINDER*',
      '',
      'Hi *$safeName*,',
      'Your gym membership $whenText.',
    ];

    if (planName.trim().isNotEmpty) {
      lines.add('Plan: ${planName.trim()}');
    }
    if (expiryDate != null) {
      lines.add('Expiry Date: ${formatDate(expiryDate)}');
    }
    if (pendingBalance > 0) {
      lines.add('Pending Balance: ${formatRupees(pendingBalance)}');
    }

    lines.addAll([
      '',
      'Renew your plan at the gym desk to keep your workouts uninterrupted!',
    ]);

    return buildChatOrPickerUri(phone: phone, message: lines.join('\n'));
  }

  // Plan already expire aaya member-nu renewal WhatsApp reminder URI undakkan.
  static Uri buildExpiredReminderUri({
    required String name,
    required String phone,
    DateTime? expiryDate,
    required int overdueDays,
    double pendingBalance = 0,
    String planName = '',
    String gymName = 'IRON PULSE GYM',
  }) {
    final safeName = _safeName(name);
    final safeGym = _safeGymName(gymName);
    final safeOverdue = overdueDays < 1 ? 1 : overdueDays;
    final agoText = safeOverdue == 1 ? '1 day ago' : '$safeOverdue days ago';

    final lines = <String>[
      '*$safeGym — MEMBERSHIP EXPIRY REMINDER*',
      '',
      'Hi *$safeName*,',
      'Your gym membership expired $agoText.',
    ];

    if (planName.trim().isNotEmpty) {
      lines.add('Plan: ${planName.trim()}');
    }
    if (expiryDate != null) {
      lines.add('Expiry Date: ${formatDate(expiryDate)}');
    }
    if (pendingBalance > 0) {
      lines.add('Pending Balance: ${formatRupees(pendingBalance)}');
    }

    lines.addAll([
      '',
      'We miss seeing you at the gym! Renew your membership at the desk to jump back in.',
    ]);

    return buildChatOrPickerUri(phone: phone, message: lines.join('\n'));
  }

  // Member name blank aanengil safe fallback tharan.
  static String _safeName(String name) =>
      name.trim().isEmpty ? 'Member' : name.trim();

  // Gym name blank aanengil default IRON PULSE GYM uppercase-il tharan.
  static String _safeGymName(String gymName) =>
      gymName.trim().isEmpty ? 'IRON PULSE GYM' : gymName.trim().toUpperCase();

  // Date DD MMM YYYY format-il string aakkan.
  static String formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  // Whole rupee amount Indian comma format-ode string aakkan.
  static String formatRupees(double amount) {
    final rounded = amount < 0 ? 0 : amount.round();
    final digits = rounded.toString();
    if (digits.length <= 3) return '₹$digits';

    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '₹$formattedRest,$lastThree';
  }

  // Weight value short trainer-style text aayi format cheyyan.
  static String _formatWeight(double weight) {
    if (weight == weight.roundToDouble()) {
      return '${weight.toInt()} kg';
    }
    return '${weight.toStringAsFixed(1)} kg';
  }
}
