import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/auth/controllers/auth_controller.dart';

class GymSetupScreen extends StatelessWidget {
  GymSetupScreen({super.key});

  final AuthController _controller = AuthController();

  // Gym setup form, lock status card, pinne launch button ulla UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    _controller.initSetup(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Form(
            key: _controller.formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  borderRadius: 20,
                  color: AppColors.primaryOrange.withValues(alpha: 0.12),
                  borderColor: AppColors.primaryOrange.withValues(alpha: 0.35),
                  child: const AppText(
                    '100% OFFLINE · OWNER SETUP',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryOrange,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 12),
                const AppText(
                  'IRON PULSE GYM',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const AppText(
                  'Configure your gym profile, default monthly fee, and re-admission policy stored locally on this device.',
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: AppText(
                    'Admin Setup',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Gym Name',
                  hint: 'IRON PULSE GYM',
                  controller: _controller.gymNameController,
                  prefixIcon: Icons.fitness_center,
                  validator: _controller.validateGymName,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Default Monthly Rate',
                  hint: '1000',
                  controller: _controller.monthlyRateController,
                  prefixIcon: Icons.payments_outlined,
                  suffixText: '/ month',
                  keyboardType: TextInputType.number,
                  validator: _controller.validateMonthlyRate,
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<bool>(
                  valueListenable: _controller.reAdmissionRule,
                  builder: (context, isEnabled, _) {
                    return AppCard(
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(
                                  '3-Month Non-Payment Re-Admission Rule',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                SizedBox(height: 4),
                                AppText(
                                  'Automatically flag members unpaid for 90+ days for re-admission.',
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch(
                            value: isEnabled,
                            onChanged: _controller.toggleReAdmissionRule,
                            activeThumbColor: AppColors.textPrimary,
                            activeTrackColor: AppColors.primaryOrange,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<bool>(
                  valueListenable: _controller.hasDeviceLock,
                  builder: (context, hasLock, _) {
                    if (hasLock) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: _controller.isLockEnabled,
                        builder: (context, lockEnabled, _) {
                          return AppCard(
                            color: lockEnabled
                                ? AppColors.successGreen.withValues(alpha: 0.1)
                                : AppColors.cardSurface,
                            borderColor: lockEnabled
                                ? AppColors.successGreen.withValues(alpha: 0.4)
                                : AppColors.border,
                            child: Row(
                              children: [
                                Icon(
                                  lockEnabled
                                      ? Icons.verified_user_outlined
                                      : Icons.lock_outline,
                                  color: lockEnabled
                                      ? AppColors.successGreen
                                      : AppColors.primaryOrange,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        'Phone Screen Lock Active',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: lockEnabled
                                            ? AppColors.successGreen
                                            : AppColors.textPrimary,
                                      ),
                                      const SizedBox(height: 2),
                                      const AppText(
                                        'Require phone lock on app launch',
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: lockEnabled,
                                  onChanged: _controller.toggleAppLock,
                                  activeThumbColor: AppColors.textPrimary,
                                  activeTrackColor: AppColors.successGreen,
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    }

                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.lock_open_outlined,
                                color: AppColors.primaryOrange,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: AppText(
                                  'Phone Screen Lock (Optional)',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const AppText(
                            'Protect your gym vault using your phone PIN, pattern, or fingerprint.',
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: _controller.openPhoneLockSettings,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.primaryOrange,
                            ),
                            icon: const Icon(Icons.arrow_forward, size: 16),
                            label: const AppText(
                              'Set Phone Screen Lock',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryOrange,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                AppButton(
                  text: 'Launch Gym Dashboard',
                  trailingIcon: Icons.arrow_forward,
                  borderRadius: 25,
                  onPressed: () => _controller.saveSetupAndLaunch(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
