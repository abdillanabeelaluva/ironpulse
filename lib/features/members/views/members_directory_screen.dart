import 'package:flutter/material.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/members/controllers/members_directory_controller.dart';
import 'package:ironpulse/features/members/models/member_model.dart';

class MembersDirectoryScreen extends StatefulWidget {
  final bool isPickerMode;
  final String? pickerTitle;

  // Normal directory mode-um optional member picker mode-um support cheyyunna constructor.
  const MembersDirectoryScreen({
    super.key,
    this.isPickerMode = false,
    this.pickerTitle,
  });

  // Members Directory screen-inu controller manage cheyyunna state object create cheyyan.
  @override
  State<MembersDirectoryScreen> createState() => _MembersDirectoryScreenState();
}

class _MembersDirectoryScreenState extends State<MembersDirectoryScreen> {
  static const Color _bgDark = Color(0xFF121215);
  static const Color _cardDark = Color(0xFF1C1C22);
  static const Color _circleDark = Color(0xFF23232A);
  static const Color _mutedAmber = Color(0xFFD4A24C);

  late final MembersDirectoryController _controller;

  // Screen open aakumpol MembersDirectoryController initialize cheyyan.
  @override
  void initState() {
    super.initState();
    _controller = MembersDirectoryController();
  }

  // Screen close aakumpol MembersDirectoryController dispose cheyyan.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Controller-ile status enum UI badge color aakki map cheyyan.
  Color _badgeColor(MemberBadgeStatus status) {
    switch (status) {
      case MemberBadgeStatus.expired:
        return AppColors.errorRed;
      case MemberBadgeStatus.expiring:
        return AppColors.primaryOrange;
      case MemberBadgeStatus.active:
        return AppColors.successGreen;
    }
  }

  // Long-press cheyyumpol confirmation popup kaanichu controller vazhi soft-delete & Undo run cheyyan.
  Future<void> _handleSoftDelete(
    BuildContext context,
    MemberModel member,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Remove Member?',
      message:
          'Move ${member.name} to Removed Members? You can restore them anytime.',
      confirmText: 'Remove',
      confirmColor: AppColors.errorRed,
    );
    if (!confirmed || !context.mounted) return;

