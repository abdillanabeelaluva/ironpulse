import 'package:url_launcher/url_launcher.dart';

// App-ile phone dialer (`tel:`) and external URI / WhatsApp launch logic centralize cheyyunna pure service.
class ContactLauncherService {
  // Instance create cheyyathe static helpers mathram use cheyyanulla private constructor.
  ContactLauncherService._();

  // Unit tests-il external URL launch mock cheyyanulla optional override.
  static Future<bool> Function(Uri uri)? launcherOverride;

  // Phone number-ile non-digits neekki leading 0 ozhivakki 10-digit Indian numbers-nu 91 cherthu normalized digits tharan.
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

  // Phone number clean cheythu safe aaya `tel:` URI undakkan (invalid / empty aanengil null).
  static Uri? buildPhoneCallUri(String rawPhone) {
    final trimmed = rawPhone.trim();
    if (trimmed.isEmpty) return null;

    final cleaned = trimmed.replaceAll(RegExp(r'[^\d+]'), '');
    final digitsOnly = cleaned.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length < 7) return null;

    // Leading '+' format preserve cheyyum, invalid mid-string '+' remove cheyyum.
    final normalizedPath = cleaned.startsWith('+')
        ? '+$digitsOnly'
        : digitsOnly;
    if (normalizedPath.isEmpty) return null;
    return Uri(scheme: 'tel', path: normalizedPath);
  }

  // Provided external URI (WhatsApp / dialer / web link) safely external app vazhi open cheyyan.
  static Future<bool> openExternalUri(Uri uri) async {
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

  // Raw phone number validate cheythu phone dialer open cheyyan.
  static Future<bool> openDialer(String rawPhone) async {
    final uri = buildPhoneCallUri(rawPhone);
    if (uri == null) return false;
    return openExternalUri(uri);
  }

  // Prepared WhatsApp URI external app vazhi open cheythu success/failure return cheyyan.
  static Future<bool> openWhatsApp(Uri uri) => openExternalUri(uri);
}
