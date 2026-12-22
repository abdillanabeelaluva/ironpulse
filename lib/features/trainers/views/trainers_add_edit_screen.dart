import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/trainers/controllers/trainer_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';

// Puthiya trainer-ne add cheyyanum existingTrainer koduthal Edit mode-il pre-fill cheythu update cheyyanumulla screen.
class TrainersAddEditScreen extends StatefulWidget {
  final TrainerModel? existingTrainer;
  final TrainerController? controller;

  // Optional existingTrainer-um controller-um pass cheyyanulla constructor.
  const TrainersAddEditScreen({
    super.key,
    this.existingTrainer,
    this.controller,
  });

  // Existing trainer pass cheythittundengil Edit mode active aano enn ariyan.
  bool get isEditMode => existingTrainer != null;

  // TrainersAddEditScreen-inu form controllers-um edit pre-fill state-um manage cheyyunna State create cheyyan.
  @override
  State<TrainersAddEditScreen> createState() => _TrainersAddEditScreenState();
}

// Form TextEditingControllers, photo preview, role selection, controller delegation manage cheyyunna State class.
class _TrainersAddEditScreenState extends State<TrainersAddEditScreen> {
  late final TrainerController _controller;
  late final bool _ownsController;

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _shiftTimingController;
  late final TextEditingController _salaryController;
  late final TextEditingController _upiController;

  bool _isPersonalTrainer = true;
  String? _photoPath;
  bool _clearPhoto = false;
  bool _isSaving = false;

  // Screen open aakumpol controllers initialize cheyth Edit mode-il old trainer values pre-fill cheyyan.
  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TrainerController();

    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _shiftTimingController = TextEditingController();
    _salaryController = TextEditingController();
    _upiController = TextEditingController();

