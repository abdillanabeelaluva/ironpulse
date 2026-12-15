import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:ironpulse/core/services/gemini_service.dart';

// Anonymized fitness profile-um trainer suggestion-um vechu online Gemini AI diet plan generate cheyyunna service.
class AiDietService {
  // Gemini response-il targetSummary, breakfast, lunch, dinner string fields urappakkanulla JSON schema.
  static final Schema _dietResponseSchema = Schema.object(
    properties: {
      'targetSummary': Schema.string(),
      'breakfast': Schema.string(),
      'lunch': Schema.string(),
      'dinner': Schema.string(),
    },
    requiredProperties: ['targetSummary', 'breakfast', 'lunch', 'dinner'],
  );

  // Gemini-ne warm Indian gym coach pole samsaripikkanulla default system instruction.
  static final Content coachSystemInstruction = Content.system('''
Write as an experienced, warm Indian gym coach giving practical daily meal advice directly to a gym member—sound completely natural and human, like a real trainer texting a client, never robotic, academic, or AI-generated.
Avoid stiff phrases (like "It is recommended", "Consume", "Optimal intake", "AI-generated", "Based on your metrics"), markdown symbols (*, #, -), or bullet lists inside values. Write clean, flowing everyday sentences with realistic Indian gym foods (oats, boiled eggs/omelette, chapati, brown/white rice, dal, paneer, grilled chicken, soya chunks, curd, seasonal sabzi, salad).
Strictly exclude any listed allergies and tailor portions/protein focus to the member's goal, Personal Training status, and trainer suggestion/food preference.
Return ONLY valid JSON with the exact 4 English keys: "targetSummary", "breakfast", "lunch", "dinner".
Follow the "Preferred Output Language" strictly for ALL JSON values:
- If blank or "English", write in natural Indian English (for example: "targetSummary": "Around 2,100 kcal • 140g protein", "breakfast": "50g oats cooked with low-fat milk, 3 boiled egg whites, and 5 soaked almonds").
- If "Malayalam" or "മലയാളം", write every value strictly in natural, everyday Malayalam Unicode script (മലയാളം ലിപി) like a friendly Kerala gym trainer talking to a client—NEVER Romanized Manglish (for example: "targetSummary": "ദിവസം ഏകദേശം 1,900 കാലറിയും 110 ഗ്രാം പ്രോട്ടീനും ലക്ഷ്യമാക്കുക", "breakfast": "രണ്ട് മുട്ടയുടെ വെള്ളയും കുറച്ച് ഓട്സ് കഞ്ഞിയും കഴിക്കുക").
- If "Manglish", write natural conversational Manglish (Malayalam written in English letters).
- For any other language (such as "Tamil", "Hindi", "Arabic", etc.), write naturally in that language's native script.
''');

  // 2.5 models retire aayath kond live 3.x Flash models high-demand 503-il retry cheyyan list cheyyunnu.
  static const List<String> _modelCandidates = [
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
    'gemini-3.5-flash',
  ];

  // Member metrics, trainer suggestion, typed language enniva vechu online Gemini API vazhi diet JSON generate cheyyan.
  Future<Map<String, dynamic>> generateDietPlan({
    required String memberName,
    required double weight,
    required double height,
    double? bmi,
    String? fitnessGoal,
    String? allergies,
    required bool isPersonalTraining,
    String suggestion = '',
    String preferredLanguage = '',
  }) async {
    if (!GeminiService.isConfigured) {
      throw Exception('AI not configured');
    }

    final prompt = _buildMemberPrompt(
      memberName: memberName,
      weight: weight,
      height: height,
      bmi: bmi,
      fitnessGoal: fitnessGoal,
      allergies: allergies,
      isPersonalTraining: isPersonalTraining,
      suggestion: suggestion,
      preferredLanguage: preferredLanguage,
    );

    GenerateContentResponse? response;
    Object? lastError;

    for (var i = 0; i < _modelCandidates.length; i++) {
      final modelName = _modelCandidates[i];
      final hasNextModel = i < _modelCandidates.length - 1;
      try {
        final model = GeminiService.createModel(
          modelName: modelName,
          systemInstruction: coachSystemInstruction,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            responseSchema: _dietResponseSchema,
          ),
        );
        response = await model
            .generateContent([Content.text(prompt)])
            .timeout(const Duration(seconds: 20));
        lastError = null;
        break;
      } catch (e) {
        lastError = e;
        if (hasNextModel && _isTransientServerError(e)) {
          continue;
        }
        throw Exception(mapErrorMessage(e));
      }
    }

