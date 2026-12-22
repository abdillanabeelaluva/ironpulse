import 'dart:io';

import 'package:flutter/material.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/app_text.dart';

// App-ile common rounded dark cards-um optional directory row slots-um (avatar, status pill, edit button) render cheyyunna reusable widget.
class AppCard extends StatelessWidget {
  final Widget? child;
  final double? width;
  final double? height;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  // Directory / list cards-inu vendiyulla optional, backward-compatible parameters.
  final Widget? leading;
  final String? initials;
  final String? avatarPath;
  final Color? avatarRingColor;
  final String? title;
  final String? subtitle;
  final String? detailText;
  final String? statusLabel;
  final Color? statusColor;
  final bool showEditButton;
  final VoidCallback? onEditTap;

  // Custom child allengil structured directory row parameters vechu AppCard initialize cheyyan.
  const AppCard({
    super.key,
    this.child,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.onTap,
    this.onLongPress,
    this.leading,
    this.initials,
    this.avatarPath,
    this.avatarRingColor,
    this.title,
    this.subtitle,
    this.detailText,
    this.statusLabel,
    this.statusColor,
    this.showEditButton = false,
    this.onEditTap,
  }) : assert(child != null || title != null, 'Provide either child or title');

  // Provided initials illengil title-il ninnu uppercase avatar initials resolve cheyyan.
  String _resolveInitials() {
    final custom = initials?.trim();
    if (custom != null && custom.isNotEmpty) {
      return custom;
    }

    final parts = (title ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '--';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // Avatar ring-ullil initials fallback widget build cheyyan.
  Widget _buildInitialsFallback(String resolvedInitials, Color ringColor) {
    return Center(
      child: AppText(
        resolvedInitials,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: ringColor,
        maxLines: 1,
      ),
    );
  }

  // Avatar photo, custom leading widget, allengil initials ring build cheyyan.
  Widget _buildAvatar(Color effectiveRingColor) {
    final resolvedInitials = _resolveInitials();
    final hasFilePhoto =
        avatarPath != null && avatarPath!.trim().isNotEmpty;

    final Widget avatarContent;
    if (leading != null) {
      avatarContent = ClipOval(child: leading);
    } else if (hasFilePhoto) {
      avatarContent = ClipOval(
        child: Image.file(
          File(avatarPath!),
          width: 46,
          height: 46,
          cacheWidth: 160,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              _buildInitialsFallback(resolvedInitials, effectiveRingColor),
        ),
      );
    } else {
      avatarContent =
          _buildInitialsFallback(resolvedInitials, effectiveRingColor);
    }

    return AppCard(
      width: 46,
      height: 46,
      borderRadius: 23,
      color: AppColors.background,
      borderColor: effectiveRingColor,
      borderWidth: 1.6,
      padding: EdgeInsets.zero,
      child: avatarContent,
    );
  }

  // Child kodukkatha directory list cards-il avatar, title/subtitle/detail, status pill, edit icon layout build cheyyan.
  Widget _buildStructuredContent(BuildContext context) {
    final Color primaryAccent = Theme.of(context).colorScheme.primary;
    final Color effectiveBorderColor = context.seasonColors.borderHighlight;
    final Color effectiveStatusColor = statusColor ?? AppColors.successGreen;
    final Color effectiveRingColor = avatarRingColor ?? effectiveStatusColor;
    final bool hasStatus =
        statusLabel != null && statusLabel!.trim().isNotEmpty;
    final bool hasEdit = showEditButton || onEditTap != null;

    return Row(
      children: [
        _buildAvatar(effectiveRingColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                title ?? '',
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                maxLines: 1,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 3),
                AppText(
                  subtitle!,
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ],
              if (detailText != null && detailText!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                AppText(
                  detailText!,
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  maxLines: 1,
                ),
              ],
            ],
          ),
        ),
        if (hasStatus) ...[
          const SizedBox(width: 8),
          AppCard(
            borderRadius: 20,
            color: effectiveStatusColor.withValues(alpha: 0.12),
            borderColor: effectiveStatusColor,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: AppText(
              statusLabel!,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: effectiveStatusColor,
              maxLines: 1,
            ),
          ),
        ],
        if (hasEdit) ...[
          const SizedBox(width: 8),
          AppCard(
            width: 34,
            height: 34,
            borderRadius: 17,
            color: AppColors.background,
            borderColor: effectiveBorderColor,
            padding: EdgeInsets.zero,
            onTap: onEditTap ?? () {},
            child: Center(
              child: Icon(
                Icons.edit_outlined,
                color: primaryAccent,
                size: 16,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // Dark theme border-um optional onTap ripple-um ulla card container build cheyyan.
  @override
  Widget build(BuildContext context) {
    final seasonColors = context.seasonColors;
    final Color resolvedColor = color ?? seasonColors.cardTint;
    final Color resolvedBorderColor =
        borderColor ?? seasonColors.borderHighlight;
    final radius = BorderRadius.circular(borderRadius);
    final Widget content = child ?? _buildStructuredContent(context);

    Widget card = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: resolvedColor,
        borderRadius: radius,
        border: Border.all(color: resolvedBorderColor, width: borderWidth),
      ),
      child: onTap == null
          ? Padding(padding: padding, child: content)
          : Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(padding: padding, child: content),
              ),
            ),
    );

    if (onLongPress != null) {
      card = GestureDetector(
        onLongPress: onLongPress,
        child: card,
      );
    }

    if (margin != null) {
      card = Padding(padding: margin!, child: card);
    }

    return card;
  }
}