    final existing = widget.existingTrainer;
    if (existing != null) {
      _nameController.text = existing.name;
      _phoneController.text = existing.phone;
      _shiftTimingController.text = existing.displayShiftTiming;
      _salaryController.text =
          _controller.formatSalaryInput(existing.salaryAmount);
      _upiController.text = existing.upiId ?? '';
      _isPersonalTrainer = existing.trainerType == 'PT';
      _photoPath = existing.photoPath;
    }
  }

  // Screen close aakumpol ella TextEditingControllers-um owned controller-um safely dispose cheyyan.
  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _shiftTimingController.dispose();
    _salaryController.dispose();
    _upiController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Validation error allengil save/update feedback user-inu SnackBar vazhi kaanikkan.
  void _showSnackBar(
    ScaffoldMessengerState messenger,
    String message,
    Color backgroundColor,
  ) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: backgroundColor,
          content: AppText(message),
        ),
      );
  }

  // Optional trainer photo choose/remove cheyyan shared AppCard widgets upayogichu bottom sheet open cheyyan.
  Future<void> _showPhotoPickerSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.seasonColors.cardTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final bool hasPhoto =
            _photoPath != null && _photoPath!.trim().isNotEmpty;
        final Color accentColor = sheetContext.accentColor;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Trainer Photo (Optional)',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(height: 12),
                AppCard(
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final path =
                        await _controller.pickPhotoPath(fromCamera: true);
                    if (!mounted || path == null) return;
                    setState(() {
                      _photoPath = path;
                      _clearPhoto = false;
                    });
                  },
                  child: Row(
                    children: [
                      Icon(
                        Icons.camera_alt_outlined,
                        color: accentColor,
                      ),
                      const SizedBox(width: 12),
                      const AppText('Take Photo with Camera', fontSize: 14),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AppCard(
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final path =
                        await _controller.pickPhotoPath(fromCamera: false);
                    if (!mounted || path == null) return;
                    setState(() {
                      _photoPath = path;
                      _clearPhoto = false;
                    });
                  },
                  child: Row(
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        color: accentColor,
                      ),
                      const SizedBox(width: 12),
                      const AppText('Choose from Gallery', fontSize: 14),
                    ],
                  ),
                ),
                if (hasPhoto) ...[
                  const SizedBox(height: 10),
                  AppCard(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      setState(() {
                        _photoPath = null;
                        _clearPhoto = true;
                      });
                    },
                    child: const Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: AppColors.errorRed,
                        ),
                        SizedBox(width: 12),
                        AppText(
                          'Remove Photo',
                          fontSize: 14,
                          color: AppColors.errorRed,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // Controller vazhi form validate cheythu Add/Update nadathi updated trainer object-ode pop cheyyan.
  Future<void> _handleSave() async {
    if (_isSaving) return;

    final validationError = _controller.validateTrainerForm(
      name: _nameController.text,
      phone: _phoneController.text,
      salaryText: _salaryController.text,
      upiId: _upiController.text,
    );
    if (validationError != null) {
      _showSnackBar(
        ScaffoldMessenger.of(context),
        validationError,
        AppColors.errorRed,
      );
      return;
    }

    if (widget.isEditMode) {
      final trainerName = _nameController.text.trim();
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Update Trainer?',
        message:
            'Save new details for $trainerName? Previous details will be overwritten.',
        confirmText: 'Update',
        cancelText: 'Cancel',
        confirmColor: context.accentColor,
        backgroundColor: const Color(0xFF1C1C22),
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _isSaving = true);
    final result = await _controller.submitTrainerForm(
      existingTrainer: widget.existingTrainer,
      name: _nameController.text,
      phone: _phoneController.text,
      isPersonalTrainer: _isPersonalTrainer,
      shiftTiming: _shiftTimingController.text,
      salaryText: _salaryController.text,
      upiId: _upiController.text,
      photoPath: _photoPath,
      clearPhotoPath: _clearPhoto,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (!result.isSuccess) {
      _showSnackBar(
        messenger,
        result.error ?? 'Unable to save trainer',
        AppColors.errorRed,
      );
      return;
    }

    Navigator.pop(context, result.trainer);
    _showSnackBar(
      messenger,
      widget.isEditMode
          ? 'Trainer details updated'
          : 'Trainer saved successfully',
      AppColors.successGreen,
    );
  }

  // Existing shared widgets-um dynamic seasonal accents-um upayogichu Add/Edit Trainer UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;
    final seasonColors = context.seasonColors;
    final bool hasPhoto = _photoPath != null && _photoPath!.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: AppCard(
              width: 36,
              height: 36,
              borderRadius: 18,
              padding: EdgeInsets.zero,
              onTap: () => Navigator.pop(context),
              child: const Center(
                child: Icon(
                  Icons.arrow_back,
                  color: AppColors.textPrimary,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              widget.isEditMode ? 'Edit Trainer' : 'Add Trainer',
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
            const SizedBox(height: 2),
            AppText(
              widget.isEditMode
                  ? 'Update Coach Details'
                  : 'IRON PULSE GYM • Staff Roster',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: AppCard(
                borderRadius: 20,
                color: accentColor.withValues(alpha: 0.12),
                borderColor: accentColor.withValues(alpha: 0.45),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: AppText(
                  'TRAINER',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: GestureDetector(
                onTap: _showPhotoPickerSheet,
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            color: seasonColors.cardTint,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accentColor,
                              width: 1.8,
                            ),
                            image: hasPhoto
                                ? DecorationImage(
                                    image: ResizeImage.resizeIfNeeded(
                                      240,
                                      null,
                                      FileImage(File(_photoPath!)),
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: !hasPhoto
                              ? Icon(
                                  Icons.fitness_center,
                                  color: accentColor,
                                  size: 30,
                                )
                              : null,
                        ),
                        Positioned(
                          right: -2,
                          bottom: 0,
                          child: AppCard(
                            width: 26,
                            height: 26,
                            borderRadius: 13,
                            color: accentColor,
                            borderColor: AppColors.background,
                            borderWidth: 2,
                            padding: EdgeInsets.zero,
                            child: const Center(
                              child: Icon(
                                Icons.camera_alt_outlined,
                                color: AppColors.background,
                                size: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const AppText(
                      'Upload Trainer Photo',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: 'Trainer Name',
              hint: 'Enter trainer name',
              controller: _nameController,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Phone Number',
              hint: '+91 97654 32108',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            const AppText(
              'Trainer Role',
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 6),
            AppCard(
              padding: const EdgeInsets.all(4),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _TrainerRoleOption(
                        label: 'Personal Trainer',
                        isSelected: _isPersonalTrainer,
                        onTap: () =>
                            setState(() => _isPersonalTrainer = true),
                      ),
                    ),
                    Expanded(
                      child: _TrainerRoleOption(
                        label: 'Normal Trainer',
                        isSelected: !_isPersonalTrainer,
                        onTap: () =>
                            setState(() => _isPersonalTrainer = false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Shift Timing',
              hint: '06:00 AM - 02:00 PM',
              controller: _shiftTimingController,
              prefixIcon: Icons.access_time,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Monthly Salary (\u20B9)',
              hint: '0',
              controller: _salaryController,
              prefixIcon: Icons.currency_rupee,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            AppTextField(
              key: const Key('trainer_upi_id_field'),
              label: 'UPI ID (Optional)',
              hint: 'e.g. name@okaxis',
              controller: _upiController,
              prefixIcon: Icons.account_balance_wallet_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: AppButton(
            text: widget.isEditMode ? 'Update Trainer' : 'Save Trainer',
            icon: Icons.check_circle_outline,
            textColor: AppColors.background,
            iconColor: AppColors.background,
            borderRadius: 28,
            height: 52,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            isLoading: _isSaving,
            onPressed: _handleSave,
          ),
        ),
      ),
    );
  }
}

// Personal Trainer / Normal Trainer segmented selector option AppCard-il render cheyyunna helper widget.
class _TrainerRoleOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  // Role tab option label, selected status, tap handler accept cheyyunna constructor.
  const _TrainerRoleOption({
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  // Personal Trainer / Normal Trainer segmented option tab build cheyyan.
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;
    return AppCard(
      borderRadius: 9,
      color: isSelected ? accentColor : Colors.transparent,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
      onTap: onTap,
      child: Center(
        child: AppText(
          label,
          fontSize: 12.5,
          textAlign: TextAlign.center,
          maxLines: 2,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          color: isSelected ? AppColors.background : AppColors.textSecondary,
        ),
      ),
    );
  }
}
