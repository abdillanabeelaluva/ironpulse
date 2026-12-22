import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/ai_assistant/controllers/ai_diet_controller.dart';

// MemberDetailScreen-il AI Diet Assistant card UI render cheyyunna pure presentation widget.
class AiDietCard extends StatefulWidget {
  final AiDietController controller;
  final String? memberId;
  final String memberName;
  final String memberPhone;
  final double memberWeight;
  final String fitnessGoal;
  final String subtitleText;
  final String initialSuggestion;
  final String initialLanguage;
  final Map<String, dynamic>? dietPlan;

  // AiDietCard initialize cheyyanulla constructor.
  const AiDietCard({
    super.key,
    required this.controller,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.memberWeight,
    required this.fitnessGoal,
    required this.subtitleText,
    this.initialSuggestion = '',
    this.initialLanguage = '',
    required this.dietPlan,
  });

  // AiDietCard-inu suggestion input controller manage cheyyan state object create cheyyan.
  @override
  State<AiDietCard> createState() => _AiDietCardState();
}

// Text controllers-um AI shimmer AnimationController-um manage cheyyunna AiDietCard state class.
class _AiDietCardState extends State<AiDietCard>
    with SingleTickerProviderStateMixin {
  static const Color _cardDark = Color(0xFF1C1C22);
  static const Color _innerDark = Color(0xFF141418);
  static const Color _generatingBaseDark = Color(0xFF2A1A10);
  static const Color _gradientEndOrange = Color(0xFFFF8C24);

  late final TextEditingController _suggestionController;
  late final TextEditingController _languageController;
  late final AnimationController _shimmerController;

  // Screen open aakumpol text controllers-um AI shimmer AnimationController-um orikkal mathram initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _suggestionController = TextEditingController(
      text: widget.initialSuggestion,
    );
    _languageController = TextEditingController(
      text: widget.initialLanguage,
    );
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    widget.controller.addListener(_syncGeneratingAnimation);
    _syncGeneratingAnimation();
  }

  // Member allenkil controller maariyalum saved inputs-um shimmer animation state-um sync cheyyan.
  @override
  void didUpdateWidget(covariant AiDietCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_syncGeneratingAnimation);
      widget.controller.addListener(_syncGeneratingAnimation);
      _syncGeneratingAnimation();
    }
    if (widget.memberId != oldWidget.memberId) {
      _suggestionController.text = widget.initialSuggestion;
      _languageController.text = widget.initialLanguage;
    } else {
      if (widget.initialSuggestion != oldWidget.initialSuggestion &&
          _suggestionController.text.trim().isEmpty &&
          widget.initialSuggestion.isNotEmpty) {
        _suggestionController.text = widget.initialSuggestion;
      }
      if (widget.initialLanguage != oldWidget.initialLanguage &&
          _languageController.text.trim().isEmpty &&
          widget.initialLanguage.isNotEmpty) {
        _languageController.text = widget.initialLanguage;
      }
    }
  }

  // Generating state true aakumpol shimmer repeat cheyyanum false aakumpol stop/reset cheyyanum.
  void _syncGeneratingAnimation() {
    if (!mounted) return;
    if (widget.controller.isGenerating) {
      if (!_shimmerController.isAnimating) {
        _shimmerController.repeat();
      }
    } else if (_shimmerController.isAnimating ||
        _shimmerController.value != 0.0) {
      _shimmerController.stop();
      _shimmerController.reset();
    }
  }

  // Card unmount aakumpol listeners-um controllers-um shimmer ticker-um clean aayi dispose cheyyan.
  @override
  void dispose() {
    widget.controller.removeListener(_syncGeneratingAnimation);
    _suggestionController.dispose();
    _languageController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  // Generate button tap cheyyumpol trainer suggestion-um preferred language-um pass cheythu AI diet trigger cheyyan.
  Future<void> _handleGenerate() async {
    final id = widget.memberId;
    if (id == null || id.trim().isEmpty) {
      _showSnack('Open an existing member to generate a diet plan');
      return;
    }

    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);

    await widget.controller.generateAndSaveDiet(
      id,
      suggestion: _suggestionController.text.trim(),
      preferredLanguage: _languageController.text.trim(),
    );
    if (!mounted) return;

    if (widget.controller.errorMessage == null) {
      _showSnackWithMessenger(
        messenger,
        'AI diet plan generated and saved',
      );
    }
  }

  // Share button tap cheyyumpol generated diet WhatsApp URI open cheyyan.
  Future<void> _handleShareWhatsApp() async {
    final plan = widget.dietPlan;
    if (plan == null) {
      _showSnack('Generate a diet plan first');
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final uri = widget.controller.buildWhatsAppUri(
      phone: widget.memberPhone,
      memberName: widget.memberName,
      weight: widget.memberWeight,
      fitnessGoal: widget.fitnessGoal,
      dietPlan: plan,
    );

    final opened = await WhatsappService.openWhatsApp(uri);
    if (!mounted) return;
    if (!opened) {
      _showSnackWithMessenger(
        messenger,
        'Could not open WhatsApp',
        isError: true,
      );
    }
  }

  // Feedback message current mounted ScaffoldMessenger vazhi kaanikkan.
  void _showSnack(String text, {bool isError = false}) {
    _showSnackWithMessenger(
      ScaffoldMessenger.of(context),
      text,
      isError: isError,
    );
  }

  // Pre-captured ScaffoldMessenger vazhi safe aayi SnackBar kaanikkan.
  void _showSnackWithMessenger(
    ScaffoldMessengerState messenger,
    String text, {
    bool isError = false,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.errorRed : _cardDark,
          content: AppText(text),
        ),
      );
  }

  // Preferred Language, AI Suggestion ennivaykku ore dark input field build cheyyan.
  Widget _buildOptionalInput({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          label,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            return TextField(
              controller: controller,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
                filled: true,
                fillColor: _innerDark,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                suffixIcon: value.text.isNotEmpty
                    ? IconButton(
                        onPressed: controller.clear,
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 1.4,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  // Idle gradient CTA button allengil shimmer glow loading button render cheyyan.
  Widget _buildGenerateButton(bool isGenerating) {
    final primaryAccent = Theme.of(context).colorScheme.primary;
    final seasonColors = context.seasonColors;
    final gradientEnd = seasonColors.isFestive
        ? (Color.lerp(primaryAccent, seasonColors.secondaryAccent, 0.45) ??
            primaryAccent)
        : _gradientEndOrange;

    if (!isGenerating) {
      return Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              primaryAccent,
              gradientEnd,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: primaryAccent.withValues(alpha: 0.30),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _handleGenerate,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 20,
                    color: Colors.white,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: AppText(
                      'Generate AI Diet Plan',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Generating animation ticks ancestor scroll layers-ne dirty aakkathirikkan RepaintBoundary.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _shimmerController,
        builder: (context, _) {
          final t = _shimmerController.value;
          final pulse = 0.5 * (1.0 + math.sin(t * 2.0 * math.pi));
          final borderAlpha = 0.45 + (0.50 * pulse);
          final sweepCenter = -1.6 + (3.2 * t);
          final iconScale = 0.92 + (0.14 * pulse);
          final iconAngle = 0.18 * math.sin(t * 2.0 * math.pi);

          return AbsorbPointer(
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                color: _generatingBaseDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: primaryAccent.withValues(alpha: borderAlpha),
                  width: 1.3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: primaryAccent.withValues(
                      alpha: 0.14 + (0.16 * pulse),
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(sweepCenter - 0.75, -0.25),
                            end: Alignment(sweepCenter + 0.75, 0.25),
                            colors: [
                              Colors.transparent,
                              primaryAccent.withValues(alpha: 0.26),
                              gradientEnd.withValues(alpha: 0.14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Transform.rotate(
                            angle: iconAngle,
                            child: Transform.scale(
                              scale: iconScale,
                              child: const Icon(
                                Icons.auto_awesome,
                                size: 20,
                                color: _gradientEndOrange,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Flexible(
                            child: AppText(
                              'Crafting diet plan...',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _PulseDot(phase: t),
                          const SizedBox(width: 4),
                          _PulseDot(phase: (t + 0.3) % 1.0),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Controller state listen cheythu AI Diet Assistant card layout build cheyyan.
  @override
  Widget build(BuildContext context) {
    final plan = widget.dietPlan;
    final bool hasPlan = plan != null;
    final String badgeLabel = hasPlan ? 'AI Plan' : 'Ready';
    final Color badgeColor = hasPlan
        ? Theme.of(context).colorScheme.primary
        : AppColors.textSecondary;

    final String targetSummary =
        (plan?['targetSummary'] ?? '').toString().trim().isNotEmpty
            ? plan!['targetSummary'].toString()
            : 'Target kcal & protein will appear after generation';
    final String breakfast =
        (plan?['breakfast'] ?? '').toString().trim().isNotEmpty
            ? plan!['breakfast'].toString()
            : 'Not generated yet';
    final String lunch =
        (plan?['lunch'] ?? '').toString().trim().isNotEmpty
            ? plan!['lunch'].toString()
            : 'Not generated yet';
    final String dinner =
        (plan?['dinner'] ?? '').toString().trim().isNotEmpty
            ? plan!['dinner'].toString()
            : 'Not generated yet';

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final errorText = widget.controller.errorMessage;

        return AppCard(
          color: _cardDark,
          borderRadius: 16,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: AppText(
                      'AI Diet Assistant',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      maxLines: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppCard(
                    borderRadius: 8,
                    color: badgeColor.withValues(alpha: 0.14),
                    borderColor: badgeColor.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    child: AppText(
                      badgeLabel,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: badgeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              AppText(
                widget.subtitleText,
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 12),
              _buildOptionalInput(
                label: 'Preferred Language (Optional)',
                hint: 'e.g. Malayalam, English, Manglish, Tamil...',
                controller: _languageController,
              ),
              const SizedBox(height: 10),
              _buildOptionalInput(
                label: 'AI Suggestion (Optional)',
                hint: 'e.g. Indian food, Non-veg, Pure veg, Vegan...',
                controller: _suggestionController,
              ),
              const SizedBox(height: 12),
              _buildGenerateButton(widget.controller.isGenerating),
              if (errorText != null && errorText.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                AppCard(
                  color: AppColors.errorRed.withValues(alpha: 0.12),
                  borderColor: AppColors.errorRed.withValues(alpha: 0.45),
                  borderRadius: 10,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 16,
                        color: AppColors.errorRed,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppText(
                          errorText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.errorRed,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              AppCard(
                color: _innerDark,
                borderColor: AppColors.border,
                borderRadius: 12,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Meal plan preview',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      targetSummary,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _MealSlotRow(
                      mealLabel: 'Breakfast',
                      valueText: breakfast,
                    ),
                    const Divider(
                      color: AppColors.border,
                      height: 20,
                      thickness: 1,
                    ),
                    _MealSlotRow(
                      mealLabel: 'Lunch',
                      valueText: lunch,
                    ),
                    const Divider(
                      color: AppColors.border,
                      height: 20,
                      thickness: 1,
                    ),
                    _MealSlotRow(
                      mealLabel: 'Dinner',
                      valueText: dinner,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const AppText(
                'Confirm allergies and review portions before use.',
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 10),
              AppCard(
                width: double.infinity,
                height: 46,
                color: _innerDark,
                borderColor: AppColors.border,
                borderRadius: 12,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onTap: _handleShareWhatsApp,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 18,
                      color: AppColors.successGreen,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: AppText(
                        'Share Diet on WhatsApp',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Meal plan preview card-ile Breakfast, Lunch, Dinner row kaanikkanulla stateless widget.
class _MealSlotRow extends StatelessWidget {
  final String mealLabel;
  final String valueText;

  const _MealSlotRow({
    required this.mealLabel,
    required this.valueText,
  });

  // Breakfast, Lunch, Dinner preview slot row build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          mealLabel,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 3),
        Text(
          valueText,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

// Loading shimmer button-il subtle aayi pulse cheyyunna orange indicator dot widget.
class _PulseDot extends StatelessWidget {
  final double phase;

  // Pulse phase value pass cheythu dot create cheyyan.
  const _PulseDot({required this.phase});

  // Animated phase anusarichu pulsing orange circle render cheyyan.
  @override
  Widget build(BuildContext context) {
    final intensity = 0.5 * (1.0 + math.sin(phase * 2.0 * math.pi));
    final size = 4.5 + (2.0 * intensity);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context)
            .colorScheme
            .primary
            .withValues(alpha: 0.45 + 0.55 * intensity),
      ),
    );
  }
}
