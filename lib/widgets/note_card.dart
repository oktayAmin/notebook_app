import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../core/utils/jalali_date.dart';
import '../models/app_settings.dart';
import '../models/note.dart';
import 'app_buttons.dart';
import 'app_dialogs.dart';

/// Elevated, colored note card with direct Pin & Delete buttons,
/// checklist progress badge, image attachment preview, and Jalali timestamp.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.settings,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
  });

  final Note note;
  final AppSettings settings;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  Future<void> _showContextMenu(BuildContext context) async {
    final action = await NoteActionsSheet.show(
      context,
      noteTitle: note.title,
      isPinned: note.isPinned,
    );

    if (action == NoteQuickAction.pin) {
      onTogglePin();
    } else if (action == NoteQuickAction.delete) {
      onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = note.resolveBackgroundColor(
      brightness: theme.brightness,
      defaultBgId: settings.noteBgId,
    );
    final formattedDate = JalaliDateFormatter.formatFull(note.updatedAt);
    final preview = note.previewText;
    final images = note.allImagePaths;
    final stats = note.checklistStats;

    return Card(
      color: cardColor,
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppThemePresets.cardRadius + 4),
        side: BorderSide(
          color: note.isPinned
              ? theme.colorScheme.primary.withValues(alpha: 0.45)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
          width: note.isPinned ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showContextMenu(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (settings.showTitleInList)
                    Expanded(
                      child: Text(
                        note.title.isEmpty
                            ? AppStrings.untitledNote
                            : note.title,
                        maxLines: 1,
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
                  const SizedBox(width: 8),
                  AppActionChipButton(
                    icon: note.isPinned
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                    tooltip: note.isPinned
                        ? AppStrings.unpinAction
                        : AppStrings.pinAction,
                    isActive: note.isPinned,
                    onTap: onTogglePin,
                  ),
                  const SizedBox(width: 6),
                  AppActionChipButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: AppStrings.deleteAction,
                    isDestructive: true,
                    onTap: onDelete,
                  ),
                ],
              ),
              if (preview.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  preview,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ],
              if (images.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: images.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final file = File(images[index]);
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: file.existsSync()
                            ? Image.file(
                                file,
                                width: 54,
                                height: 54,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 54,
                                height: 54,
                                color: theme.colorScheme.surfaceContainerHighest,
                                child: const Icon(
                                  Icons.image_outlined,
                                  size: 22,
                                ),
                              ),
                      );
                    },
                  ),
                ),
              ],
              if (settings.showDateTime ||
                  images.isNotEmpty ||
                  stats.total > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (settings.showDateTime)
                      Expanded(
                        child: Text(
                          formattedDate,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (stats.total > 0) ...[
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        JalaliDateFormatter.toPersianDigits(
                          '${stats.done}/${stats.total}',
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    if (images.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(
                        Icons.image_outlined,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${JalaliDateFormatter.toPersianDigits(images.length.toString())}${AppStrings.imageCountSuffix}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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
