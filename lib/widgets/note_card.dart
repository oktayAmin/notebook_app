import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../core/utils/jalali_date.dart';
import '../models/app_settings.dart';
import '../models/note.dart';

/// Reusable card displaying a single note in list or grid mode,
/// configured by centralized [AppSettings].
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.settings,
    required this.isGrid,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
  });

  final Note note;
  final AppSettings settings;
  final bool isGrid;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = note.resolveBackgroundColor(
      brightness: theme.brightness,
      defaultBgId: settings.noteBgId,
    );
    final formattedDate = JalaliDateFormatter.formatFull(note.updatedAt);

    return Card(
      color: cardColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppThemePresets.cardRadius),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: isGrid ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (settings.showTitleInList)
                    Expanded(
                      child: Text(
                        note.title.isEmpty
                            ? AppStrings.untitledNote
                            : note.title,
                        maxLines: isGrid ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: note.title.isEmpty
                              ? theme.colorScheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  _NoteMenuButton(
                    isPinned: note.isPinned,
                    onTogglePin: onTogglePin,
                    onDelete: onDelete,
                  ),
                ],
              ),
              if (note.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                if (isGrid)
                  Expanded(
                    child: Text(
                      note.content,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Text(
                    note.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ] else if (isGrid)
                const Spacer(),
              if (settings.showDateTime || note.isPinned) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (note.isPinned) ...[
                      Icon(
                        Icons.push_pin,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                    ],
                    if (settings.showDateTime)
                      Text(
                        formattedDate,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteMenuButton extends StatelessWidget {
  const _NoteMenuButton({
    required this.isPinned,
    required this.onTogglePin,
    required this.onDelete,
  });

  final bool isPinned;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      iconSize: 20,
      onSelected: (value) {
        if (value == 'pin') {
          onTogglePin();
        } else if (value == 'delete') {
          onDelete();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'pin',
          child: Row(
            children: [
              Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(isPinned ? AppStrings.unpinAction : AppStrings.pinAction),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18),
              SizedBox(width: 8),
              Text(AppStrings.deleteAction),
            ],
          ),
        ),
      ],
    );
  }
}
