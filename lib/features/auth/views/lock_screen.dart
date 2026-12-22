import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/auth/controllers/auth_controller.dart';

// App lock gate screen: AuthController reuse cheythu biometric/PIN/pattern unlock-um Lock Settings fallback-um render cheyyan.
class LockScreen extends StatefulWidget {
  final AuthController? controller;
  final bool popWithResultOnUnlock;

  // Optional injected AuthController-um pop gate flag-um accept cheyyunna constructor.
  const LockScreen({
    super.key,
    this.controller,
    this.popWithResultOnUnlock = false,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with WidgetsBindingObserver {
  late final AuthController _controller;
  late final bool _ownsController;

  // AuthController initialize cheythu current device lock status refresh cheyyan.
  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AuthController();
    WidgetsBinding.instance.addObserver(this);
    _controller.refreshLockStatus();
  }

  // Phone Lock Settings-il ninnu app resume aakumpol lock status puthukkan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshLockStatus();
    }
  }

  // Lifecycle observer-um owned AuthController-um clean aayi dispose cheyyan.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Unlock button tap cheyyumpol AuthController vazhi OS biometric/PIN/pattern prompt open cheyyan.
  Future<void> _handleUnlock() async {
    await _controller.authenticateUser(
      context,
      popWithTrueOnSuccess: widget.popWithResultOnUnlock,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = context.accentColor;
    final seasonColors = context.seasonColors;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                const Spacer(),
                Image.asset(
                  'assets/images/logo.png',
                  width: 84,
                  height: 84,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),
                AppText(
                  _controller.gymName,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                AppCard(
                  borderRadius: 20,
                  color: seasonColors.cardTint,
                  borderColor: seasonColors.borderHighlight,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: accentColor.withAlpha(24),
                          shape: BoxShape.circle,
                          border: Border.all(color: accentColor, width: 1.6),
                        ),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: accentColor,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const AppText(
                        'IronPulse is Locked',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<String>(
                        valueListenable: _controller.authStatus,
                        builder: (context, statusText, _) {
                          return ValueListenableBuilder<bool>(
                            valueListenable: _controller.showUnlockRetry,
                            builder: (context, hasError, _) {
                              return AppText(
                                statusText,
                                fontSize: 13,
                                color: hasError
                                    ? AppColors.errorRed
                                    : AppColors.textSecondary,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      ValueListenableBuilder<bool>(
                        valueListenable: _controller.isAuthenticating,
                        builder: (context, isAuthenticating, _) {
                          return AppButton(
                            key: const Key('lock_unlock_btn'),
                            text: 'Unlock',
                            icon: Icons.fingerprint_rounded,
                            color: accentColor,
                            textColor: AppColors.background,
                            iconColor: AppColors.background,
                            borderRadius: 26,
                            isLoading: isAuthenticating,
                            onPressed: isAuthenticating ? null : _handleUnlock,
                          );
                        },
                      ),
                      ValueListenableBuilder<bool>(
                        valueListenable: _controller.hasDeviceLock,
                        builder: (context, hasLock, _) {
                          return ValueListenableBuilder<bool>(
                            valueListenable: _controller.showUnlockRetry,
                            builder: (context, showRetry, _) {
                              if (hasLock && !showRetry) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: AppButton(
                                  key: const Key('lock_open_settings_btn'),
                                  text: 'Open Lock Settings',
                                  icon: Icons.settings_outlined,
                                  height: 44,
                                  fontSize: 13.5,
                                  isOutlined: true,
                                  color: AppColors.border,
                                  textColor: AppColors.textPrimary,
                                  iconColor: accentColor,
                                  onPressed: _controller.openPhoneLockSettings,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const AppText(
                  'Protected by your device Fingerprint, PIN, Pattern, or Password',
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
