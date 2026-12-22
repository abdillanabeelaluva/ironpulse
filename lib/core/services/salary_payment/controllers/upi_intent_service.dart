import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Native Android UPI app launch cheythathinte outcome represent cheyyunna enum.
enum UpiLaunchStatus {
  success,
  submitted,
  failure,
  cancelled,
  noUpiApp,
  unknown,
  unsupportedPlatform,
}

// External UPI app-il ninnu thirichu kittunna result details hold cheyyunna class.
class UpiLaunchResult {
  // UPI launch-inte status outcome.
  final UpiLaunchStatus status;

  // Parsed transaction ID.
  final String txnId;

  // Parsed bank approval reference / UTR number.
  final String approvalRef;

  // UPI app thirichu thanna raw string, undengil.
  final String rawResponse;

  // User-nu kaanikkanulla clean status message.
  final String message;

  // UpiLaunchResult instance create cheyyanulla constructor.
  const UpiLaunchResult({
    required this.status,
    this.txnId = '',
    this.approvalRef = '',
    this.rawResponse = '',
    required this.message,
  });

  // UPI app explicit SUCCESS report cheytho ennu check cheyyan.
  bool get isSuccess => status == UpiLaunchStatus.success;

  // Clear confirmation illathe thirichu vanna status aano (user manual confirm cheyyenda situation) ennu nokkan.
  bool get needsManualConfirmation =>
      status == UpiLaunchStatus.submitted ||
      status == UpiLaunchStatus.cancelled ||
      status == UpiLaunchStatus.unknown;
}

typedef UpiMethodInvoker = Future<dynamic> Function(
  String method,
  Map<String, dynamic> arguments,
);

// Native Android MethodChannel vazhi installed UPI apps chooser launch cheyyunna service.
class UpiIntentService {
  // MainActivity.kt-il register cheythittulla exact MethodChannel name.
  static const MethodChannel _channel = MethodChannel('com.ironpulse/upi_payment');

  final UpiMethodInvoker? _invokerOverride;
  final bool Function()? _isAndroidOverride;

  // Production-ilum unit test mocking-inum support cheyyunna constructor.
  const UpiIntentService({
    UpiMethodInvoker? invoker,
    bool Function()? isAndroidChecker,
  })  : _invokerOverride = invoker,
        _isAndroidOverride = isAndroidChecker;

  // Current platform Android (non-web) aano ennu safe aayi check cheyyan.
  bool get _isAndroid {
    final override = _isAndroidOverride;
    if (override != null) return override();
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  // Payee name-um note-um P2P UPI intent-inu safe aaya ASCII letters, digits, spaces mathram aakkan.
  static String sanitizeUpiText(
    String raw, {
    required String fallback,
    int maxLength = 40,
  }) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return fallback;
    if (cleaned.length <= maxLength) return cleaned;
    final clamped = cleaned.substring(0, maxLength).trimRight();
    return clamped.isEmpty ? fallback : clamped;
  }

  // Native channel call cheythu unsigned P2P UPI intent chooser open cheyyan.
  Future<UpiLaunchResult> launchUpiPayment({
    required String upiId,
    required String payeeName,
    required double amount,
    required String note,
  }) async {
    if (!_isAndroid) {
      return const UpiLaunchResult(
        status: UpiLaunchStatus.unsupportedPlatform,
        message:
            'UPI app launch is supported on Android devices only. You can register the payment manually below.',
      );
    }

    final safePayeeName = sanitizeUpiText(
      payeeName,
      fallback: 'Trainer',
      maxLength: 40,
    );
    final safeNote = sanitizeUpiText(
      note,
      fallback: 'Monthly Salary',
      maxLength: 50,
    );

    final args = <String, dynamic>{
      'upiId': upiId.trim(),
      'payeeName': safePayeeName,
      'amount': amount.toStringAsFixed(2),
      'note': safeNote,
    };

    try {
      final dynamic rawResult = _invokerOverride != null
          ? await _invokerOverride('launchUpiPayment', args)
          : await _channel.invokeMethod<dynamic>('launchUpiPayment', args);

      final Map<dynamic, dynamic> data =
          rawResult is Map ? rawResult : const <dynamic, dynamic>{};
      final rawStatus = (data['status'] ?? '').toString().trim().toLowerCase();
      final rawResponse = (data['rawResponse'] ?? '').toString().trim();
      final txnId = (data['txnId'] ?? '').toString().trim();
      final approvalRef =
          (data['approvalRefNo'] ?? data['approvalRef'] ?? '').toString().trim();

      switch (rawStatus) {
        case 'success':
          return UpiLaunchResult(
            status: UpiLaunchStatus.success,
            txnId: txnId,
            approvalRef: approvalRef,
            rawResponse: rawResponse,
            message: 'UPI app reported payment success.',
          );
        case 'submitted':
          return UpiLaunchResult(
            status: UpiLaunchStatus.submitted,
            txnId: txnId,
            approvalRef: approvalRef,
            rawResponse: rawResponse,
            message:
                'Payment is processing or submitted in the UPI app. If debited, confirm below to register as Paid.',
          );
        case 'failure':
          return UpiLaunchResult(
            status: UpiLaunchStatus.failure,
            txnId: txnId,
            approvalRef: approvalRef,
            rawResponse: rawResponse,
            message: 'UPI payment failed in the selected app. Status stays Pending.',
          );
        case 'no_upi_app':
          return const UpiLaunchResult(
            status: UpiLaunchStatus.noUpiApp,
            message:
                'No installed UPI app found on this device. You can register the payment manually below.',
          );
        case 'cancelled':
          return UpiLaunchResult(
            status: UpiLaunchStatus.cancelled,
            txnId: txnId,
            approvalRef: approvalRef,
            rawResponse: rawResponse,
            message:
                'Returned from UPI app without completion confirmation. If you paid already, confirm below to register as Paid.',
          );
        default:
          return UpiLaunchResult(
            status: UpiLaunchStatus.unknown,
            txnId: txnId,
            approvalRef: approvalRef,
            rawResponse: rawResponse,
            message:
                'Returned from UPI app. Confirm below if you completed the transfer to register it as Paid.',
          );
      }
    } on MissingPluginException {
      return const UpiLaunchResult(
        status: UpiLaunchStatus.unsupportedPlatform,
        message:
            'Native UPI bridge is unavailable on this platform. You can register the payment manually below.',
      );
    } on PlatformException catch (e) {
      return UpiLaunchResult(
        status: UpiLaunchStatus.unknown,
        message: (e.message != null && e.message!.trim().isNotEmpty)
            ? e.message!.trim()
            : 'Unable to open UPI payment app.',
      );
    } catch (_) {
      return const UpiLaunchResult(
        status: UpiLaunchStatus.unknown,
        message: 'Unexpected error while opening UPI payment app.',
      );
    }
  }
}
