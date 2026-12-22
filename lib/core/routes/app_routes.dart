import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/attendance/controllers/member_attendance_controller.dart';
import 'package:ironpulse/features/attendance/controllers/trainer_attendance_controller.dart';
import 'package:ironpulse/features/attendance/views/attendance_screen.dart';
import 'package:ironpulse/features/auth/controllers/auth_controller.dart';
import 'package:ironpulse/features/auth/controllers/onboarding_controller.dart';
import 'package:ironpulse/features/auth/views/gym_setup_screen.dart';
import 'package:ironpulse/features/auth/views/lock_screen.dart';
import 'package:ironpulse/features/auth/views/onboarding_screen.dart';
import 'package:ironpulse/features/auth/views/select_role_screen.dart';
import 'package:ironpulse/features/auth/views/splash_screen.dart';
import 'package:ironpulse/features/dashboard/controllers/dashboard_controller.dart';
import 'package:ironpulse/features/dashboard/views/dashboard_screen.dart';
import 'package:ironpulse/features/fees/views/expiring_soon_screen.dart';
import 'package:ironpulse/features/fees/views/fee_renewal_screen.dart';
import 'package:ironpulse/features/fees/views/pending_dues_screen.dart';
import 'package:ironpulse/features/fees/views/revenue_screen.dart';
import 'package:ironpulse/features/members/controllers/member_controller.dart';
import 'package:ironpulse/features/members/views/add_member_screen.dart';
import 'package:ironpulse/features/members/views/expired_members_screen.dart';
import 'package:ironpulse/features/members/views/member_detail_screen.dart';
import 'package:ironpulse/features/members/views/members_list_screen.dart';
import 'package:ironpulse/features/members/views/removed_members_screen.dart';
import 'package:ironpulse/features/settings/controllers/settings_controller.dart';
import 'package:ironpulse/features/settings/views/settings_screen.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';
import 'package:ironpulse/features/trainers/views/trainer_detail_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_add_edit_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_directory_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_list_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String gymSetup = '/gym-setup';
  static const String selectRole = '/select-role';
  static const String lock = '/lock';
  static const String dashboard = '/dashboard';
  static const String membersList = '/members-list';
  static const String addMember = '/add-member';
  static const String memberDetail = '/member-detail';
  static const String expiredMembers = '/expired-members';
  static const String removedMembers = '/removed-members';
  static const String trainersList = '/trainers-list';
  static const String trainersDirectory = '/trainers-directory';
  static const String addTrainer = '/add-trainer';
  static const String trainerDetail = '/trainer-detail';
  static const String feeRenewal = '/fee-renewal';
  static const String pendingDues = '/pending-dues';
  static const String expiringSoon = '/expiring-soon';
  static const String revenue = '/revenue';
  static const String attendance = '/attendance';
  static const String settings = '/settings';

  static SettingsController? _sharedSettingsController;

  // Main-il initialize cheytha shared SettingsController instance AppRoutes-il bind cheyyan.
  static void setSettingsController(SettingsController controller) {
    _sharedSettingsController = controller;
  }

  // App-il reuse cheyyunna single SettingsController instance edukkan.
  static SettingsController get settingsController =>
      _sharedSettingsController ??= SettingsController();

  // Appile ella named routes-um athinte screens-um map cheyyanulla getter.
  // Route arguments ModalRoute.of(context) depend cheyyathe settings.arguments vazhi pass cheyyan.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    switch (settings.name) {
      case addMember:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => _AddMemberRoute(memberId: args is String ? args : null),
        );
      case memberDetail:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => MemberDetailScreen(
            memberId: args is String ? args : null,
          ),
        );
      case addTrainer:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => TrainersAddEditScreen(
            existingTrainer: args is TrainerModel ? args : null,
          ),
        );
      case trainerDetail:
        return MaterialPageRoute<dynamic>(
          settings: settings,
          builder: (_) => TrainerDetailScreen(
            trainerId: args is String ? args : null,
            initialTrainer: args is TrainerModel ? args : null,
          ),
        );
      default:
        return null;
    }
  }

  // Shared SettingsController reuse cheythu named route map build cheyyan.
  static Map<String, WidgetBuilder> buildRoutes([
    SettingsController? controller,
  ]) =>
      {
        splash: (_) => const _SplashRoute(),
        onboarding: (_) => const _OnboardingRoute(),
        gymSetup: (_) => const _GymSetupRoute(),
        selectRole: (_) => const SelectRoleScreen(),
        lock: (_) => const LockScreen(),
        dashboard: (_) => const _DashboardRoute(),
        membersList: (_) => const MembersListScreen(),
        expiredMembers: (_) => const ExpiredMembersScreen(),
        removedMembers: (_) => const RemovedMembersScreen(),
        trainersList: (_) => const TrainersListScreen(),
        trainersDirectory: (_) => const TrainersDirectoryScreen(),
        // trainerDetail route handles both String trainerId and TrainerModel args in onGenerateRoute.
        feeRenewal: (_) => const FeeRenewalScreen(),
        pendingDues: (_) => const PendingDuesScreen(),
        expiringSoon: (_) => const ExpiringSoonScreen(),
        revenue: (_) => const RevenueScreen(),
        attendance: (_) => const _AttendanceRoute(),
        settings: (_) =>
            SettingsScreen(controller: controller ?? settingsController),
      };

  static Map<String, WidgetBuilder> get routes => buildRoutes();
}

