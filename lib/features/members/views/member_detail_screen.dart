import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/ai_assistant/controllers/ai_diet_controller.dart';
import 'package:ironpulse/features/ai_assistant/views/widgets/ai_diet_card.dart';
import 'package:ironpulse/features/members/controllers/member_detail_controller.dart';

class MemberDetailScreen extends StatefulWidget {
  final String? memberId;
  final AiDietController? dietController;

  // MemberDetailScreen initialize cheyyanulla constructor.
  const MemberDetailScreen({
    super.key,
    this.memberId,
    this.dietController,
  });

  // MemberDetailScreen-inu controller lifecycle manage cheyyunna state object create cheyyan.
  @override
  State<MemberDetailScreen> createState() => _MemberDetailScreenState();
}

class _MemberDetailScreenState extends State<MemberDetailScreen> {
  static const Color _bgDark = Color(0xFF121215);
  static const Color _cardDark = Color(0xFF1C1C22);
  static const Color _innerDark = Color(0xFF141418);
  static const Color _circleDark = Color(0xFF23232A);
  static const Color _removeRed = Color(0xFFF04438);

  late final MemberDetailController _controller;
  late final AiDietController _dietController;
  late final bool _ownsDietController;

  // Screen open aakumpol MemberDetailController-um AiDietController-um initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = MemberDetailController(widget.memberId);
    _ownsDietController = widget.dietController == null;
    _dietController = widget.dietController ?? AiDietController();
  }

  // Screen close aakumpol controllers clean aayi dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    if (_ownsDietController) {
      _dietController.dispose();
    }
    super.dispose();
  }

  // Controller BMI category enum UI color aakki map cheyyan.
  Color _bmiColor(BmiCategory category) {
    switch (category) {
      case BmiCategory.uncalculated:
      case BmiCategory.normal:
        return AppColors.successGreen;
      case BmiCategory.underweight:
      case BmiCategory.overweight:
        return AppColors.primaryOrange;
      case BmiCategory.obese:
        return AppColors.errorRed;
    }
  }

  // Controller membership status enum UI badge color aakki map cheyyan.
  Color _statusColor(MemberDetailStatus status) {
    switch (status) {
      case MemberDetailStatus.active:
        return AppColors.successGreen;
      case MemberDetailStatus.expiring:
        return AppColors.primaryOrange;
      case MemberDetailStatus.expired:
      case MemberDetailStatus.removed:
        return AppColors.errorRed;
    }
  }

  // Feedback message SnackBar vazhi kaanikkan.
  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? AppColors.errorRed : _cardDark,
          content: AppText(message),
        ),
      );
  }

  // Edit button tap cheyyumpol Add/Edit Member screen-ilekk memberId pass cheyyan.
  void _handleEditMember() {
    if (!_controller.hasMember || widget.memberId == null) {
      _showSnack('Member record not found', isError: true);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.addMember,
      arguments: widget.memberId,
    );
  }

  // Expiry/dues WhatsApp reminder button tap cheyyumpol WhatsappService vazhi chat open cheyyan.
  Future<void> _handleReminderWhatsAppTap() async {
    final uri = _controller.buildReminderWhatsAppUri();
    if (uri == null) return;

    final opened = await WhatsappService.openWhatsApp(uri);
    if (!mounted) return;
    if (!opened) {
      _showSnack('Could not open WhatsApp', isError: true);
    }
  }

  // Weight & Height update cheyyanulla dark input dialog kaanikkan.
  Future<void> _showUpdateHealthDialog() async {
    if (!_controller.hasMember) {
      _showSnack('Member record not found', isError: true);
      return;
    }

    final result = await showDialog<({double weight, double height})>(
      context: context,
      builder: (_) => _HealthUpdateDialog(
        bgDark: _bgDark,
        cardDark: _cardDark,
        initialWeight: _controller.weightInputValue,
        initialHeight: _controller.heightInputValue,
      ),
    );
    if (result == null || !mounted) return;

    final error = await _controller.updateWeightAndHeight(
      result.weight,
      result.height,
    );
    if (!mounted) return;
    if (error != null) {
      _showSnack(error, isError: true);
      return;
    }
    _showSnack('Weight & BMI updated');
  }

  // Transformation & Diet Note edit cheyyanulla dark input dialog kaanikkan.
  Future<void> _showUpdateNoteDialog() async {
    if (!_controller.hasMember) {
      _showSnack('Member record not found', isError: true);
      return;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (_) => _NoteUpdateDialog(
        bgDark: _bgDark,
        cardDark: _cardDark,
        initialNote: _controller.rawTransformationNoteInput,
      ),
    );
    if (result == null || !mounted) return;

    await _controller.updateTransformationNote(result);
    if (!mounted) return;
    _showSnack('Note updated');
  }

  // Member remove cheyyunnathinu munp red-accented confirmation dialog kaanichu soft-delete cheyyan.
  Future<void> _showRemoveConfirmDialog() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Remove Member?',
      message:
          'Move ${_controller.displayName} to Removed Members? You can restore their profile later or delete it permanently.',
      confirmText: 'Confirm Remove',
      cancelText: 'Cancel',
      confirmColor: _removeRed,
      backgroundColor: _cardDark,
    );
    if (!confirmed || !mounted) return;

    await _controller.softDeleteMember();
    if (!mounted) return;

    _showSnack('${_controller.displayName} moved to Removed Members');
    Navigator.pop(context);
  }

  // Controller data listen cheythu live Member Profile UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final statusColor = _statusColor(_controller.detailStatus);
            final bmiColor = _bmiColor(_controller.bmiCategory);
            final deltaState = _controller.isWeightLossOrStable;
            final Color deltaColor = deltaState == null
                ? AppColors.successGreen
                : (deltaState
                    ? AppColors.successGreen
                    : AppColors.primaryOrange);

            final reminderUri = _controller.buildReminderWhatsAppUri();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: _ProfileTopBar(
                    circleColor: _circleDark,
                    subtitle: _controller.headerSubtitle,
                    onBackTap: () => Navigator.pop(context),
                    onEditTap: _handleEditMember,
                    onWhatsAppTap:
                        reminderUri != null ? _handleReminderWhatsAppTap : null,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileHeroCard(
                          cardColor: _cardDark,
                          circleColor: _circleDark,
                          photoPath: _controller.heroPhotoPath,
                          name: _controller.displayName,
                          phone: _controller.displayPhone,
                          statusText: _controller.statusPillText,
                          statusColor: statusColor,
                        ),
                        const SizedBox(height: 12),
                        _TrainerAssignmentCard(
                          cardColor: _cardDark,
                          trainerName: _controller.assignedTrainerDisplay,
                          shiftText: _controller.trainerShiftText,
                        ),
                        const SizedBox(height: 12),
                        _HealthProfileCard(
                          cardColor: _cardDark,
                          startWeightText: _controller.startWeightText,
                          weightDeltaText: _controller.weightDeltaText,
                          deltaColor: deltaColor,
                          currentWeightText: _controller.currentWeightText,
                          heightText: _controller.heightText,
                          bmiText: _controller.bmiDisplayText,
                          bmiColor: bmiColor,
                          fitnessGoalText: _controller.fitnessGoalText,
                          bloodGroupText: _controller.bloodGroupText,
                          allergiesText: _controller.allergiesText,
                          injuryHistoryText: _controller.injuryHistoryText,
                          onUpdateTap: _showUpdateHealthDialog,
                        ),
                        const SizedBox(height: 12),
                        AiDietCard(
                          controller: _dietController,
                          memberId: widget.memberId,
                          memberName: _controller.displayName,
                          memberPhone: _controller.displayPhone,
                          memberWeight: _controller.currentWeight ?? 0,
                          fitnessGoal: _controller.aiFitnessGoal,
                          subtitleText: _controller.aiDietSubtitle,
                          initialSuggestion: _controller.dietSuggestion,
                          initialLanguage: _controller.dietLanguage,
                          dietPlan: _controller.dietPlan,
                        ),
                        const SizedBox(height: 12),
                        _PaymentHistoryCard(
                          cardColor: _cardDark,
                          innerDark: _innerDark,
                          countText: _controller.paymentCountText,
                          entries: _controller.paymentEntries,
                        ),
                        const SizedBox(height: 12),
                        _TransformationNoteCard(
                          cardColor: _cardDark,
                          innerDark: _innerDark,
                          beforePhotoPath: _controller.beforePhotoPath,
                          afterPhotoPath: _controller.afterPhotoPath,
                          beforeCaption: _controller.beforeWeightCaption,
                          afterCaption: _controller.afterWeightCaption,
                          noteText: _controller.transformationNote,
                          onNoteTap: _showUpdateNoteDialog,
                        ),
                        const SizedBox(height: 18),
                        AppButton(
                          text: 'Manually Remove Member',
                          icon: Icons.person_remove_outlined,
                          color: _removeRed,
                          textColor: Colors.white,
                          iconColor: Colors.white,
                          borderRadius: 24,
                          height: 48,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          onPressed: _showRemoveConfirmDialog,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileTopBar extends StatelessWidget {
  final Color circleColor;
  final String subtitle;
  final VoidCallback onBackTap;
  final VoidCallback onEditTap;
  final VoidCallback? onWhatsAppTap;

  const _ProfileTopBar({
    required this.circleColor,
    required this.subtitle,
    required this.onBackTap,
    required this.onEditTap,
    this.onWhatsAppTap,
  });

  // Back button, Member Profile title/ID subtitle, optional WhatsApp reminder, orange edit button build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppCard(
          width: 38,
          height: 38,
          borderRadius: 19,
          color: circleColor,
          padding: EdgeInsets.zero,
          onTap: onBackTap,
          child: const Center(
            child: Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppText(
                'Member Profile',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                maxLines: 1,
              ),
              const SizedBox(height: 2),
              AppText(
                subtitle,
                fontSize: 11,
                color: AppColors.textSecondary,
                maxLines: 1,
              ),
            ],
          ),
        ),
        if (onWhatsAppTap != null) ...[
          const SizedBox(width: 8),
          AppCard(
            width: 38,
            height: 38,
            borderRadius: 19,
            color: AppColors.successGreen.withValues(alpha: 0.12),
            borderColor: AppColors.successGreen.withValues(alpha: 0.35),
            padding: EdgeInsets.zero,
            onTap: onWhatsAppTap,
            child: const Center(
              child: Icon(
                Icons.chat_bubble_outline,
                color: AppColors.successGreen,
                size: 18,
              ),
            ),
          ),
        ],
        const SizedBox(width: 10),
        AppCard(
          width: 38,
          height: 38,
          borderRadius: 19,
          color: circleColor,
          padding: EdgeInsets.zero,
          onTap: onEditTap,
          child: Center(
            child: Icon(
              Icons.edit_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 18,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  final Color cardColor;
  final Color circleColor;
  final String? photoPath;
  final String name;
  final String phone;
  final String statusText;
  final Color statusColor;

  const _ProfileHeroCard({
    required this.cardColor,
    required this.circleColor,
    required this.photoPath,
    required this.name,
    required this.phone,
    required this.statusText,
    required this.statusColor,
  });

  // Centered avatar, Member Name, phone number, membership status pill build cheyyan.
  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && photoPath!.trim().isNotEmpty;

    return AppCard(
      color: cardColor,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 1.6,
              ),
              image: hasPhoto
                  ? DecorationImage(
                      image: ResizeImage.resizeIfNeeded(
                        228,
                        null,
                        FileImage(File(photoPath!)),
                      ),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: hasPhoto
                ? null
                : const Center(
                    child: Icon(
                      Icons.person_outline,
                      color: AppColors.textSecondary,
                      size: 32,
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          AppText(
            name,
            fontSize: 18.5,
            fontWeight: FontWeight.w700,
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
          const SizedBox(height: 4),
          AppText(
            phone,
            fontSize: 13,
            color: AppColors.textSecondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          AppCard(
            borderRadius: 20,
            color: statusColor.withValues(alpha: 0.1),
            borderColor: statusColor.withValues(alpha: 0.65),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: AppText(
              statusText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: statusColor,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainerAssignmentCard extends StatelessWidget {
  final Color cardColor;
  final String trainerName;
  final String shiftText;

  const _TrainerAssignmentCard({
    required this.cardColor,
    required this.trainerName,
    required this.shiftText,
  });

  // Assigned Personal Trainer details card-um shift timing-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;

    return AppCard(
      color: cardColor,
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AppCard(
            width: 40,
            height: 40,
            borderRadius: 12,
            color: accentColor.withValues(alpha: 0.14),
            borderColor: accentColor.withValues(alpha: 0.35),
            padding: EdgeInsets.zero,
            child: Center(
              child: Icon(
                Icons.fitness_center,
                color: accentColor,
                size: 19,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Assigned Personal Trainer',
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
                const SizedBox(height: 2),
                AppText(
                  trainerName,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppText(
            shiftText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: accentColor,
          ),
        ],
      ),
    );
  }
}

class _HealthProfileCard extends StatelessWidget {
  final Color cardColor;
  final String startWeightText;
  final String weightDeltaText;
  final Color deltaColor;
  final String currentWeightText;
  final String heightText;
  final String bmiText;
  final Color bmiColor;
  final String fitnessGoalText;
  final String bloodGroupText;
  final String allergiesText;
  final String injuryHistoryText;
  final VoidCallback onUpdateTap;

  const _HealthProfileCard({
    required this.cardColor,
    required this.startWeightText,
    required this.weightDeltaText,
    required this.deltaColor,
    required this.currentWeightText,
    required this.heightText,
    required this.bmiText,
    required this.bmiColor,
    required this.fitnessGoalText,
    required this.bloodGroupText,
    required this.allergiesText,
    required this.injuryHistoryText,
    required this.onUpdateTap,
  });

  // Start Weight, Weight, Height, BMI, Fitness Goal, health history card build cheyyan.
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;

    return AppCard(
      color: cardColor,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.fitness_center,
                color: accentColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: AppText(
                  'Health Profile',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  maxLines: 1,
                ),
              ),
              InkWell(
                onTap: onUpdateTap,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        color: accentColor,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      AppText(
                        'Update',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const AppText(
            'Current tracking cycle',
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Start Weight',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      startWeightText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                    const SizedBox(height: 6),
                    AppCard(
                      borderRadius: 8,
                      color: deltaColor.withValues(alpha: 0.14),
                      borderColor: deltaColor.withValues(alpha: 0.35),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: AppText(
                        weightDeltaText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: deltaColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Weight',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      currentWeightText,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 24, thickness: 1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'Height',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      heightText,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText(
                      'BMI',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      bmiText,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: bmiColor,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Fitness Goal',
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 8),
              AppCard(
                borderRadius: 12,
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.14),
                borderColor: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.3),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: AppText(
                  fitnessGoalText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 24, thickness: 1),
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Blood Group',
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 8),
              AppText(
                bloodGroupText,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                maxLines: 1,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const AppText(
            'Allergies',
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 3),
          AppText(
            allergiesText,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          const SizedBox(height: 12),
          const AppText(
            'Injury History',
            fontSize: 11.5,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 3),
          AppText(
            injuryHistoryText,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ],
      ),
    );
  }
}

class _PaymentHistoryCard extends StatelessWidget {
  final Color cardColor;
  final Color innerDark;
  final String countText;
  final List<MemberPaymentEntry> entries;

  const _PaymentHistoryCard({
    required this.cardColor,
    required this.innerDark,
    required this.countText,
    required this.entries,
  });

  // Payment History section-um live entries allenkil empty state card-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: cardColor,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Payment History',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  maxLines: 2,
                ),
              ),
              const SizedBox(width: 8),
              AppText(
                countText,
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            AppCard(
              width: double.infinity,
              color: innerDark,
              borderColor: AppColors.border,
              borderRadius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: const Column(
                children: [
                  AppText(
                    'No payment records yet',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 4),
                  AppText(
                    'Payment entries will appear here',
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            for (int i = 0; i < entries.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              AppCard(
                color: innerDark,
                borderColor: AppColors.border,
                borderRadius: 12,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            entries[i].title,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 2),
                          AppText(
                            entries[i].subtitle,
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AppText(
                      entries[i].amountText,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successGreen,
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

class _TransformationNoteCard extends StatelessWidget {
  final Color cardColor;
  final Color innerDark;
  final String? beforePhotoPath;
  final String? afterPhotoPath;
  final String beforeCaption;
  final String afterCaption;
  final String noteText;
  final VoidCallback onNoteTap;

  const _TransformationNoteCard({
    required this.cardColor,
    required this.innerDark,
    required this.beforePhotoPath,
    required this.afterPhotoPath,
    required this.beforeCaption,
    required this.afterCaption,
    required this.noteText,
    required this.onNoteTap,
  });

  // Before / After photo boxes-um tappable diet/transformation note box-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: cardColor,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            'Transformation & Diet Note',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _TransformationPhotoBox(
                  innerDark: innerDark,
                  photoPath: beforePhotoPath,
                  borderColor: AppColors.border,
                  iconColor: AppColors.textSecondary,
                  caption: beforeCaption,
                  captionColor: AppColors.textSecondary,
                  captionWeight: FontWeight.normal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TransformationPhotoBox(
                  innerDark: innerDark,
                  photoPath: afterPhotoPath,
                  borderColor: Theme.of(context).colorScheme.primary,
                  iconColor: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.75),
                  caption: afterCaption,
                  captionColor: Theme.of(context).colorScheme.primary,
                  captionWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            width: double.infinity,
            color: innerDark,
            borderColor: AppColors.border,
            borderRadius: 12,
            padding: const EdgeInsets.all(12),
            onTap: onNoteTap,
            child: Row(
              children: [
                Expanded(
                  child: AppText(
                    noteText,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransformationPhotoBox extends StatelessWidget {
  final Color innerDark;
  final String? photoPath;
  final Color borderColor;
  final Color iconColor;
  final String caption;
  final Color captionColor;
  final FontWeight captionWeight;

  const _TransformationPhotoBox({
    required this.innerDark,
    required this.photoPath,
    required this.borderColor,
    required this.iconColor,
    required this.caption,
    required this.captionColor,
    required this.captionWeight,
  });

  // Single Before/After transformation image container-um caption-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && photoPath!.trim().isNotEmpty;

    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 110,
          decoration: BoxDecoration(
            color: innerDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
            image: hasPhoto
                ? DecorationImage(
                    image: ResizeImage.resizeIfNeeded(
                      360,
                      null,
                      FileImage(File(photoPath!)),
                    ),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: hasPhoto
              ? null
              : Center(
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    color: iconColor,
                    size: 28,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        AppText(
          caption,
          fontSize: 11.5,
          fontWeight: captionWeight,
          color: captionColor,
          textAlign: TextAlign.center,
          maxLines: 1,
        ),
      ],
    );
  }
}

class _HealthUpdateDialog extends StatefulWidget {
  final Color bgDark;
  final Color cardDark;
  final String initialWeight;
  final String initialHeight;

  const _HealthUpdateDialog({
    required this.bgDark,
    required this.cardDark,
    required this.initialWeight,
    required this.initialHeight,
  });

  // Weight & Height dialog state create cheyyan.
  @override
  State<_HealthUpdateDialog> createState() => _HealthUpdateDialogState();
}

class _HealthUpdateDialogState extends State<_HealthUpdateDialog> {
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;

  // Dialog thudangumpol weight, height text controllers initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: widget.initialWeight);
    _heightController = TextEditingController(text: widget.initialHeight);
  }

  // Dialog unmount aakumpol text controllers safely dispose cheyyan.
  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  // Update Weight & Height AlertDialog UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const AppText(
        'Update Weight & Height',
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: 'Weight (kg)',
                hint: 'e.g. 76',
                controller: _weightController,
                prefixIcon: Icons.monitor_weight_outlined,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Height (cm)',
                hint: 'e.g. 176',
                controller: _heightController,
                prefixIcon: Icons.height,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                text: 'Cancel',
                isOutlined: true,
                color: AppColors.border,
                textColor: AppColors.textSecondary,
                height: 42,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                text: 'Save',
                textColor: widget.bgDark,
                height: 42,
                onPressed: () {
                  final w =
                      double.tryParse(_weightController.text.trim()) ?? 0;
                  final h =
                      double.tryParse(_heightController.text.trim()) ?? 0;
                  Navigator.pop(context, (weight: w, height: h));
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NoteUpdateDialog extends StatefulWidget {
  final Color bgDark;
  final Color cardDark;
  final String initialNote;

  const _NoteUpdateDialog({
    required this.bgDark,
    required this.cardDark,
    required this.initialNote,
  });

  // Note dialog state create cheyyan.
  @override
  State<_NoteUpdateDialog> createState() => _NoteUpdateDialogState();
}

class _NoteUpdateDialogState extends State<_NoteUpdateDialog> {
  late final TextEditingController _noteController;

  // Dialog thudangumpol note text controller initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNote);
  }

  // Dialog unmount aakumpol note controller safely dispose cheyyan.
  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // Transformation & Diet Note AlertDialog UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const AppText(
        'Transformation & Diet Note',
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: AppTextField(
            label: 'Notes',
            hint: 'Enter workout split, hydration, or transformation note...',
            controller: _noteController,
            maxLines: 3,
          ),
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                text: 'Cancel',
                isOutlined: true,
                color: AppColors.border,
                textColor: AppColors.textSecondary,
                height: 42,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                text: 'Save Note',
                textColor: widget.bgDark,
                height: 42,
                onPressed: () =>
                    Navigator.pop(context, _noteController.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
