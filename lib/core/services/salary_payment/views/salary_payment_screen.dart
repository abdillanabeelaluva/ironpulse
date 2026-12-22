import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../features/trainers/models/trainer_model.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../controllers/salary_payment_controller.dart';
import '../controllers/upi_intent_service.dart';
import '../models/salary_payment_model.dart';

// Trainer salary payout (Pay Mode: UPI ID UI illathe direct saved UPI launch, Edit Mode) screen UI.
class SalaryPaymentScreen extends StatefulWidget {
  final TrainerModel trainer;
  final String? monthKey;
  final SalaryPaymentController? controller;
  final bool isEditMode;

  const SalaryPaymentScreen({
    super.key,
    required this.trainer,
    this.monthKey,
    this.controller,
    this.isEditMode = false,
  });

  @override
  State<SalaryPaymentScreen> createState() => _SalaryPaymentScreenState();
}

class _SalaryPaymentScreenState extends State<SalaryPaymentScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final SalaryPaymentController _controller;
  late final bool _ownsController;
  late final String _monthKey;

  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _utrController;

  late TrainerModel _trainer;
  PaymentStatus _editStatus = PaymentStatus.pending;
  String _editMode = 'manual';
  DateTime _editPaidDate = DateTime.now();
  String? _amountError;
  bool _isSaving = false;
  bool _hasChanges = false;

  // Controllers initialize cheythu current month record load cheyyan.
  @override
  void initState() {
    super.initState();
    _trainer = widget.trainer;
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? SalaryPaymentController();
    _monthKey = (widget.monthKey != null && widget.monthKey!.trim().isNotEmpty)
        ? widget.monthKey!.trim()
        : SalaryPaymentController.currentMonthKey();

    _amountController = TextEditingController(
      text: _trainer.salaryAmount > 0
          ? SalaryPaymentController.formatEditableAmount(_trainer.salaryAmount)
          : '',
    );
    _noteController = TextEditingController(text: 'Monthly Salary');
    _utrController = TextEditingController();

    _amountController.addListener(_onAmountTextChanged);
    _loadInitialRecord();
  }

  // Amount type cheyyumpol bottom CTA button label-um Base chip highlight-um update cheyyan.
  void _onAmountTextChanged() {
    if (!mounted) return;
    setState(() {
      if (_amountError != null) _amountError = null;
    });
  }

  // Selected month payment record Hive-il ninnu load cheythu fields pre-fill cheyyan.
  Future<void> _loadInitialRecord() async {
    final record = await _controller.loadOrCreateForMonth(
      trainerId: _trainer.id,
      trainerName: _trainer.name,
      defaultAmount: _trainer.salaryAmount,
      monthKey: _monthKey,
    );
    if (!mounted) return;

    final resolvedAmount =
        record.amount > 0 ? record.amount : _trainer.salaryAmount;
    if (resolvedAmount > 0) {
      _amountController.text =
          SalaryPaymentController.formatEditableAmount(resolvedAmount);
    }
    _noteController.text =
        record.note.isNotEmpty ? record.note : 'Monthly Salary';
    _utrController.text = record.utrRef ?? '';
    setState(() {
      _editStatus = record.status;
      _editMode = record.paymentMode == 'upi' ? 'upi' : 'manual';
      _editPaidDate = record.paidAt ?? DateTime.now();
    });
  }

  // Screen close aakumpol ella TextEditingControllers-um dispose cheyyan.
  @override
  void dispose() {
    _amountController.removeListener(_onAmountTextChanged);
    _amountController.dispose();
    _noteController.dispose();
    _utrController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Quick-select real base salary chip tap cheyyumpol amount field fill cheyyan.
  void _applyBaseSalaryChip() {
    if (_trainer.salaryAmount <= 0) return;
    _amountController.text =
        SalaryPaymentController.formatEditableAmount(_trainer.salaryAmount);
    setState(() => _amountError = null);
  }

  // Current record object ready aakki tharan (null aanengil fallback draft).
  SalaryPaymentModel _activeRecordOrFallback(double amount) {
    final existing = _controller.currentRecord;
    if (existing != null) return existing;
    return SalaryPaymentModel(
      id: SalaryPaymentController.buildRecordId(_trainer.id, _monthKey),
      trainerId: _trainer.id,
      trainerName: _trainer.name,
      amount: amount,
      monthKey: _monthKey,
      note: _noteController.text.trim().isEmpty
          ? 'Monthly Salary'
          : _noteController.text.trim(),
      updatedAt: DateTime.now(),
    );
  }

  // Saved trainer UPI ID device clipboard-ilekk copy cheythu confirmation SnackBar kaanikkan.
  Future<void> _copyUpiIdToClipboard() async {
    final upi = _trainer.upiId?.trim() ?? '';
    if (!_controller.hasValidUpiId(upi)) return;
    await Clipboard.setData(ClipboardData(text: upi));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('UPI ID copied')),
      );
  }

  // Entered salary amount plain numeric string aayi clipboard-ilekk copy cheyyan.
  Future<void> _copyAmountToClipboard() async {
    final amountErr = _controller.validateAmount(_amountController.text);
    if (amountErr != null) {
      setState(() => _amountError = amountErr);
      return;
    }
    final amount = _controller.parseAmount(_amountController.text);
    final copyText = SalaryPaymentController.formatEditableAmount(amount);
    await Clipboard.setData(ClipboardData(text: copyText));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Amount copied (${SalaryPaymentController.formatAmountDisplay(amount)})',
          ),
        ),
      );
  }

  // Proceed to Pay tap: saved UPI ID check cheythu illenkil Add UPI dialog kaanikkan, undengil direct launch cheyyan.
  Future<void> _handleProceedToUpiPay() async {
    final amountErr = _controller.validateAmount(_amountController.text);
    setState(() => _amountError = amountErr);
    if (amountErr != null) return;

    final savedUpi = _trainer.upiId?.trim() ?? '';
    if (!_controller.hasValidUpiId(savedUpi)) {
      await _showMissingUpiDialog();
      return;
    }

    final amount = _controller.parseAmount(_amountController.text);
    final record = _activeRecordOrFallback(amount);
    final result = await _controller.initiateDirectUpiPayment(
      record: record,
      savedTrainerUpiId: savedUpi,
      amount: amount,
      note: _noteController.text.trim(),
    );
    if (!mounted) return;

    if (result.isSuccess) {
      _hasChanges = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Salary payment verified & registered as Paid'),
        ),
      );
      Navigator.pop(context, true);
      return;
    }

    if (result.needsManualConfirmation) {
      await _showPostUpiConfirmationDialog(amount: amount, result: result);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  // Trainer-nu saved UPI ID illathappol Edit Trainer-ilekk povanulla alert dialog kaanikkan.
  Future<void> _showMissingUpiDialog() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'UPI ID Not Added',
      message:
          '${_trainer.name} does not have a saved UPI ID yet. Add a UPI ID in Edit Trainer before paying via UPI.',
      confirmText: 'Add UPI ID',
      cancelText: 'Cancel',
      confirmColor: context.accentColor,
    );
    if (!mounted || !confirmed) return;

    final popped = await Navigator.pushNamed(
      context,
      AppRoutes.addTrainer,
      arguments: _trainer,
    );
    if (!mounted) return;
    if (popped is TrainerModel) {
      setState(() {
        _trainer = popped;
        if (_amountController.text.trim().isEmpty && popped.salaryAmount > 0) {
          _amountController.text =
              SalaryPaymentController.formatEditableAmount(popped.salaryAmount);
        }
      });
    }
  }

  // UPI app-il ninnu clear confirmation kittathappol user confirmation chodikkan.
  Future<void> _showPostUpiConfirmationDialog({
    required double amount,
    required UpiLaunchResult result,
  }) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Confirm UPI Transfer',
      message:
          '${result.message}\n\nAmount: ${SalaryPaymentController.formatAmountDisplay(amount)}',
      confirmText: 'Yes, Mark Paid',
      cancelText: 'Keep Pending',
      confirmColor: AppColors.successGreen,
    );
    if (!mounted || !confirmed) return;

    final record = _activeRecordOrFallback(amount);
    final utr = result.approvalRef.isNotEmpty
        ? result.approvalRef
        : (result.txnId.isNotEmpty ? result.txnId : _utrController.text.trim());
    await _controller.markAsPaid(
      record,
      amount: amount,
      note: _noteController.text.trim(),
      utrRef: utr,
      paymentMode: 'upi',
    );
    if (!mounted) return;

    _hasChanges = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Salary payment registered as Paid')),
    );
    Navigator.pop(context, true);
  }

  // Cash / external transfer vazhi manual aayi Paid register cheyyan.
  Future<void> _handleRegisterManualPaid() async {
    final amountErr = _controller.validateAmount(_amountController.text);
    setState(() => _amountError = amountErr);
    if (amountErr != null) return;

    final amount = _controller.parseAmount(_amountController.text);
    final formattedAmount = SalaryPaymentController.formatAmountDisplay(amount);
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Register as Paid Manually?',
      message:
          'Record $formattedAmount salary as Paid (Manual) for ${_trainer.name} for ${SalaryPaymentController.formatMonthLabel(_monthKey)}?',
      confirmText: 'Register Paid',
      cancelText: 'Cancel',
      confirmColor: AppColors.successGreen,
    );
    if (!mounted || !confirmed) return;

    setState(() => _isSaving = true);
    final record = _activeRecordOrFallback(amount);
    await _controller.markAsPaid(
      record,
      amount: amount,
      note: _noteController.text.trim(),
      utrRef: _utrController.text.trim(),
      paymentMode: 'manual',
    );
    if (!mounted) return;

    setState(() => _isSaving = false);
    _hasChanges = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$formattedAmount registered as Paid manually')),
    );
    Navigator.pop(context, true);
  }

  // Edit mode-il amount, note, status, mode, paidDate, UTR update cheythu save cheyyan.
  Future<void> _handleSaveEditedRecord() async {
    final amountErr = _controller.validateAmount(_amountController.text);
    setState(() => _amountError = amountErr);
    if (amountErr != null) return;

    final amount = _controller.parseAmount(_amountController.text);
    final formattedAmount = SalaryPaymentController.formatAmountDisplay(amount);
    final statusWord = _editStatus == PaymentStatus.paid ? 'Paid' : 'Pending';
    final modeLabel = SalaryPaymentController.formatPaymentModeLabel(_editMode);

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Save Payment Changes?',
      message:
          'Update ${SalaryPaymentController.formatMonthLabel(_monthKey)} salary record for ${_trainer.name} to $formattedAmount ($statusWord • $modeLabel)?',
      confirmText: 'Save Changes',
      cancelText: 'Cancel',
      confirmColor: context.accentColor,
    );
    if (!mounted || !confirmed) return;

    setState(() => _isSaving = true);
    final base = _activeRecordOrFallback(amount);
    final trimmedUtr = _utrController.text.trim();
    final updated = base.copyWith(
      amount: amount,
      note: _noteController.text.trim().isEmpty
          ? 'Monthly Salary'
          : _noteController.text.trim(),
      status: _editStatus,
      paymentMode: _editMode,
      utrRef: trimmedUtr.isEmpty ? null : trimmedUtr,
      clearUtrRef: trimmedUtr.isEmpty,
      paidAt: _editStatus == PaymentStatus.paid ? _editPaidDate : null,
      clearPaidAt: _editStatus == PaymentStatus.pending,
    );
    await _controller.updatePaymentRecord(updated);
    if (!mounted) return;

    setState(() => _isSaving = false);
    _hasChanges = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment record updated')),
    );
    Navigator.pop(context, true);
  }

  // Edit mode-il Paid Date pick cheyyan date picker open cheyyan.
  Future<void> _pickPaidDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _editPaidDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _editPaidDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = context.accentColor;

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _hasChanges);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final currentAmount =
                  _controller.parseAmount(_amountController.text);
              final ctaAmountLabel = currentAmount > 0
                  ? ' ${SalaryPaymentController.formatAmountDisplay(currentAmount)}'
                  : '';

              return Column(
                children: [
                  _buildHeader(accentColor),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTrainerSummaryCard(accentColor),
                            const SizedBox(height: 14),
                            _buildAmountInputCard(accentColor),
                            const SizedBox(height: 14),
                            _buildNoteInputCard(),
                            if (widget.isEditMode) ...[
                              const SizedBox(height: 14),
                              _buildEditOptionsCard(accentColor),
                            ],
                            const SizedBox(height: 14),
                            _buildSummaryBreakdownCard(accentColor),
                            if (_controller.lastUpiResult != null &&
                                !widget.isEditMode) ...[
                              const SizedBox(height: 14),
                              _buildUpiFeedbackCard(
                                _controller.lastUpiResult!,
                                currentAmount,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildBottomActionBar(accentColor, ctaAmountLabel),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // Circular back button-um title + dynamic subtitle-um ulla top bar.
  Widget _buildHeader(Color accentColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context, _hasChanges),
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
                AppText(
                  widget.isEditMode
                      ? 'Edit Salary Payment'
                      : 'Pay Trainer Salary',
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
                const SizedBox(height: 2),
                AppText(
                  _controller.payoutSubtitleFor(_monthKey),
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Compact trainer summary card (avatar, real name, role pill — UPI ID Pay Mode-il kaanikkilla).
  Widget _buildTrainerSummaryCard(Color accentColor) {
    final roleLabel = _trainer.trainerType == 'PT' ? 'PT Coach' : 'Coach';
    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          _buildTrainerAvatar(accentColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  _trainer.name.trim().isEmpty
                      ? 'Unnamed Trainer'
                      : _trainer.name.trim(),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  maxLines: 1,
                ),
                const SizedBox(height: 4),
                AppText(
                  SalaryPaymentController.formatTrainerPhone(_trainer),
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor.withAlpha(24),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accentColor),
            ),
            child: AppText(
              roleLabel,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }

  // Accent ring circular avatar builder.
  Widget _buildTrainerAvatar(Color accentColor) {
    final photoPath = _trainer.photoPath?.trim() ?? '';
    final initials = SalaryPaymentController.formatTrainerInitials(_trainer);

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.background,
        border: Border.all(color: accentColor, width: 1.8),
      ),
      child: ClipOval(
        child: photoPath.isNotEmpty
            ? Image.file(
                File(photoPath),
                cacheWidth: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: AppText(
                    initials,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : Center(
                child: AppText(
                  initials,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  // Accent-bordered prominent salary amount input card + optional single Base salary chip.
  Widget _buildAmountInputCard(Color accentColor) {
    final baseSalary = _trainer.salaryAmount;
    final currentParsed = _controller.parseAmount(_amountController.text);
    final isBaseSelected = baseSalary > 0 && currentParsed == baseSalary;

    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            'Enter Salary Amount (\u20B9)',
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _amountError != null ? AppColors.errorRed : accentColor,
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                AppText(
                  '\u20B9',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('salary_amount_field'),
                    controller: _amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      hintText: '0',
                      hintStyle: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_amountError != null) ...[
            const SizedBox(height: 8),
            AppText(
              _amountError!,
              fontSize: 12,
              color: AppColors.errorRed,
            ),
          ],
          if (baseSalary > 0) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _applyBaseSalaryChip,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isBaseSelected
                      ? accentColor.withAlpha(28)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isBaseSelected ? accentColor : AppColors.border,
                  ),
                ),
                child: AppText(
                  '${SalaryPaymentController.formatAmountDisplay(baseSalary)} Base',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isBaseSelected ? accentColor : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Optional payment note field card (UPI ID input intentionally excluded from Payment Screen).
  Widget _buildNoteInputCard() {
    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: AppTextField(
        key: const Key('salary_note_field'),
        label: 'Note (Optional)',
        hint: 'Monthly Salary',
        controller: _noteController,
        prefixIcon: Icons.notes_rounded,
      ),
    );
  }

  // Edit mode-il Status, Mode, Paid Date, UTR / Ref update cheyyanulla card.
  Widget _buildEditOptionsCard(Color accentColor) {
    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            'Payment Record Status',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoicePill(
                  label: 'Pending',
                  isSelected: _editStatus == PaymentStatus.pending,
                  selectedColor: accentColor,
                  onTap: () =>
                      setState(() => _editStatus = PaymentStatus.pending),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildChoicePill(
                  label: 'Paid',
                  isSelected: _editStatus == PaymentStatus.paid,
                  selectedColor: AppColors.successGreen,
                  onTap: () => setState(() => _editStatus = PaymentStatus.paid),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const AppText(
            'Payment Mode',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildChoicePill(
                  label: 'UPI',
                  isSelected: _editMode == 'upi',
                  selectedColor: accentColor,
                  onTap: () => setState(() => _editMode = 'upi'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildChoicePill(
                  label: 'Manual',
                  isSelected: _editMode == 'manual',
                  selectedColor: accentColor,
                  onTap: () => setState(() => _editMode = 'manual'),
                ),
              ),
            ],
          ),
          if (_editStatus == PaymentStatus.paid) ...[
            const SizedBox(height: 16),
            const AppText(
              'Paid Date',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickPaidDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: accentColor,
                    ),
                    const SizedBox(width: 10),
                    AppText(
                      SalaryPaymentController.formatDateDisplay(_editPaidDate),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    const Spacer(),
                    const AppText(
                      'Change',
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          AppTextField(
            key: const Key('salary_utr_field'),
            label: 'UTR / Transaction Reference (Optional)',
            hint: 'e.g. Transaction ID or Cash receipt no.',
            controller: _utrController,
            prefixIcon: Icons.receipt_long_outlined,
          ),
        ],
      ),
    );
  }

  // Reusable choice pill widget (Edit mode status & mode selectors-nu).
  Widget _buildChoicePill({
    required String label,
    required bool isSelected,
    required Color selectedColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? selectedColor.withAlpha(28)
              : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? selectedColor : AppColors.border,
          ),
        ),
        child: Center(
          child: AppText(
            label,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isSelected ? selectedColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  // Reusable Copy UPI ID & Copy Amount fallback UI block build cheyyan.
  Widget _buildCopyFallbackSection({
    required bool hasValidUpi,
    Key? copyUpiKey,
    Key? copyAmountKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppText(
          'If your UPI app blocks direct links, copy & pay manually inside GPay/PhonePe',
          fontSize: 11.5,
          color: AppColors.textSecondary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (hasValidUpi) ...[
              Expanded(
                child: AppButton(
                  key: copyUpiKey,
                  text: 'Copy UPI ID',
                  icon: Icons.copy_rounded,
                  height: 38,
                  fontSize: 12.5,
                  iconSize: 15,
                  borderRadius: 10,
                  isOutlined: true,
                  color: AppColors.border,
                  textColor: AppColors.textPrimary,
                  iconColor: context.accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: _copyUpiIdToClipboard,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: AppButton(
                key: copyAmountKey,
                text: 'Copy Amount',
                icon: Icons.currency_rupee_rounded,
                height: 38,
                fontSize: 12.5,
                iconSize: 15,
                borderRadius: 10,
                isOutlined: true,
                color: AppColors.border,
                textColor: AppColors.textPrimary,
                iconColor: context.accentColor,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                onPressed: _copyAmountToClipboard,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Monthly base-um Pay Via summary info card (no UPI ID value revealed on Pay screen).
  Widget _buildSummaryBreakdownCard(Color accentColor) {
    final baseSalary = _trainer.salaryAmount;
    final record = _controller.currentRecord;
    final hasValidUpi = _controller.hasValidUpiId(_trainer.upiId);
    final statusText = (record?.isPaid ?? false) ? 'Paid' : 'Pending';
    final statusColor =
        (record?.isPaid ?? false) ? AppColors.successGreen : accentColor;

    return AppCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppText(
                'Monthly Base',
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              AppText(
                baseSalary > 0
                    ? SalaryPaymentController.formatAmountDisplay(baseSalary)
                    : 'Not set',
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppText(
                'Month Status',
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              AppText(
                '${SalaryPaymentController.formatMonthLabel(_monthKey)} • $statusText',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppColors.border, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppText(
                'Pay Via',
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              Flexible(
                child: AppText(
                  widget.isEditMode
                      ? SalaryPaymentController.formatPaymentModeLabel(
                          _editMode,
                        )
                      : 'UPI Apps (GPay / PhonePe / Paytm)',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          if (!widget.isEditMode) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: AppColors.border, height: 1),
            ),
            _buildCopyFallbackSection(
              hasValidUpi: hasValidUpi,
              copyUpiKey: const Key('copy_upi_id_btn'),
              copyAmountKey: const Key('copy_amount_btn'),
            ),
          ],
        ],
      ),
    );
  }

  // Honest post-UPI feedback card (never auto-marks unknown/cancelled returns as Paid).
  Widget _buildUpiFeedbackCard(UpiLaunchResult result, double amount) {
    final bool isSuccess = result.isSuccess;
    final bool needsConfirm = result.needsManualConfirmation;
    final bool hasValidUpi = _controller.hasValidUpiId(_trainer.upiId);
    final Color tone = isSuccess
        ? AppColors.successGreen
        : (needsConfirm ? const Color(0xFFFFB300) : AppColors.errorRed);

    return AppCard(
      borderRadius: 16,
      borderColor: tone,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSuccess
                    ? Icons.check_circle_rounded
                    : (needsConfirm
                        ? Icons.help_outline_rounded
                        : Icons.info_outline_rounded),
                color: tone,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppText(
                  isSuccess ? 'Payment Successful' : 'UPI Return Status',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppText(
            result.message,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
          if (!isSuccess) ...[
            const SizedBox(height: 12),
            _buildCopyFallbackSection(
              hasValidUpi: hasValidUpi,
              copyUpiKey: const Key('fallback_copy_upi_id_btn'),
              copyAmountKey: const Key('fallback_copy_amount_btn'),
            ),
          ],
          if (needsConfirm && amount > 0) ...[
            const SizedBox(height: 12),
            AppButton(
              text: 'Confirm & Register as Paid',
              icon: Icons.verified_rounded,
              height: 42,
              fontSize: 13,
              color: AppColors.successGreen,
              onPressed: () =>
                  _showPostUpiConfirmationDialog(amount: amount, result: result),
            ),
          ],
          const SizedBox(height: 8),
          AppButton(
            text: 'Back to Trainer Details',
            height: 40,
            fontSize: 13,
            isOutlined: true,
            color: AppColors.border,
            textColor: AppColors.textSecondary,
            onPressed: () => Navigator.pop(context, _hasChanges),
          ),
        ],
      ),
    );
  }

  // Bottom fixed CTA buttons bar.
  Widget _buildBottomActionBar(Color accentColor, String ctaAmountLabel) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isEditMode)
            AppButton(
              key: const Key('save_payment_changes_btn'),
              text: 'Save Payment Changes',
              icon: Icons.save_rounded,
              color: accentColor,
              isLoading: _isSaving,
              onPressed: _isSaving ? null : _handleSaveEditedRecord,
            )
          else ...[
            AppButton(
              key: const Key('proceed_upi_pay_btn'),
              text: 'Proceed to Pay$ctaAmountLabel',
              icon: Icons.arrow_forward_rounded,
              color: accentColor,
              isLoading: _controller.isLaunchingUpi,
              onPressed: _controller.isLaunchingUpi || _isSaving
                  ? null
                  : _handleProceedToUpiPay,
            ),
            const SizedBox(height: 10),
            AppButton(
              key: const Key('register_manual_paid_btn'),
              text: 'Register as Paid Manually',
              icon: Icons.check_circle_outline_rounded,
              height: 46,
              isOutlined: true,
              color: AppColors.border,
              textColor: AppColors.textPrimary,
              iconColor: AppColors.successGreen,
              isLoading: _isSaving,
              onPressed: _controller.isLaunchingUpi || _isSaving
                  ? null
                  : _handleRegisterManualPaid,
            ),
          ],
        ],
      ),
    );
  }
}
