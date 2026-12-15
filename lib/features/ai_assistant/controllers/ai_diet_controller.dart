import 'package:flutter/foundation.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/features/ai_assistant/services/ai_diet_service.dart';

// Member-inte diet generation state, Hive save, WhatsApp direct-chat URI enniva manage cheyyunna controller.
class AiDietController extends ChangeNotifier {
  final AiDietService _dietService;

  bool isGenerating = false;
  String? errorMessage;
  bool _disposed = false;

  // Optional custom AiDietService injection support-ode controller initialize cheyyan.
  AiDietController({AiDietService? dietService})
      : _dietService = dietService ?? AiDietService();

  // Controller dispose cheythittillegil mathram UI listeners-ne notify cheyyan.
  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // Raw member map read cheythu trainer suggestion-um typed language-um ode online AI diet generate cheythu Hive-il save cheyyan.
  Future<void> generateAndSaveDiet(
    String memberId, {
    String suggestion = '',
    String preferredLanguage = '',
  }) async {
    if (isGenerating || _disposed) return;

    isGenerating = true;
    errorMessage = null;
    _safeNotify();

    try {
      final stored = HiveService.membersBox.get(memberId);
      if (stored is! Map) {
        errorMessage = 'Member record not found';
        return;
      }

      final rawName = stored['name']?.toString().trim() ?? '';
      final memberName = rawName.isEmpty ? 'Member' : rawName;
      final double weight = _toDouble(stored['weight']);
      final double height = _toDouble(stored['height']);
      final double? bmi = (weight > 0 && height > 0)
          ? weight / ((height / 100) * (height / 100))
          : null;
      final String? fitnessGoal = stored['fitnessGoal']?.toString();
      final String? allergies = stored['allergies']?.toString();
      final bool isPersonalTraining = stored['isPersonalTraining'] == true;
      final String savedSuggestion =
          (stored['dietSuggestion'] ?? '').toString().trim();
      final String effectiveSuggestion = suggestion.trim().isNotEmpty
          ? suggestion.trim()
          : savedSuggestion;
      final String savedLanguage =
          (stored['dietLanguage'] ?? '').toString().trim();
      final String effectiveLanguage = preferredLanguage.trim().isNotEmpty
          ? preferredLanguage.trim()
          : savedLanguage;

      final plan = await _dietService.generateDietPlan(
        memberName: memberName,
        weight: weight,
        height: height,
        bmi: bmi,
        fitnessGoal: fitnessGoal,
        allergies: allergies,
        isPersonalTraining: isPersonalTraining,
        suggestion: effectiveSuggestion,
        preferredLanguage: effectiveLanguage,
      );

      final latest = HiveService.membersBox.get(memberId);
      if (latest is! Map) {
        errorMessage = 'Member record not found';
        return;
      }

      final raw = Map<String, dynamic>.from(latest);
      raw['id'] ??= memberId;
      raw['dietSuggestion'] = effectiveSuggestion;
      raw['dietLanguage'] = effectiveLanguage;
      raw['dietPlan'] = plan;
      await HiveService.membersBox.put(memberId, raw);
    } catch (e) {
      final cleaned = e.toString().replaceFirst('Exception: ', '').trim();
      errorMessage = cleaned.isEmpty ? 'No internet' : cleaned;
    } finally {
      isGenerating = false;
      _safeNotify();
    }
  }

  // Diet message vechu direct member chat allenkil WhatsApp contact list URI WhatsappService vazhi undakkan.
  Uri buildWhatsAppUri({
    required String phone,
    required String memberName,
    required double weight,
    required String fitnessGoal,
    required Map<String, dynamic> dietPlan,
  }) {
    return WhatsappService.buildDietPlanUri(
      phone: phone,
      memberName: memberName,
      weight: weight,
      fitnessGoal: fitnessGoal,
      dietPlan: dietPlan,
    );
  }

  // Dynamic Hive field safely double aakki maattan.
  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? 0.0;
    return 0.0;
  }

  // Screen close aakumpol pending async updates-il notifyListeners crash ozhivakkan.
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
