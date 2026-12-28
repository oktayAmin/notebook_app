import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import 'app_buttons.dart';

enum ConfirmDialogChoice { confirm, discard, cancel }

enum NoteQuickAction { pin, delete }

enum PickImageSourceChoice { gallery, camera }

/// Branded custom dialog shell with header accent, icon badge,
/// rounded surface, and RTL-aligned custom action buttons.
class AppDialogShell extends StatelessWidget {
  const AppDialogShell({
    super.key,
    required this.title,
    required this.icon,
    required this.content,
    required this.actions,
    this.subtitle,
    this.isDestructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget content;
  final List<Widget> actions;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;

    return Dialog(
      elevation: 8,
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  accent.withValues(alpha: 0.16),
                  accent.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: content,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom confirmation dialog built with [AppDialogShell] and [AppButton].
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.icon,
    this.cancelLabel = AppStrings.cancelButton,
    this.discardLabel,
    this.isDestructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final String? discardLabel;
  final IconData icon;
  final bool isDestructive;

  static Future<bool> showDeleteConfirmation(BuildContext context) async {
    final result = await showDialog<ConfirmDialogChoice>(
      context: context,
      builder: (_) => const AppConfirmDialog(
        title: AppStrings.deleteConfirmTitle,
        message: AppStrings.deleteConfirmMessage,
        confirmLabel: AppStrings.deleteAction,
        icon: Icons.delete_forever_rounded,
        isDestructive: true,
      ),
    );
    return result == ConfirmDialogChoice.confirm;
  }

  static Future<ConfirmDialogChoice?> showSaveConfirmation(
    BuildContext context,
  ) {
    return showDialog<ConfirmDialogChoice>(
      context: context,
      builder: (_) => const AppConfirmDialog(
        title: AppStrings.saveConfirmTitle,
        message: AppStrings.saveConfirmMessage,
        confirmLabel: AppStrings.saveButton,
        discardLabel: AppStrings.discardButton,
        icon: Icons.save_rounded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppDialogShell(
      title: title,
      icon: icon,
      isDestructive: isDestructive,
      content: Text(
        message,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          height: 1.65,
        ),
      ),
      actions: [
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.ghost,
          compact: true,
          onPressed: () =>
              Navigator.of(context).pop(ConfirmDialogChoice.cancel),
        ),
        if (discardLabel != null)
          AppButton(
            label: discardLabel!,
            variant: AppButtonVariant.secondary,
            compact: true,
            onPressed: () =>
                Navigator.of(context).pop(ConfirmDialogChoice.discard),
          ),
        AppButton(
          label: confirmLabel,
          icon: isDestructive ? Icons.delete_outline : Icons.check_rounded,
          variant: isDestructive
              ? AppButtonVariant.destructive
              : AppButtonVariant.primary,
          compact: true,
          onPressed: () =>
              Navigator.of(context).pop(ConfirmDialogChoice.confirm),
        ),
      ],
    );
  }
}

/// Custom dialog for choosing Gallery or Camera when attaching an image.
class ImageSourceDialog extends StatelessWidget {
  const ImageSourceDialog({super.key});

  static Future<PickImageSourceChoice?> show(BuildContext context) {
    return showDialog<PickImageSourceChoice>(
      context: context,
      builder: (_) => const ImageSourceDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: AppStrings.imageSourceTitle,
      icon: Icons.add_photo_alternate_rounded,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            label: AppStrings.pickFromGallery,
            icon: Icons.photo_library_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(context).pop(PickImageSourceChoice.gallery),
          ),
          const SizedBox(height: 10),
          AppButton(
            label: AppStrings.takeFromCamera,
            icon: Icons.camera_alt_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(context).pop(PickImageSourceChoice.camera),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: AppStrings.cancelButton,
          variant: AppButtonVariant.ghost,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Dedicated custom bottom-sheet widget for quick note actions (pin/delete).
class NoteActionsSheet extends StatelessWidget {
  const NoteActionsSheet({
    super.key,
    required this.noteTitle,
    required this.isPinned,
  });

  final String noteTitle;
  final bool isPinned;

  static Future<NoteQuickAction?> show(
    BuildContext context, {
    required String noteTitle,
    required bool isPinned,
  }) {
    return showModalBottomSheet<NoteQuickAction>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => NoteActionsSheet(
        noteTitle: noteTitle,
        isPinned: isPinned,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayTitle =
        noteTitle.isEmpty ? AppStrings.untitledNote : noteTitle;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: isPinned
                        ? AppStrings.unpinAction
                        : AppStrings.pinAction,
                    icon: isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                    variant: AppButtonVariant.secondary,
                    onPressed: () =>
                        Navigator.of(context).pop(NoteQuickAction.pin),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: AppStrings.deleteAction,
                    icon: Icons.delete_outline_rounded,
                    variant: AppButtonVariant.destructive,
                    onPressed: () =>
                        Navigator.of(context).pop(NoteQuickAction.delete),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
