import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/contact_launcher_service.dart';
import '../../../core/services/salary_payment/controllers/salary_payment_controller.dart';
import '../../../core/services/salary_payment/models/salary_payment_model.dart';
import '../../../core/services/salary_payment/views/salary_payment_screen.dart';
import '../../../core/services/whatsapp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/trainer_controller.dart';
import '../models/trainer_model.dart';

// Focused Trainer Details screen: compact trainer header with UPI ID, Salary Payment card, Pay Salary CTA.
class TrainerDetailScreen extends StatefulWidget {
  final String? trainerId;
  final TrainerModel? initialTrainer;
  final TrainerController? trainerController;
  final SalaryPaymentController? paymentController;

  const TrainerDetailScreen({
    super.key,
    this.trainerId,
    this.initialTrainer,
    this.trainerController,
    this.paymentController,
  });

  @override
  State<TrainerDetailScreen> createState() => _TrainerDetailScreenState();
}

class _TrainerDetailScreenState extends State<TrainerDetailScreen> {
  late final TrainerController _trainerController;
  late final SalaryPaymentController _paymentController;
  late final bool _ownsTrainerController;
  late final bool _ownsPaymentController;
  late final String _monthKey;

  TrainerModel? _trainer;
  bool _isInitializing = true;
  bool _hasSeenInHive = false;

  // Controllers initialize cheythu current trainer-um month payout record-um load cheyyan.
  @override
  void initState() {
    super.initState();
    _ownsTrainerController = widget.trainerController == null;
    _ownsPaymentController = widget.paymentController == null;
    _trainerController = widget.trainerController ?? TrainerController();
    _paymentController =
        widget.paymentController ?? SalaryPaymentController();
    _monthKey = SalaryPaymentController.currentMonthKey();
    _trainer = widget.initialTrainer;
    _trainerController.addListener(_onTrainerControllerChanged);
    _loadData();
  }

  // Target trainer ID-kku matching live TrainerModel TrainerController-il ninnu resolve cheyyan.
  TrainerModel? _resolveLiveTrainer() {
    final targetId = widget.trainerId?.trim().isNotEmpty == true
        ? widget.trainerId!.trim()
        : widget.initialTrainer?.id.trim();

    if (targetId != null && targetId.isNotEmpty) {
      final liveTrainer = _trainerController.findTrainerById(targetId);
      if (liveTrainer != null) {
        _hasSeenInHive = true;
        return liveTrainer.isDeleted ? null : liveTrainer;
      }
      if (_hasSeenInHive) {
        return null;
      }
    }
    return widget.initialTrainer;
  }

  // Hive trainers_box external changes / Backup Restore varumpol live trainer snapshot update cheyyan.
  void _onTrainerControllerChanged() {
    if (!mounted) return;
    final resolved = _resolveLiveTrainer();
    setState(() {
      _trainer = resolved;
      _isInitializing = false;
    });
  }

  // Hive-il ninnu trainer-um current month salary payment record-um refresh cheyyan.
  Future<void> _loadData() async {
    _trainerController.refresh();
    final resolved = _resolveLiveTrainer();

    if (resolved != null) {
      await _paymentController.loadOrCreateForMonth(
        trainerId: resolved.id,
        trainerName: resolved.name,
        defaultAmount: resolved.salaryAmount,
        monthKey: _monthKey,
      );
    }

    if (!mounted) return;
    setState(() {
      _trainer = resolved;
      _isInitializing = false;
    });
  }

  // Listener remove cheythu own cheytha controllers mathram dispose cheyyan.
  @override
  void dispose() {
    _trainerController.removeListener(_onTrainerControllerChanged);
    if (_ownsTrainerController) {
      _trainerController.dispose();
    }
    if (_ownsPaymentController) {
      _paymentController.dispose();
    }
    super.dispose();
  }

  // Top-right edit button tap cheyyumpol TrainersAddEditScreen open cheythu thirichu varumpol refresh cheyyan.
  Future<void> _openEditTrainer(TrainerModel trainer) async {
    final result = await Navigator.pushNamed(
      context,
      AppRoutes.addTrainer,
      arguments: trainer,
    );
    if (!mounted) return;
    if (result is TrainerModel) {
      setState(() => _trainer = result);
    }
    await _loadData();
  }