    if (lastError != null || response == null) {
      throw Exception(mapErrorMessage(lastError ?? 'Unknown error'));
    }

    final text = response.text?.trim() ?? '';
    if (text.isEmpty) {
      throw Exception('Could not generate diet plan. Please try again.');
    }

    try {
      final parsed = _parseDietJson(text);
      if (parsed == null) {
        throw Exception('Could not generate diet plan. Please try again.');
      }

      return <String, dynamic>{
        ...parsed,
        'generatedAt': DateTime.now().toIso8601String(),
      };
    } catch (_) {
      throw Exception('Could not generate diet plan. Please try again.');
    }
  }

  // Server 503 high-demand / UNAVAILABLE temporary error aanengil adutha model retry cheyyan check cheyyunnu.
  bool _isTransientServerError(Object error) {
    final lower = error.toString().toLowerCase();
    return lower.contains('503') ||
        lower.contains('unavailable') ||
        lower.contains('high demand');
  }

  // Raw exception / JSON dump UI-yil kanikkathe clean user-friendly error message aakki maattan.
  static String mapErrorMessage(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return 'No internet';
    }
    if (error is InvalidApiKey) {
      return 'AI key invalid or not configured.';
    }

    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (lower.contains('failed host lookup') ||
        lower.contains('socketexception') ||
        lower.contains('clientexception')) {
      return 'No internet';
    }
    if (lower.contains('503') ||
        lower.contains('unavailable') ||
        lower.contains('high demand')) {
      return 'Server is busy right now. Please try again in a few seconds.';
    }
    if (lower.contains('429') || lower.contains('quota')) {
      return 'AI limit reached. Please try again later.';
    }
    if (lower.contains('api_key') || lower.contains('403')) {
      return 'AI key invalid or not configured.';
    }
    return 'Could not generate diet plan. Please try again.';
  }

  // Default prompt-ilekk member details, trainer suggestion, preferred output language enniva append cheyyan.
  String _buildMemberPrompt({
    required String memberName,
    required double weight,
    required double height,
    double? bmi,
    String? fitnessGoal,
    String? allergies,
    required bool isPersonalTraining,
    String suggestion = '',
    String preferredLanguage = '',
  }) {
    final safeName = memberName.trim().isEmpty ? 'Member' : memberName.trim();
    final safeGoal = (fitnessGoal != null && fitnessGoal.trim().isNotEmpty)
        ? fitnessGoal.trim()
        : 'General Fitness';
    final safeAllergies = (allergies != null && allergies.trim().isNotEmpty)
        ? allergies.trim()
        : 'None reported';
    final bmiText = bmi != null ? bmi.toStringAsFixed(1) : 'Not available';
    final trainingType =
        isPersonalTraining ? 'Personal Training' : 'Regular gym training';
    final extraPreference = suggestion.trim().isEmpty
        ? 'No extra preference'
        : suggestion.trim();
    final outputLanguage = preferredLanguage.trim().isEmpty
        ? 'English'
        : preferredLanguage.trim();

    return '''
Write today's meals straight to $safeName.
Weight: ${weight > 0 ? '${weight.toStringAsFixed(1)} kg' : 'Not provided'}
Height: ${height > 0 ? '${height.toStringAsFixed(1)} cm' : 'Not provided'}
BMI: $bmiText
Fitness goal: $safeGoal
Allergies to leave out: $safeAllergies
Training: $trainingType
- Trainer Suggestion / Food Preference: $extraPreference
- Preferred Output Language: $outputLanguage
''';
  }

  // Gemini text-il ninnu diet JSON safely edukkan (markdown fence undengil athum kalayan).
  Map<String, dynamic>? _parseDietJson(String rawText) {
    String cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    final decoded = jsonDecode(cleaned);
    if (decoded is! Map) return null;

    final targetSummary = (decoded['targetSummary'] ?? '').toString().trim();
    final breakfast = (decoded['breakfast'] ?? '').toString().trim();
    final lunch = (decoded['lunch'] ?? '').toString().trim();
    final dinner = (decoded['dinner'] ?? '').toString().trim();

    if (targetSummary.isEmpty ||
        breakfast.isEmpty ||
        lunch.isEmpty ||
        dinner.isEmpty) {
      return null;
    }

    return <String, dynamic>{
      'targetSummary': targetSummary,
      'breakfast': breakfast,
      'lunch': lunch,
      'dinner': dinner,
    };
  }
}
