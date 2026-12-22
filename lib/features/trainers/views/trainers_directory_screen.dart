import 'package:flutter/material.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/trainers/controllers/trainer_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';

// TrainerController-umayi TrainersDirectoryView connect cheyyunna stateful directory screen.
class TrainersDirectoryScreen extends StatefulWidget {
  final TrainerController? controller;

  const TrainersDirectoryScreen({super.key, this.controller});

  // TrainersDirectoryScreen-inu controller lifecycle manage cheyyan state object create cheyyan.
  @override
  State<TrainersDirectoryScreen> createState() =>
      _TrainersDirectoryScreenState();
}

// TrainersDirectoryScreen state, trash actions, soft-delete confirmation enniva manage cheyyunna class.
class _TrainersDirectoryScreenState extends State<TrainersDirectoryScreen> {
  late final TrainerController _controller;
  late final bool _ownsController;

  // Screen open aakumpol TrainerController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TrainerController();
  }

  // Screen close aakumpol internally create cheytha controller dispose cheyyan.
  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  // Action result feedback user-inu bottom SnackBar vazhi kaanikkan.
  void _showSnackBar(BuildContext messengerContext, String message) {
    ScaffoldMessenger.of(messengerContext)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.cardSurface,
          content: AppText(message),
        ),
      );
  }

  // Card long-press cheyyumpol ConfirmDialog kaanichu soft-delete & Undo SnackBar nadathan.
  Future<void> _handleSoftDelete(TrainerModel trainer) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Move to Trash?',
      message:
          'Move ${trainer.name} to Trash? You can restore them anytime.',
      confirmText: 'Move to Trash',
      confirmColor: AppColors.errorRed,
    );
    if (!confirmed || !mounted) return;

    await _controller.softDeleteTrainer(trainer.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.cardSurface,
          content: AppText('${trainer.name} moved to Trash'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: context.accentColor,
            onPressed: () {
              _controller.restoreTrainer(trainer.id);
            },
          ),
        ),
      );
  }

  // Trash icon tap cheyyumpol soft-deleted trainers restore / permanently delete sheet kaanikkan.
  Future<void> _handleTrashTap() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.of(sheetContext).size.height * 0.72;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (listContext, _) {
                final deleted = _controller.deletedTrainers;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            color: AppColors.errorRed,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: AppText(
                              'Trash Archive',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          AppText(
                            '${deleted.length} Removed',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (deleted.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_sweep_outlined,
                                color: AppColors.textSecondary,
                                size: 32,
                              ),
                              SizedBox(height: 10),
                              AppText(
                                'Trash is empty',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 4),
                              AppText(
                                'Long press any trainer card to move it to Trash.',
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount: deleted.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (itemContext, index) {
                              final trainer = deleted[index];
                              final salaryText = _controller
                                  .formatSalaryAmount(trainer.salaryAmount);
                              return AppCard(
                                borderRadius: 14,
                                color: AppColors.background,
                                borderColor: AppColors.border,
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          AppText(
                                            trainer.name.trim().isEmpty
                                                ? 'Unnamed Trainer'
                                                : trainer.name,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            maxLines: 1,
                                          ),
                                          const SizedBox(height: 3),
                                          AppText(
                                            '${trainer.trainerType} • ${trainer.shift} Shift • \u20B9$salaryText',
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                            maxLines: 1,
                                          ),
                                          if (trainer.phone
                                              .trim()
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            AppText(
                                              trainer.phone,
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                              maxLines: 1,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AppCard(
                                      borderRadius: 10,
                                      color: const Color(0x1A22C55E),
                                      borderColor: AppColors.successGreen,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      onTap: () async {
                                        await _controller
                                            .restoreTrainer(trainer.id);
                                        if (!mounted) return;
                                        _showSnackBar(
                                          context,
                                          '${trainer.name} restored',
                                        );
                                      },
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.restore,
                                            size: 16,
                                            color: AppColors.successGreen,
                                          ),
                                          SizedBox(width: 4),
                                          AppText(
                                            'Restore',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.successGreen,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AppCard(
                                      width: 34,
                                      height: 34,
                                      borderRadius: 10,
                                      color: const Color(0x1AEF4444),
                                      borderColor: AppColors.errorRed,
                                      padding: EdgeInsets.zero,
                                      onTap: () async {
                                        final confirmed =
                                            await ConfirmDialog.show(
                                          itemContext,
                                          title: 'Delete Permanently?',
                                          message:
                                              'Permanently delete ${trainer.name}? This cannot be undone.',
                                          confirmText: 'Delete',
                                          confirmColor: AppColors.errorRed,
                                        );
                                        if (!confirmed || !mounted) return;
                                        await _controller
                                            .permanentlyDeleteTrainer(
                                          trainer.id,
                                        );
                                        if (!mounted) return;
                                        _showSnackBar(
                                          context,
                                          '${trainer.name} permanently deleted',
                                        );
                                      },
                                      child: const Center(
                                        child: Icon(
                                          Icons.delete_forever_outlined,
                                          size: 18,
                                          color: AppColors.errorRed,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // Oru TrainerModel record-ne shared AppCard directory row aakki build cheyyan.
  Widget _buildTrainerCard(TrainerModel trainer) {
    final Color statusColor = trainer.isSalaryPaid
        ? AppColors.successGreen
        : AppColors.primaryOrange;
    final int clientCount = _controller.clientCountFor(trainer);
    final String salaryText =
        _controller.formatSalaryAmount(trainer.salaryAmount);

    return AppCard(
      key: ValueKey<String>(trainer.id),
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      title: trainer.name,
      subtitle:
          '${trainer.trainerType} • $clientCount Clients • \u20B9$salaryText',
      detailText: trainer.phone,
      avatarPath: trainer.photoPath,
      avatarRingColor: statusColor,
      statusLabel: trainer.isSalaryPaid ? 'Paid' : 'Pending',
      statusColor: statusColor,
      showEditButton: true,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.trainerDetail,
        arguments: trainer.id,
      ),
      onEditTap: () async {
        await Navigator.pushNamed(
          context,
          AppRoutes.addTrainer,
          arguments: trainer,
        );
        if (!mounted) return;
        _controller.refresh();
      },
      onLongPress: () => _handleSoftDelete(trainer),
    );
  }

  // TrainerController live changes listen cheythu TrainersDirectoryView render cheyyan.
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final trainers = _controller.filteredTrainers;
        final activeTabCount = _controller.selectedTabIndex == 0
            ? _controller.ptCount
            : _controller.normalCount;
        final isFilteredEmpty = activeTabCount > 0 && trainers.isEmpty;

        return TrainersDirectoryView(
          ptCount: _controller.ptCount,
          normalCount: _controller.normalCount,
          removedCount: _controller.deletedCount,
          selectedTabIndex: _controller.selectedTabIndex,
          selectedFilterIndex: _controller.selectedFilterIndex,
          emptyTitle:
              isFilteredEmpty ? 'No matching trainers' : 'No trainers added yet',
          emptySubtitle: isFilteredEmpty
              ? 'Try clearing search or selecting another filter'
              : 'Tap the add button above to add a trainer',
          onBackTap: () => Navigator.maybePop(context),
          onTrashTap: _handleTrashTap,
          onAddTap: () async {
            await Navigator.pushNamed(context, AppRoutes.addTrainer);
            if (!mounted) return;
            _controller.refresh();
          },
          onTabChanged: _controller.setTab,
          onSearchChanged: _controller.setSearchQuery,
          onFilterChanged: _controller.setFilterIndex,
          trainers: trainers.map(_buildTrainerCard).toList(),
        );
      },
    );
  }
}

// Trainers Directory screen-inte pure stateless presentation UI widget.
class TrainersDirectoryView extends StatelessWidget {
  static const List<String> _filterLabels = [
    'All',
    'Salary Paid',
    'Salary Pending',
    'Morning Shift',
    'Evening Shift',
  ];

  final int ptCount;
  final int normalCount;
  final int removedCount;
  final int selectedTabIndex;
  final int selectedFilterIndex;
  final String emptyTitle;
  final String emptySubtitle;
  final List<Widget> trainers;
  final VoidCallback? onBackTap;
  final VoidCallback? onTrashTap;
  final VoidCallback? onAddTap;
  final ValueChanged<int>? onTabChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<int>? onFilterChanged;

  const TrainersDirectoryView({
    super.key,
    this.ptCount = 0,
    this.normalCount = 0,
    this.removedCount = 0,
    this.selectedTabIndex = 0,
    this.selectedFilterIndex = 0,
    this.emptyTitle = 'No trainers added yet',
    this.emptySubtitle = 'Tap the add button above to add a trainer',
    this.trainers = const [],
    this.onBackTap,
    this.onTrashTap,
    this.onAddTap,
    this.onTabChanged,
    this.onSearchChanged,
    this.onFilterChanged,
  });

  // Existing theme-um AppCard/AppText widgets-um reuse cheythu Trainers Directory UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    final int totalCoaches = ptCount + normalCount;
    final String subtitle =
        '$ptCount PT • $normalCount Normal ($totalCoaches Coaches)';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: _TrainersDirectoryHeader(
                subtitle: subtitle,
                removedCount: removedCount,
                onBackTap: onBackTap,
                onTrashTap: onTrashTap,
                onAddTap: onAddTap,
              ),
            ),
            _TrainersTabHeader(
              ptCount: ptCount,
              normalCount: normalCount,
              selectedTabIndex: selectedTabIndex,
              onTabChanged: onTabChanged,
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _TrainersSearchField(onChanged: onSearchChanged),
            ),
            const SizedBox(height: 12),
            _TrainersFilterChipsRow(
              filterLabels: _filterLabels,
              selectedFilterIndex: selectedFilterIndex,
              onFilterChanged: onFilterChanged,
            ),
            const SizedBox(height: 14),
            Expanded(
              child: trainers.isEmpty
                  ? _EmptyTrainersState(
                      title: emptyTitle,
                      subtitle: emptySubtitle,
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: trainers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => trainers[index],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainersDirectoryHeader extends StatelessWidget {
  final String subtitle;
  final int removedCount;
  final VoidCallback? onBackTap;
  final VoidCallback? onTrashTap;
  final VoidCallback? onAddTap;

  const _TrainersDirectoryHeader({
    required this.subtitle,
    required this.removedCount,
    this.onBackTap,
    this.onTrashTap,
    this.onAddTap,
  });

  // AppCard circular buttons-um AppText title/subtitle-um upayogichu header build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppCard(
          width: 38,
          height: 38,
          borderRadius: 19,
          color: AppColors.cardSurface,
          borderColor: AppColors.border,
          padding: EdgeInsets.zero,
          onTap: onBackTap ?? () {},
          child: const Center(
            child: Icon(
              Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const AppText(
                'Trainers Directory',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
              const SizedBox(height: 2),
              AppText(
                subtitle,
                fontSize: 11.5,
                color: AppColors.textSecondary,
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: [
            AppCard(
              width: 38,
              height: 38,
              borderRadius: 19,
              color: AppColors.cardSurface,
              borderColor: AppColors.border,
              padding: EdgeInsets.zero,
              onTap: onTrashTap ?? () {},
              child: Center(
                child: Icon(
                  Icons.delete_outline,
                  color: removedCount > 0
                      ? AppColors.errorRed
                      : AppColors.textSecondary,
                  size: 18,
                ),
              ),
            ),
            if (removedCount > 0)
              Positioned(
                top: -2,
                right: -2,
                child: IgnorePointer(
                  child: AppCard(
                    borderRadius: 99,
                    color: AppColors.errorRed,
                    borderColor: AppColors.background,
                    borderWidth: 1.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    child: AppText(
                      removedCount > 99 ? '99+' : '$removedCount',
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        AppCard(
          width: 38,
          height: 38,
          borderRadius: 19,
          color: Theme.of(context).colorScheme.primary,
          borderColor: Theme.of(context).colorScheme.primary,
          borderWidth: 0,
          padding: EdgeInsets.zero,
          onTap: onAddTap ?? () {},
          child: const Center(
            child: Icon(
              Icons.person_add_alt_1,
              color: AppColors.background,
              size: 19,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrainersTabHeader extends StatelessWidget {
  final int ptCount;
  final int normalCount;
  final int selectedTabIndex;
  final ValueChanged<int>? onTabChanged;

  const _TrainersTabHeader({
    required this.ptCount,
    required this.normalCount,
    required this.selectedTabIndex,
    this.onTabChanged,
  });

  // PT Trainers & Normal pure stateless 2-tab header build cheyyan.
  @override
  Widget build(BuildContext context) {
    final bool isPtSelected = selectedTabIndex == 0;
    final Color accentColor = Theme.of(context).colorScheme.primary;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.seasonColors.borderHighlight,
            width: 1,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => onTabChanged?.call(0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 8,
                    ),
                    child: AppText(
                      'PT Trainers ($ptCount)',
                      fontSize: 13.5,
                      fontWeight:
                          isPtSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isPtSelected
                          ? accentColor
                          : AppColors.textSecondary,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => onTabChanged?.call(1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 8,
                    ),
                    child: AppText(
                      'Normal ($normalCount)',
                      fontSize: 13.5,
                      fontWeight:
                          !isPtSelected ? FontWeight.w700 : FontWeight.w500,
                      color: !isPtSelected
                          ? accentColor
                          : AppColors.textSecondary,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment:
                isPtSelected ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainersSearchField extends StatelessWidget {
  final ValueChanged<String>? onChanged;

  const _TrainersSearchField({this.onChanged});

  // Active ThemeData inputDecorationTheme reuse cheythu rounded dark search TextField build cheyyan.
  @override
  Widget build(BuildContext context) {
    final themeDecoration =
        Theme.of(context).extension<SeasonThemeColors>() != null
            ? Theme.of(context).inputDecorationTheme
            : AppTheme.darkTheme.inputDecorationTheme;

    return TextField(
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
      decoration: const InputDecoration(
        hintText: 'Search trainers by name or phone...',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        prefixIcon: Icon(
          Icons.search,
          color: AppColors.textSecondary,
          size: 20,
        ),
      ).applyDefaults(themeDecoration),
    );
  }
}

class _TrainersFilterChipsRow extends StatelessWidget {
  final List<String> filterLabels;
  final int selectedFilterIndex;
  final ValueChanged<int>? onFilterChanged;

  const _TrainersFilterChipsRow({
    required this.filterLabels,
    required this.selectedFilterIndex,
    this.onFilterChanged,
  });

  // Existing AppCard, AppText reuse cheythu horizontally scrollable filter pills build cheyyan.
  @override
  Widget build(BuildContext context) {
    final accentColor = Theme.of(context).colorScheme.primary;
    final seasonColors = context.seasonColors;

    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (int index = 0; index < filterLabels.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              AppCard(
                borderRadius: 20,
                color: selectedFilterIndex == index
                    ? accentColor
                    : seasonColors.cardTint,
                borderColor: selectedFilterIndex == index
                    ? accentColor
                    : seasonColors.borderHighlight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                onTap: () => onFilterChanged?.call(index),
                child: AppText(
                  filterLabels[index],
                  fontSize: 12,
                  fontWeight: selectedFilterIndex == index
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: selectedFilterIndex == index
                      ? AppColors.background
                      : AppColors.textSecondary,
                  maxLines: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Trainers list empty aakumpol kaanikkanulla placeholder state widget.
class _EmptyTrainersState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyTrainersState({
    this.title = 'No trainers added yet',
    this.subtitle = 'Tap the add button above to add a trainer',
  });

  // AppCard-um AppText-um reuse cheythu empty trainers placeholder build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppCard(
              width: 64,
              height: 64,
              borderRadius: 32,
              color: AppColors.cardSurface,
              borderColor: AppColors.border,
              padding: EdgeInsets.zero,
              child: const Center(
                child: Icon(
                  Icons.groups_outlined,
                  color: AppColors.textSecondary,
                  size: 30,
                ),
              ),
            ),
            const SizedBox(height: 14),
            AppText(
              title,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            AppText(
              subtitle,
              fontSize: 12.5,
              color: AppColors.textSecondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