  // Bottom CTA / Edit Payment button vazhi SalaryPaymentScreen open cheythu return-il refresh cheyyan.
  Future<void> _openPaymentScreen(
    TrainerModel trainer, {
    bool isEditMode = false,
  }) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SalaryPaymentScreen(
          trainer: trainer,
          monthKey: _monthKey,
          controller: _paymentController,
          isEditMode: isEditMode,
        ),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  // Pending salary-ne user confirmation shesham manual aayi Paid aakki register cheyyan.
  Future<void> _handleRegisterAsPaid(
    TrainerModel trainer,
    SalaryPaymentModel? record,
  ) async {
    final amount = (record != null && record.amount > 0)
        ? record.amount
        : trainer.salaryAmount;

    if (amount <= 0 || record == null) {
      await _openPaymentScreen(trainer);
      return;
    }

    final formattedAmount = SalaryPaymentController.formatAmountDisplay(amount);
    final monthLabel = SalaryPaymentController.formatMonthLabel(_monthKey);
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Register Salary as Paid?',
      message:
          'Mark $formattedAmount for $monthLabel as Paid (Manual) for ${trainer.name}?',
      confirmText: 'Register as Paid',
      cancelText: 'Cancel',
      confirmColor: AppColors.successGreen,
    );
    if (!mounted || !confirmed) return;

    await _paymentController.markAsPaid(
      record,
      amount: amount,
      note: record.note,
      paymentMode: 'manual',
    );
    if (!mounted) return;

