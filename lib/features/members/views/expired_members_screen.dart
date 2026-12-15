import 'package:flutter/material.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/members/controllers/expired_members_controller.dart';

// Expired memberships kaanikkunna pure UI screen (WhatsApp reminder & soft delete support-ode).
class ExpiredMembersScreen extends StatefulWidget {
  // ExpiredMembersScreen initialize cheyyanulla constructor.
  const ExpiredMembersScreen({super.key});

  // ExpiredMembersScreen-inu controller lifecycle manage cheyyunna state create cheyyan.
  @override
  State<ExpiredMembersScreen> createState() => _ExpiredMembersScreenState();
}

// ExpiredMembersController lifecycle manage cheythu dark UI render cheyyunna state class.
class _ExpiredMembersScreenState extends State<ExpiredMembersScreen> {
  static const Color _bgDark = Color(0xFF121216);
  static const Color _cardDark = Color(0xFF1C1C22);
  static const Color _circleDark = Color(0xFF23232A);
  static const Color _whatsappGreen = Color(0xFF22C55E);

  late final ExpiredMembersController _controller;

  // Screen open aakumpol ExpiredMembersController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = ExpiredMembersController();
  }

  // Screen close aakumpol ExpiredMembersController clean aayi dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Expired member card-ile WhatsApp Reminder button tap cheyyumpol chat/contact picker open cheyyan.
  Future<void> _handleWhatsAppReminder(
    BuildContext context,
    ExpiredMemberItem item,
  ) async {
    final opened = await WhatsappService.openWhatsApp(item.whatsappUri);
    if (!context.mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.errorRed,
            content: AppText('Could not open WhatsApp'),
          ),
        );
    }
  }

  // Expired member-ne soft-delete cheythu Undo option-ulla SnackBar kaanikkan.
  Future<void> _handleSoftDelete(
    BuildContext context,
    ExpiredMemberItem item,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final deletedName = await _controller.softDeleteExpiredMember(item.id);
    if (!context.mounted || deletedName == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _cardDark,
          content: AppText('$deletedName moved to Removed Members'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: AppColors.primaryOrange,
            onPressed: () => _controller.undoSoftDelete(item.id),
          ),
        ),
      );
  }

  // ExpiredMembersController listen cheythu header badge, empty state, expired list UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final items = _controller.expiredMembers;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      AppCard(
                        width: 38,
                        height: 38,
                        borderRadius: 19,
                        color: _circleDark,
                        padding: EdgeInsets.zero,
                        onTap: () => Navigator.maybePop(context),
                        child: const Center(
                          child: Icon(
                            Icons.arrow_back,
                            color: AppColors.textPrimary,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              'Expired Members',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              maxLines: 1,
                            ),
                            SizedBox(height: 2),
                            AppText(
                              'Pending Renewals & Overdue Plans',
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppCard(
                        borderRadius: 10,
                        color: AppColors.errorRed.withValues(alpha: 0.14),
                        borderColor: AppColors.errorRed.withValues(alpha: 0.4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: AppText(
                          '${_controller.expiredCount} EXPIRED',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.errorRed,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: AppCard(
                              color: _cardDark,
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_outlined,
                                    color: AppColors.successGreen,
                                    size: 38,
                                  ),
                                  SizedBox(height: 12),
                                  AppText(
                                    'No expired members',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: 6),
                                  AppText(
                                    'All active gym memberships are currently up to date.',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = items[index];
                            return _ExpiredMemberCard(
                              cardColor: _cardDark,
                              circleColor: _circleDark,
                              whatsappColor: _whatsappGreen,
                              item: item,
                              onCardTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.memberDetail,
                                arguments: item.id,
                              ),
                              onWhatsAppTap: () =>
                                  _handleWhatsAppReminder(context, item),
                              onSoftDeleteTap: () =>
                                  _handleSoftDelete(context, item),
                            );
                          },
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

// Oro expired member details-um WhatsApp Reminder, Soft Delete actions-um render cheyyunna card widget.
class _ExpiredMemberCard extends StatelessWidget {
  final Color cardColor;
  final Color circleColor;
  final Color whatsappColor;
  final ExpiredMemberItem item;
  final VoidCallback onCardTap;
  final VoidCallback onWhatsAppTap;
  final VoidCallback onSoftDeleteTap;

  // _ExpiredMemberCard initialize cheyyanulla constructor.
  const _ExpiredMemberCard({
    required this.cardColor,
    required this.circleColor,
    required this.whatsappColor,
    required this.item,
    required this.onCardTap,
    required this.onWhatsAppTap,
    required this.onSoftDeleteTap,
  });

  // Member summary-um bottom WhatsApp/Soft-Delete action buttons-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: cardColor,
      borderRadius: 14,
      padding: const EdgeInsets.all(14),
      onTap: onCardTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                width: 44,
                height: 44,
                borderRadius: 22,
                color: circleColor,
                borderColor: AppColors.errorRed,
                borderWidth: 1.5,
                padding: EdgeInsets.zero,
                child: Center(
                  child: AppText(
                    item.initials,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.errorRed,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      item.name,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 3),
                    AppText(
                      item.formattedPhone,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 3),
                    AppText(
                      '${item.planName} • Expired ${item.expiryDateText}',
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              AppCard(
                borderRadius: 8,
                color: AppColors.errorRed.withValues(alpha: 0.14),
                borderColor: AppColors.errorRed.withValues(alpha: 0.35),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                child: AppText(
                  item.overdueText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.errorRed,
                ),
              ),
              if (item.pendingAmount > 0)
                AppCard(
                  borderRadius: 8,
                  color: AppColors.primaryOrange.withValues(alpha: 0.14),
                  borderColor: AppColors.primaryOrange.withValues(alpha: 0.35),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  child: AppText(
                    'Due ${item.pendingAmountText}',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryOrange,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppCard(
                  borderRadius: 10,
                  color: whatsappColor.withValues(alpha: 0.14),
                  borderColor: whatsappColor.withValues(alpha: 0.4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  onTap: onWhatsAppTap,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_outlined,
                        size: 16,
                        color: whatsappColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: AppText(
                          'WhatsApp Reminder',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: whatsappColor,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AppCard(
                borderRadius: 10,
                color: AppColors.errorRed.withValues(alpha: 0.12),
                borderColor: AppColors.errorRed.withValues(alpha: 0.35),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                onTap: onSoftDeleteTap,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_remove_outlined,
                      size: 16,
                      color: AppColors.errorRed,
                    ),
                    SizedBox(width: 6),
                    AppText(
                      'Soft Delete',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.errorRed,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