    final previousMap = await _controller.softDeleteMember(member);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _cardDark,
          content: AppText('${member.name} moved to Removed Members'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: context.accentColor,
            onPressed: () {
              _controller.undoRemove(member.id, previousMap);
            },
          ),
        ),
      );
  }

  // Oru tab page-inu vendiya member list allengil empty placeholder card build cheyyan.
  Widget _buildTabPage(BuildContext context, int tabIndex) {
    final tabList = _controller.listForTab(tabIndex);
    final tabEmpty = _controller.isTabEmptyFor(tabIndex);

    if (tabList.isEmpty) {
      return KeyedSubtree(
        key: ValueKey<int>(tabIndex),
        child: ListView(
          key: PageStorageKey<String>('members_tab_empty_$tabIndex'),
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          children: [
            if (tabEmpty)
              MemberDirectoryCard(
                initials: '--',
                title: widget.isPickerMode
                    ? 'No members available'
                    : 'No member added',
                subtitle: 'No active plan or trainer assigned',
                detailText: widget.isPickerMode
                    ? 'Add a member first to select'
                    : 'Tap + button above to add a member',
                statusLabel: 'No Data',
                statusColor: _mutedAmber,
                isPlaceholder: true,
                showEditButton: !widget.isPickerMode,
                onTap: widget.isPickerMode
                    ? null
                    : () => Navigator.pushNamed(context, AppRoutes.addMember),
                onEdit: widget.isPickerMode
                    ? null
                    : () => Navigator.pushNamed(context, AppRoutes.addMember),
              )
            else
              MemberDirectoryCard(
                initials: '--',
                title: 'No members found',
                subtitle: 'No members match your search or filter',
                detailText: 'Try clearing search or selecting All',
                statusLabel: '0 Matches',
                statusColor: AppColors.textSecondary,
                isPlaceholder: true,
                showEditButton: !widget.isPickerMode,
                onTap: _controller.clearSearch,
                onEdit: widget.isPickerMode ? null : _controller.clearSearch,
              ),
          ],
        ),
      );
    }

    return KeyedSubtree(
      key: ValueKey<int>(tabIndex),
      child: ListView.separated(
        key: PageStorageKey<String>('members_tab_list_$tabIndex'),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        itemCount: tabList.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final member = tabList[index];
          final daysLeft = _controller.daysUntilExpiry(member);
          final badge = _controller.resolveStatusBadge(daysLeft);

          return MemberDirectoryCard(
            key: ValueKey<String>(member.id),
            initials: _controller.buildInitials(member.name),
            title: member.name,
            subtitle: _controller.resolveSubtitle(member),
            detailText: member.phone,
            statusLabel: badge.label,
            statusColor: _badgeColor(badge.status),
            showEditButton: !widget.isPickerMode,
            onTap: () {
              if (widget.isPickerMode) {
                Navigator.pop(context, member);
                return;
              }
              Navigator.pushNamed(
                context,
                AppRoutes.memberDetail,
                arguments: member.id,
              );
            },
            onLongPress: widget.isPickerMode
                ? null
                : () => _handleSoftDelete(context, member),
            onEdit: widget.isPickerMode
                ? null
                : () => Navigator.pushNamed(
                      context,
                      AppRoutes.addMember,
                      arguments: member.id,
                    ),
          );
        },
      ),
    );
  }

  // Controller-il ninnum varunna state listen cheythu Members Directory UI build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: _DirectoryHeader(
                    circleColor: _circleDark,
                    title: widget.isPickerMode
                        ? (widget.pickerTitle ?? 'Select Member')
                        : 'Members Directory',
                    subtitle: _controller.headerSubtitle,
                    removedCount: _controller.removedCount,
                    showActions: !widget.isPickerMode,
                    onBackTap: () => Navigator.maybePop(context),
                    onRemovedTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.removedMembers,
                    ),
                    onAddTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.addMember,
                    ),
                  ),
                ),
                _CategoryTabsRow(
                  ptCount: _controller.ptCount,
                  normalCount: _controller.normalCount,
                  selectedIndex: _controller.selectedTabIndex,
                  pageController: _controller.pageController,
                  onTabChanged: _controller.setTab,
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _DirectorySearchBar(
                    controller: _controller.searchController,
                    fillColor: _cardDark,
                    hintText: _controller.searchHint,
                    onChanged: _controller.onSearchChanged,
                    onClear: _controller.clearSearch,
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (int index = 0;
                          index < _controller.filterLabels.length;
                          index++) ...[
                        if (index > 0) const SizedBox(width: 8),
                        AppCard(
                          borderRadius: 20,
                          color: _controller.selectedFilterIndex == index
                              ? context.accentColor
                              : _cardDark,
                          borderColor: _controller.selectedFilterIndex == index
                              ? context.accentColor
                              : context.seasonColors.borderHighlight,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          onTap: () => _controller.setFilter(index),
                          child: AppText(
                            _controller.filterLabels[index],
                            fontSize: 12,
                            fontWeight: _controller.selectedFilterIndex == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _controller.selectedFilterIndex == index
                                ? _bgDark
                                : AppColors.textSecondary,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: PageView.builder(
                    controller: _controller.pageController,
                    allowImplicitScrolling: true,
                    physics: const BouncingScrollPhysics(
                      parent: PageScrollPhysics(),
                    ),
                    onPageChanged: _controller.onPageChanged,
                    itemCount: 2,
                    itemBuilder: _buildTabPage,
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

class _DirectoryHeader extends StatelessWidget {
  final Color circleColor;
  final String title;
  final String subtitle;
  final int removedCount;
  final bool showActions;
  final VoidCallback onBackTap;
  final VoidCallback onRemovedTap;
  final VoidCallback onAddTap;

  const _DirectoryHeader({
    required this.circleColor,
    required this.title,
    required this.subtitle,
    required this.removedCount,
    this.showActions = true,
    required this.onBackTap,
    required this.onRemovedTap,
    required this.onAddTap,
  });

  // Back button, live member counts header, optional removed archive & add buttons build cheyyan.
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
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppText(
                title,
                fontSize: 17,
                fontWeight: FontWeight.w700,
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
        if (showActions) ...[
          AppCard(
            width: 38,
            height: 38,
            borderRadius: 19,
            color: circleColor,
            padding: EdgeInsets.zero,
            onTap: onRemovedTap,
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
          const SizedBox(width: 8),
          AppCard(
            width: 38,
            height: 38,
            borderRadius: 19,
            color: Theme.of(context).colorScheme.primary,
            borderColor: Theme.of(context).colorScheme.primary,
            borderWidth: 0,
            padding: EdgeInsets.zero,
            onTap: onAddTap,
            child: const Center(
              child: Icon(
                Icons.person_add,
                color: Color(0xFF121215),
                size: 19,
              ),
            ),
          ),
        ] else
          const SizedBox(width: 38),
      ],
    );
  }
}

class _CategoryTabsRow extends StatelessWidget {
  final int ptCount;
  final int normalCount;
  final int selectedIndex;
  final PageController pageController;
  final ValueChanged<int> onTabChanged;

  const _CategoryTabsRow({
    required this.ptCount,
    required this.normalCount,
    required this.selectedIndex,
    required this.pageController,
    required this.onTabChanged,
  });

  // Swipe progress anusarichu smooth sliding orange indicator bar-ode tabs build cheyyan.
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: ListenableBuilder(
        listenable: pageController,
        builder: (context, _) {
          final double progress =
              (pageController.hasClients &&
                      pageController.position.haveDimensions)
                  ? (pageController.page ?? selectedIndex.toDouble())
                      .clamp(0.0, 1.0)
                  : selectedIndex.toDouble();

          final Color accentColor = Theme.of(context).colorScheme.primary;
          final Color ptColor = Color.lerp(
            accentColor,
            AppColors.textSecondary,
            progress,
          )!;
          final Color normalColor = Color.lerp(
            AppColors.textSecondary,
            accentColor,
            progress,
          )!;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => onTabChanged(0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 8,
                        ),
                        child: AppText(
                          'PT Members ($ptCount)',
                          fontSize: 13.5,
                          fontWeight: progress < 0.5
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: ptColor,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => onTabChanged(1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 11,
                          horizontal: 8,
                        ),
                        child: AppText(
                          'Normal ($normalCount)',
                          fontSize: 13.5,
                          fontWeight: progress >= 0.5
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: normalColor,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment(-1.0 + (2.0 * progress), 0.0),
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DirectorySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final Color fillColor;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _DirectorySearchBar({
    required this.controller,
    required this.fillColor,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
  });

  // Live search input with leading search icon and optional clear button build cheyyan.
  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
        filled: true,
        fillColor: fillColor,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        prefixIcon: const Icon(
          Icons.search,
          color: AppColors.textSecondary,
          size: 20,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(
                  Icons.close,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class MemberDirectoryCard extends StatelessWidget {
  final String initials;
  final String title;
  final String subtitle;
  final String detailText;
  final String statusLabel;
  final Color statusColor;
  final bool isPlaceholder;
  final bool showEditButton;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onLongPress;

  const MemberDirectoryCard({
    super.key,
    this.initials = '--',
    required this.title,
    required this.subtitle,
    required this.detailText,
    required this.statusLabel,
    required this.statusColor,
    this.isPlaceholder = false,
    this.showEditButton = true,
    this.onTap,
    this.onEdit,
    this.onLongPress,
  });

  // Reusable member card (avatar, 3 info lines, status badge, edit action, long-press) build cheyyan.
  @override
  Widget build(BuildContext context) {
    const Color cardDark = Color(0xFF1C1C22);
    const Color circleDark = Color(0xFF23232A);

    return GestureDetector(
      onLongPress: onLongPress,
      child: AppCard(
        color: cardDark,
        borderColor: AppColors.border,
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            AppCard(
              width: 46,
              height: 46,
              borderRadius: 23,
              color: circleDark,
              borderColor:
                  isPlaceholder ? statusColor.withValues(alpha: 0.7) : statusColor,
              borderWidth: 1.5,
              padding: EdgeInsets.zero,
              child: Center(
                child: AppText(
                  initials,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isPlaceholder ? AppColors.textSecondary : statusColor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 3),
                  AppText(
                    subtitle,
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  AppText(
                    detailText,
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppCard(
              borderRadius: 20,
              color: statusColor.withValues(alpha: 0.12),
              borderColor:
                  isPlaceholder ? statusColor.withValues(alpha: 0.75) : statusColor,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: AppText(
                statusLabel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
                maxLines: 1,
              ),
            ),
            if (showEditButton) ...[
              const SizedBox(width: 8),
              AppCard(
                width: 34,
                height: 34,
                borderRadius: 17,
                color: circleDark,
                borderColor: AppColors.border,
                padding: EdgeInsets.zero,
                onTap: onEdit,
                child: Center(
                  child: Icon(
                    Icons.edit_outlined,
                    color: isPlaceholder
                        ? AppColors.textSecondary
                        : Theme.of(context).colorScheme.primary,
                    size: 16,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
