import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/note_block.dart';

/// Clean, distraction-free Gutenberg-style block item matching the Dribbble
/// editor aesthetic: effortless borderless text typing and crisp checklist rows.
class BlockEditorItem extends StatelessWidget {
  const BlockEditorItem({
    super.key,
    required this.block,
    required this.controller,
    required this.focusNode,
    required this.isFocused,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onFocusChanged,
    required this.onChanged,
    required this.onToggleCheck,
    required this.onChecklistSubmitted,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onDelete,
    this.onImageTap,
  });

  final NoteBlock block;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isFocused;
  final bool canMoveUp;
  final bool canMoveDown;
  final ValueChanged<bool> onFocusChanged;
  final ValueChanged<String> onChanged;
  final ValueChanged<bool> onToggleCheck;
  final VoidCallback onChecklistSubmitted;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onDelete;
  final VoidCallback? onImageTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    switch (block.type) {
      case NoteBlockType.checklist:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: canMoveUp ? onMoveUp : (canMoveDown ? onMoveDown : null),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.45),
                ),
              ),
              Checkbox(
                value: block.isChecked,
                onChanged: (val) => onToggleCheck(val ?? false),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              Expanded(
                child: Focus(
                  onFocusChange: onFocusChanged,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => onChecklistSubmitted(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration:
                          block.isChecked ? TextDecoration.lineThrough : null,
                      color: block.isChecked
                          ? theme.colorScheme.onSurfaceVariant
                          : null,
                    ),
                    decoration: const InputDecoration(
                      hintText: AppStrings.checklistHint,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 6),
                    ),
                    maxLines: null,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.65),
                ),
                tooltip: AppStrings.removeBlockTooltip,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                onPressed: onDelete,
              ),
            ],
          ),
        );

      case NoteBlockType.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  onFocusChange: onFocusChanged,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                    decoration: const InputDecoration(
                      hintText: AppStrings.headingHint,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                    ),
                    maxLines: 2,
                  ),
                ),
              ),
              if (isFocused)
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                ),
            ],
          ),
        );

      case NoteBlockType.paragraph:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Focus(
            onFocusChange: onFocusChanged,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.75),
              decoration: const InputDecoration(
                hintText: AppStrings.paragraphHint,
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              minLines: 4,
              maxLines: null,
            ),
          ),
        );

      case NoteBlockType.quote:
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            border: BorderDirectional(
              start: BorderSide(
                color: theme.colorScheme.primary,
                width: 4,
              ),
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  onFocusChange: onFocusChanged,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontStyle: FontStyle.italic,
                      height: 1.6,
                    ),
                    decoration: const InputDecoration(
                      hintText: AppStrings.quoteHint,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    maxLines: null,
                  ),
                ),
              ),
              if (isFocused)
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                ),
            ],
          ),
        );

      case NoteBlockType.image:
        final path = block.imagePath;
        final file = path != null ? File(path) : null;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: onImageTap,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: file != null && file.existsSync()
                          ? Image.file(
                              file,
                              height: 190,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              height: 130,
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                size: 36,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Focus(
                    onFocusChange: onFocusChanged,
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onChanged: onChanged,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      decoration: const InputDecoration(
                        hintText: AppStrings.imageCaptionHint,
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 4),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 8,
                left: 8,
                child: GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

      case NoteBlockType.divider:
        return Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Divider(
                  thickness: 1.4,
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
            ),
          ],
        );
    }
  }
}