class _AddMemberRoute extends StatefulWidget {
  final String? memberId;

  const _AddMemberRoute({this.memberId});

  // AddMemberRoute-inu state object create cheyyan.
  @override
  State<_AddMemberRoute> createState() => _AddMemberRouteState();
}

// Optional member/trainer profile photo edukkan Camera / Gallery modal sheet open cheyyanulla shared helper.
Future<void> _showOptionalPhotoPickerSheet(
  BuildContext context, {
  required String title,
  required String? currentPhotoPath,
  required VoidCallback onPickCamera,
  required VoidCallback onPickGallery,
  required VoidCallback onRemovePhoto,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.cardSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      final hasPhoto =
          currentPhotoPath != null && currentPhotoPath.isNotEmpty;
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                title,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              const SizedBox(height: 12),
              AppCard(
                onTap: () {
                  Navigator.pop(sheetContext);
                  onPickCamera();
                },
                child: Row(
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      color: sheetContext.accentColor,
                    ),
                    const SizedBox(width: 12),
                    const AppText('Take Photo with Camera', fontSize: 14),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                onTap: () {
                  Navigator.pop(sheetContext);
                  onPickGallery();
                },
                child: Row(
                  children: [
                    Icon(
                      Icons.photo_library_outlined,
                      color: sheetContext.accentColor,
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
                    onRemovePhoto();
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

class _AddMemberRouteState extends State<_AddMemberRoute> {
  late final MemberController _controller;

  // Screen open aakumpol MemberController (optional memberId edit prefill sahitham) initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = MemberController(memberId: widget.memberId);
  }

  // Screen close aakumpol MemberController dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Result allengil error messages SnackBar vazhi kaanikkanulla helper.
  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: backgroundColor,
          content: AppText(message),
        ),
      );
  }

  // Save/Update button click cheyyumpol Add allengil dark ConfirmDialog confirmation-ode Update cheyyan.
  Future<void> _handleSave() async {
    if (_controller.isEditMode) {
      final validationError = _controller.validateMemberForm();
      if (validationError != null) {
        _showSnackBar(validationError, AppColors.errorRed);
        return;
      }

      final memberName = _controller.nameController.text.trim();
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Update Member?',
        message:
            'Save new details for $memberName? Previous details will be overwritten.',
        confirmText: 'Update',
        cancelText: 'Cancel',
        confirmColor: context.accentColor,
        backgroundColor: const Color(0xFF1C1C22),
      );
      if (!confirmed || !mounted) return;

      final error = await _controller.updateMember();
      if (!mounted) return;
      if (error != null) {
        _showSnackBar(error, AppColors.errorRed);
        return;
      }

      await AddEditMemberScreen.completeSaveAndOpenWhatsApp(
        context,
        successMessage: 'Member details updated',
      );
      return;
    }

    final error = await _controller.addMember();
    if (!mounted) return;
    if (error != null) {
      _showSnackBar(error, AppColors.errorRed);
      return;
    }

    final whatsappUri = _controller.consumePendingWhatsAppUri();
    await AddEditMemberScreen.completeSaveAndOpenWhatsApp(
      context,
      successMessage: 'Member saved successfully',
      whatsappUri: whatsappUri,
    );
  }

  // Optional member photo edukkan Camera / Gallery sheet open cheyyan.
  Future<void> _showPhotoPickerSheet() => _showOptionalPhotoPickerSheet(
        context,
        title: 'Member Photo (Optional)',
        currentPhotoPath: _controller.photoPath,
        onPickCamera: _controller.pickPhotoFromCamera,
        onPickGallery: _controller.pickPhotoFromGallery,
        onRemovePhoto: _controller.clearPhoto,
      );

  // MemberController-ne AddEditMemberScreen UI-umayi connect cheyyan.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return AddEditMemberScreen(
          title: _controller.isEditMode ? 'Edit Member' : 'Add Gym Member',
          subtitle: _controller.isEditMode ? 'Update Details & Plan' : null,
          photoPath: _controller.photoPath,
          onPickPhotoTap: _showPhotoPickerSheet,
          nameController: _controller.nameController,
          phoneController: _controller.phoneController,
          weightController: _controller.weightController,
          heightController: _controller.heightController,
          allergiesController: _controller.allergiesController,
          injuryController: _controller.injuryController,
          amountPaidController: _controller.amountPaidController,
          selectedBloodGroup: _controller.selectedBloodGroup,
          onBloodGroupChanged: (group) =>
              _controller.selectBloodGroup(group.label),
          selectedFitnessGoal: _controller.selectedFitnessGoal?.label,
          onFitnessGoalChanged: _controller.selectFitnessGoal,
          planOptions: _controller.planOptions,
          selectedPlan: _controller.selectedPlanLabel,
          onPlanChanged: _controller.selectPlanByLabel,
          selectedPaymentMode: _controller.selectedPaymentMode?.label,
          onPaymentModeChanged: _controller.selectPaymentMode,
          planFeeLabel: _controller.planFeeLabel,
          totalPlanFeeText: _controller.totalPlanFeeText,
          validityText: _controller.validityText,
          balanceDueText: _controller.balanceDueText,
          paymentBreakdownText: _controller.paymentBreakdownText,
          onAmountPaidChanged: _controller.onAmountPaidChanged,
          isPersonalTraining: _controller.isPersonalTraining,
          onTrainingTypeChanged: _controller.setTrainingType,
          trainerOptions: _controller.trainerOptions,
          selectedTrainer: _controller.selectedTrainer,
          onTrainerChanged: _controller.selectTrainer,
          saveButtonText:
              _controller.isEditMode ? 'Update Member' : 'Save Member',
          isSaving: _controller.isSaving,
          onSaveTap: _handleSave,
        );
      },
    );
  }
}

