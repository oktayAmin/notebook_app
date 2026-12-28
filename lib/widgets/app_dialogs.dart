import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';

/// Result returned from [AppConfirmDialog] when a neutral/discard choice is
/// also offered alongside confirm and cancel.
enum ConfirmDialogChoice { confirm, discard, cancel }

/// Reusable custom confirmation dialog with an optional icon badge,
/// primary/destructive action styling, and optional third discard button.
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = AppStrings.cancelButton,
    this.discardLabel,
    this.icon,
    this.isDestructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final String? discardLabel;
  final IconData? icon;
  final bool isDestructive;

  static Future<bool> showDeleteConfirmation(BuildContext context) async {
    final result = await showDialog<ConfirmDialogChoice>(
      context: context,
      builder: (_) => const AppConfirmDialog(
        title: AppStrings.deleteConfirmTitle,
        message: AppStrings.deleteConfirmMessage,
        confirmLabel: AppStrings.deleteAction,
        icon: Icons.delete_outline_rounded,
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
        icon: Icons.save_outlined,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.primary;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(ConfirmDialogChoice.cancel),
                  child: Text(cancelLabel),
                ),
                if (discardLabel != null) ...[
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(ConfirmDialogChoice.discard),
                    child: Text(discardLabel!),
                  ),
                ],
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(ConfirmDialogChoice.confirm),
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: isDestructive
                        ? theme.colorScheme.onError
                        : theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(confirmLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum NoteQuickAction { pin, delete }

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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                isPinned ? AppStrings.unpinAction : AppStrings.pinAction,
              ),
              onTap: () => Navigator.of(context).pop(NoteQuickAction.pin),
            ),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              leading: Icon(
                Icons.delete_outline_rounded,
                color: theme.colorScheme.error,
              ),
              title: Text(
                AppStrings.deleteAction,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => Navigator.of(context).pop(NoteQuickAction.delete),
            ),
          ],
        ),
      ),
    );
  }
}
