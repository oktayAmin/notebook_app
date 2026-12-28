import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, destructive, ghost }

/// Custom branded button used consistently across dialogs, sheets, and screens.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final Color bgColor;
    final Color fgColor;
    final BorderSide? borderSide;

    switch (variant) {
      case AppButtonVariant.primary:
        bgColor = colors.primary;
        fgColor = colors.onPrimary;
        borderSide = null;
      case AppButtonVariant.secondary:
        bgColor = colors.primary.withValues(alpha: 0.12);
        fgColor = colors.primary;
        borderSide = BorderSide(color: colors.primary.withValues(alpha: 0.3));
      case AppButtonVariant.destructive:
        bgColor = colors.error;
        fgColor = colors.onError;
        borderSide = null;
      case AppButtonVariant.ghost:
        bgColor = Colors.transparent;
        fgColor = colors.onSurfaceVariant;
        borderSide = BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.6),
        );
    }

    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 9)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 12);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: borderSide != null ? Border.fromBorderSide(borderSide) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 17 : 19, color: fgColor),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom pill/icon action button for card actions and editor rich toolbar.
class AppActionChipButton extends StatelessWidget {
  const AppActionChipButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.label,
    this.tooltip,
    this.isActive = false,
    this.isDestructive = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? label;
  final String? tooltip;
  final bool isActive;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final Color activeColor =
        isDestructive ? colors.error : colors.primary;
    final Color bg = isActive
        ? activeColor
        : activeColor.withValues(alpha: 0.1);
    final Color fg = isActive ? Colors.white : activeColor;

    final child = Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: label != null ? 11 : 8,
            vertical: 7,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return tooltip != null ? Tooltip(message: tooltip!, child: child) : child;
  }
}