class _OnboardingRoute extends StatefulWidget {
  const _OnboardingRoute();

  // OnboardingRoute-inu state object create cheyyan.
  @override
  State<_OnboardingRoute> createState() => _OnboardingRouteState();
}

class _OnboardingRouteState extends State<_OnboardingRoute> {
  late final OnboardingController _controller;

  // Screen open aakumpol OnboardingController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = OnboardingController();
  }

  // Screen close aakumpol OnboardingController dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // OnboardingController-ne OnboardingScreen UI-umayi connect cheyyan.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return OnboardingScreen(controller: _controller);
      },
    );
  }
}

class _SplashRoute extends StatefulWidget {
  const _SplashRoute();

  // SplashRoute-inu controller lifecycle manage cheyyan state object create cheyyan.
  @override
  State<_SplashRoute> createState() => _SplashRouteState();
}

class _SplashRouteState extends State<_SplashRoute> {
  late final AuthController _controller;

  // Splash screen open aakumpol AuthController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = AuthController();
  }

  // Splash route unmount aakumpol AuthController clean aayi dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Stateful route-il ninnum pure SplashScreen UI render cheyyan.
  @override
  Widget build(BuildContext context) {
    return SplashScreen(controller: _controller);
  }
}

class _GymSetupRoute extends StatefulWidget {
  const _GymSetupRoute();

  // GymSetupRoute-inu AuthController lifecycle manage cheyyan state object create cheyyan.
  @override
  State<_GymSetupRoute> createState() => _GymSetupRouteState();
}

class _GymSetupRouteState extends State<_GymSetupRoute> {
  late final AuthController _controller;

  // Gym setup screen open aakumpol AuthController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = AuthController();
  }

  // Gym setup screen unmount aakumpol AuthController-um observer-um dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Stateful route-il ninnum pure GymSetupScreen UI render cheyyan.
  @override
  Widget build(BuildContext context) {
    return GymSetupScreen(controller: _controller);
  }
}

class _DashboardRoute extends StatefulWidget {
  const _DashboardRoute();

  // DashboardRoute-inu DashboardController lifecycle manage cheyyan state object create cheyyan.
  @override
  State<_DashboardRoute> createState() => _DashboardRouteState();
}

class _DashboardRouteState extends State<_DashboardRoute> {
  late final DashboardController _controller;

  // Dashboard open aakumpol DashboardController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = DashboardController();
  }

  // Dashboard unmount aakumpol DashboardController clean aayi dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Stateful route-il ninnum pure DashboardScreen UI render cheyyan.
  @override
  Widget build(BuildContext context) {
    return DashboardScreen(controller: _controller);
  }
}

class _AttendanceRoute extends StatefulWidget {
  const _AttendanceRoute();

  // AttendanceRoute-inu member & trainer controllers lifecycle manage cheyyan state object create cheyyan.
  @override
  State<_AttendanceRoute> createState() => _AttendanceRouteState();
}

class _AttendanceRouteState extends State<_AttendanceRoute> {
  late final MemberAttendanceController _memberController;
  late final TrainerAttendanceController _trainerController;

  // Attendance screen open aakumpol member & trainer controllers initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _memberController = MemberAttendanceController();
    _trainerController = TrainerAttendanceController();
  }

  // Attendance screen unmount aakumpol randu controllers-um cleanly dispose cheyyan.
  @override
  void dispose() {
    _memberController.dispose();
    _trainerController.dispose();
    super.dispose();
  }

  // Stateful route-il ninnum split controllers wired aaya AttendanceScreen render cheyyan.
  @override
  Widget build(BuildContext context) {
    return AttendanceScreen(
      memberController: _memberController,
      trainerController: _trainerController,
    );
  }
}