    _trainerController.refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$formattedAmount registered as Paid')),
    );
  }

  // Paid aaya salary-ne user confirmation shesham Pending-ilekku revert cheyyan.
  Future<void> _handleMarkAsPending(
    TrainerModel trainer,
    SalaryPaymentModel record,
  ) async {
    final monthLabel = SalaryPaymentController.formatMonthLabel(_monthKey);
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Mark Salary as Pending?',
      message:
          'Revert $monthLabel salary status for ${trainer.name} back to Pending?',
      confirmText: 'Mark Pending',
      cancelText: 'Cancel',
      confirmColor: AppColors.errorRed,
    );
    if (!mounted || !confirmed) return;

    await _paymentController.markAsPending(record);
    if (!mounted) return;

    _trainerController.refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Salary status reverted to Pending')),
    );
  }

  // Real phone number undengil ContactLauncherService vazhi device dialer launch cheyyan.
  Future<void> _launchCall(String rawPhone) async {
    final launched = await ContactLauncherService.openDialer(rawPhone);
    if (!mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open phone dialer')),
    );
  }

  // Real phone number undengil WhatsApp message open cheyyan.
  Future<void> _launchMessage(TrainerModel trainer) async {
    final uri = SalaryPaymentController.buildTrainerMessageUri(trainer);
    if (uri == null) return;
    final launched = await WhatsappService.openWhatsApp(uri);
    if (!mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open WhatsApp')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = context.accentColor;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            _trainerController,
            _paymentController,
          ]),
          builder: (context, _) {
            final trainer = _trainer;

            return Column(
              children: [
                _buildTopBar(accentColor, trainer),
                Expanded(
                  child: _isInitializing && trainer == null
                      ? const Center(child: CircularProgressIndicator())
                      : trainer == null
                          ? _buildMissingTrainerState()
                          : SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 10, 16, 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildTrainerHeaderCard(trainer, accentColor),
                                  const SizedBox(height: 16),
                                  _buildSalaryPaymentCard(
                                    trainer,
                                    _paymentController.currentRecord,
                                    accentColor,
                                  ),
                                ],
                              ),
                            ),
                ),
                if (trainer != null) _buildBottomBar(trainer, accentColor),
              ],
            );
          },
        ),
      ),
    );
  }

  // Top app bar: back button, real trainer header subtitle, edit trainer button.
  Widget _buildTopBar(Color accentColor, TrainerModel? trainer) {
    final gymName = _paymentController.gymName;
    final idTag = trainer != null && trainer.id.trim().isNotEmpty
        ? '#${trainer.id.trim()}'
        : '';
    final String subtitle;
    if (gymName.isNotEmpty && idTag.isNotEmpty) {
      subtitle = '$gymName • Coach $idTag';
    } else if (idTag.isNotEmpty) {
      subtitle = 'Coach $idTag';
    } else {
      subtitle = gymName;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  'Trainer Details',
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  AppText(
                    subtitle,
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                  ),
                ],
              ],
            ),
          ),
          if (trainer != null)
            GestureDetector(
              key: const Key('edit_trainer_icon_btn'),
              onTap: () => _openEditTrainer(trainer),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  Icons.edit_outlined,
                  color: accentColor,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Trainer find cheyyan sadhikkathappol crash illathe graceful empty screen kaanikkan.
  Widget _buildMissingTrainerState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppCard(
          borderRadius: 16,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.person_off_outlined,
                color: AppColors.textSecondary,
                size: 40,
              ),
              SizedBox(height: 12),
              AppText(
                'Trainer not found',
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              SizedBox(height: 6),
              AppText(
                'This trainer record is unavailable or has been removed.',
                fontSize: 13,
                color: AppColors.textSecondary,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Compact trainer identity card: avatar, real name/role/phone, Call/Message actions, saved UPI ID row.
  Widget _buildTrainerHeaderCard(TrainerModel trainer, Color accentColor) {
    final callUri = ContactLauncherService.buildPhoneCallUri(trainer.phone);
    final msgUri = SalaryPaymentController.buildTrainerMessageUri(trainer);
    final bool hasUpi = (trainer.upiId?.trim() ?? '').isNotEmpty;

    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildAvatar(trainer, accentColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      trainer.name.trim().isEmpty
                          ? 'Unnamed Trainer'
                          : trainer.name.trim(),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      SalaryPaymentController.formatTrainerSubtitle(trainer),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: accentColor,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 4),
                    AppText(
                      SalaryPaymentController.formatTrainerPhone(trainer),
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              if (callUri != null || msgUri != null) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (callUri != null)
                      _buildCircleActionButton(
                        icon: Icons.phone_outlined,
                        iconColor: AppColors.textPrimary,
                        backgroundColor: AppColors.background,
                        borderColor: AppColors.border,
                        onTap: () => _launchCall(trainer.phone),
                      ),
                    if (callUri != null && msgUri != null)
                      const SizedBox(width: 8),
                    if (msgUri != null)
                      _buildCircleActionButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: AppColors.successGreen,
                        backgroundColor: AppColors.successGreen.withAlpha(24),
                        borderColor: AppColors.successGreen,
                        onTap: () => _launchMessage(trainer),
                      ),
                  ],
                ),
              ],
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppColors.border, height: 1),
          ),
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: hasUpi ? accentColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppText(
                  SalaryPaymentController.formatTrainerUpiLabel(trainer),
                  fontSize: 13,
                  fontWeight: hasUpi ? FontWeight.w600 : FontWeight.w400,
                  color:
                      hasUpi ? AppColors.textPrimary : AppColors.textSecondary,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Call & Message compact circular icon button builder.
  Widget _buildCircleActionButton({
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }

  // Accent ring avatar builder supporting stored photo path or initials.
  Widget _buildAvatar(TrainerModel trainer, Color accentColor) {
    final photoPath = trainer.photoPath?.trim() ?? '';
    final initials = SalaryPaymentController.formatTrainerInitials(trainer);

    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.background,
        border: Border.all(color: accentColor, width: 2),
      ),
      child: ClipOval(
        child: photoPath.isNotEmpty
            ? Image.file(
                File(photoPath),
                cacheWidth: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppText(
                    initials,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : Center(
                child: AppText(
                  initials,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  // Current month Salary Payment status card (Register as Paid / Mark as Pending / Edit).
  Widget _buildSalaryPaymentCard(
    TrainerModel trainer,
    SalaryPaymentModel? record,
    Color accentColor,
  ) {
    final bool isPaid = record?.isPaid ?? false;
    final double displayAmount = (record != null && record.amount > 0)
        ? record.amount
        : trainer.salaryAmount;
    final Color statusColor =
        isPaid ? AppColors.successGreen : const Color(0xFFFFB300);
    final String statusText = isPaid ? 'PAID' : 'PENDING';
    final String monthLabel =
        SalaryPaymentController.formatMonthLabel(_monthKey);

    return AppCard(
      key: const Key('trainer_salary_payment_card'),
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: AppText(
                  'Salary Payment',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                key: const Key('salary_status_badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: AppText(
                  statusText,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppText(
            '$monthLabel Salary Payout',
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: AppColors.border, height: 1),
          ),
          _buildInfoRow(
            label: 'Salary Amount',
            value: displayAmount > 0
                ? SalaryPaymentController.formatAmountDisplay(displayAmount)
                : 'Not set',
            valueColor: isPaid ? AppColors.successGreen : AppColors.textPrimary,
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            label: 'Payment Mode',
            value: isPaid
                ? SalaryPaymentController.formatPaymentModeLabel(
                    record?.paymentMode ?? 'manual',
                  )
                : 'Not paid yet',
          ),
          if (isPaid && record?.paidAt != null) ...[
            const SizedBox(height: 10),
            _buildInfoRow(
              label: 'Paid On',
              value: SalaryPaymentController.formatDateDisplay(record!.paidAt!),
            ),
          ],
          if (record?.utrRef != null && record!.utrRef!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildInfoRow(
              label: 'UTR / Ref',
              value: record.utrRef!.trim(),
            ),
          ],
          if (record?.note != null && record!.note.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildInfoRow(
              label: 'Note',
              value: record.note.trim(),
            ),
          ],
          const SizedBox(height: 16),
          if (!isPaid) ...[
            AppButton(
              key: const Key('register_as_paid_btn'),
              text: 'Register as Paid',
              icon: Icons.check_circle_outline_rounded,
              height: 46,
              isOutlined: true,
              color: AppColors.successGreen,
              textColor: AppColors.successGreen,
              iconColor: AppColors.successGreen,
              onPressed: () => _handleRegisterAsPaid(trainer, record),
            ),
            const SizedBox(height: 10),
            AppButton(
              key: const Key('edit_payment_btn'),
              text: 'Edit Payment',
              icon: Icons.edit_outlined,
              height: 42,
              fontSize: 13,
              isOutlined: true,
              color: AppColors.border,
              textColor: AppColors.textSecondary,
              iconColor: accentColor,
              onPressed: () => _openPaymentScreen(trainer, isEditMode: true),
            ),
          ] else if (record != null) ...[
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    key: const Key('mark_as_pending_btn'),
                    text: 'Mark as Pending',
                    height: 44,
                    fontSize: 13,
                    isOutlined: true,
                    color: AppColors.errorRed,
                    textColor: AppColors.errorRed,
                    onPressed: () => _handleMarkAsPending(trainer, record),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    key: const Key('edit_payment_btn'),
                    text: 'Edit Payment',
                    icon: Icons.edit_outlined,
                    iconSize: 16,
                    height: 44,
                    fontSize: 13,
                    isOutlined: true,
                    color: AppColors.border,
                    textColor: AppColors.textPrimary,
                    iconColor: accentColor,
                    onPressed: () =>
                        _openPaymentScreen(trainer, isEditMode: true),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Key-value info row Salary Payment card-il align cheyyan.
  Widget _buildInfoRow({
    required String label,
    required String value,
    Color valueColor = AppColors.textPrimary,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          label,
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 12),
        Flexible(
          child: AppText(
            value,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  // Bottom fixed primary CTA button: Pay Trainer Salary.
  Widget _buildBottomBar(TrainerModel trainer, Color accentColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: AppButton(
        key: const Key('pay_trainer_salary_btn'),
        text: 'Pay Trainer Salary',
        icon: Icons.payments_outlined,
        color: accentColor,
        onPressed: () => _openPaymentScreen(trainer),
      ),
    );
  }
}
