import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/members/controllers/removed_members_controller.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

class RemovedMembersScreen extends StatefulWidget {
  const RemovedMembersScreen({super.key});

  // Removed Members screen-inu controller manage cheyyunna state object create cheyyan.
  @override
  State<RemovedMembersScreen> createState() => _RemovedMembersScreenState();
}

class _RemovedMembersScreenState extends State<RemovedMembersScreen> {
  static const Color _bgDark = Color(0xFF121215);
  static const Color _cardDark = Color(0xFF1C1C22);
  static const Color _circleDark = Color(0xFF23232A);
  static const Color _deleteRed = Color(0xFFEF4444);

  late final RemovedMembersController _controller;

  // Screen open aakumpol RemovedMembersController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = RemovedMembersController();
  }

  // Screen close aakumpol RemovedMembersController dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Controller vazhi member restore cheythu feedback SnackBar kaanikkan.
  Future<void> _handleRestore(
    BuildContext context,
    MemberModel member,
  ) async {
    await _controller.restoreMember(member);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _cardDark,
          content: AppText('${member.name} restored to Members Directory'),
        ),
      );
  }

  // Confirmation chodichittu controller vazhi member permanently delete cheyyan.
  Future<void> _handleDelete(
    BuildContext context,
    MemberModel member,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Permanently?',
      message:
          'Permanently delete ${member.name}? This action cannot be undone.',
      confirmText: 'Delete',
      confirmColor: _deleteRed,
    );
    if (!confirmed || !context.mounted) return;

    final deletedName = await _controller.permanentlyDeleteMember(member.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _cardDark,
          content: AppText(
            '${deletedName ?? member.name} permanently deleted',
          ),
        ),
      );
  }

  // RemovedMembersController listen cheythu removed members UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final removedMembers = _controller.removedMembers;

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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              'Removed Members',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              maxLines: 1,
                            ),
                            const SizedBox(height: 2),
                            AppText(
                              '${_controller.removedCount} Removed',
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: removedMembers.isEmpty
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
                                    Icons.person_off_outlined,
                                    color: AppColors.textSecondary,
                                    size: 36,
                                  ),
                                  SizedBox(height: 12),
                                  AppText(
                                    'No removed members',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: 6),
                                  AppText(
                                    'Soft-deleted members appear here so you can restore or delete them permanently.',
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
                          itemCount: removedMembers.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final member = removedMembers[index];
                            return AppCard(
                              color: _cardDark,
                              borderRadius: 14,
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      AppCard(
                                        width: 44,
                                        height: 44,
                                        borderRadius: 22,
                                        color: _circleDark,
                                        borderColor: AppColors.errorRed,
                                        borderWidth: 1.5,
                                        padding: EdgeInsets.zero,
                                        child: Center(
                                          child: AppText(
                                            _controller.buildInitials(
                                              member.name,
                                            ),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.errorRed,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            AppText(
                                              member.name,
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              maxLines: 1,
                                            ),
                                            const SizedBox(height: 3),
                                            AppText(
                                              _controller.buildSubtitle(member),
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                              maxLines: 1,
                                            ),
                                            const SizedBox(height: 2),
                                            AppText(
                                              member.phone,
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                              maxLines: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton(
                                          text: 'Restore',
                                          icon: Icons.restore,
                                          height: 40,
                                          fontSize: 13,
                                          color: AppColors.successGreen,
                                          onPressed: () =>
                                              _handleRestore(context, member),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: AppButton(
                                          text: 'Permanent Delete',
                                          icon: Icons.delete_forever_outlined,
                                          height: 40,
                                          fontSize: 12.5,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 8,
                                          ),
                                          isOutlined: true,
                                          color: _deleteRed,
                                          onPressed: () =>
                                              _handleDelete(context, member),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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
