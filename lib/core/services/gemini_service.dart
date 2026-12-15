import 'package:google_generative_ai/google_generative_ai.dart';

// App-ile AI features-nu vendiyulla Gemini model initialize cheyyanulla core service skeleton.
class GeminiService {
  // Instance create cheyyathe static helpers mathram use cheyyanulla private constructor.
  GeminiService._();

  // Build-time dart-define ('GEMINI_API_KEY') vazhi API key safe aayi read cheyyan.
  static const String apiKey = String.fromEnvironment('GEMINI_API_KEY');

  // Gemini API key set cheythittundo enn check cheyyanulla getter.
  static bool get isConfigured => apiKey.isNotEmpty;

  // Request cheyyunna model name, system instruction, generation config vechu GenerativeModel create cheyyan.
  static GenerativeModel createModel({
    String modelName = 'gemini-3.5-flash-lite',
    Content? systemInstruction,
    GenerationConfig? generationConfig,
  }) {
    return GenerativeModel(
      model: modelName,
      apiKey: apiKey,
      systemInstruction: systemInstruction,
      generationConfig: generationConfig,
    );
  }
}
