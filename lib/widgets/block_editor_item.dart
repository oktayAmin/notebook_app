import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/note_block.dart';

/// Renders an individual Gutenberg-style block inside the note editor,
/// supporting inline editing, interactive checklist toggling, image preview,
/// reordering, and focus tracking for global voice dictation.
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isFocused
            ? theme.colorScheme.primary.withValues(alpha: 0.05)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFocused
              ? theme.colorScheme.primary.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBlockContent(context, theme),
          if (isFocused ||
              block.type == NoteBlockType.image ||
              block.type == NoteBlockType.divider)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (canMoveUp)
                    _MiniBlockButton(
                      icon: Icons.arrow_upward_rounded,
                      tooltip: AppStrings.moveUpTooltip,
                      onTap: onMoveUp,
                    ),
                  if (canMoveDown)
                    _MiniBlockButton(
                      icon: Icons.arrow_downward_rounded,
                      tooltip: AppStrings.moveDownTooltip,
                      onTap: onMoveDown,
                    ),
                  _MiniBlockButton(
                    icon: Icons.close_rounded,
                    tooltip: AppStrings.removeBlockTooltip,
                    color: theme.colorScheme.error,
                    onTap: onDelete,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBlockContent(BuildContext context, ThemeData theme) {
    switch (block.type) {
      case NoteBlockType.heading:
        return Focus(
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
        );

      case NoteBlockType.paragraph:
        return Focus(
          onFocusChange: onFocusChanged,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
            decoration: const InputDecoration(
              hintText: AppStrings.paragraphHint,
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 4),
            ),
            maxLines: null,
          ),
        );

      case NoteBlockType.checklist:
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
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
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                  ),
                  maxLines: null,
                ),
              ),
            ),
          ],
        );

      case NoteBlockType.quote:
        return Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            border: BorderDirectional(
              start: BorderSide(
                color: theme.colorScheme.primary,
                width: 4,
              ),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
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
        );

      case NoteBlockType.image:
        final path = block.imagePath;
        final file = path != null ? File(path) : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: onImageTap,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: file != null && file.existsSync()
                    ? Image.file(
                        file,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        height: 140,
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_outlined, size: 36),
                      ),
              ),
            ),
            const SizedBox(height: 6),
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
        );

      case NoteBlockType.divider:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Divider(
            thickness: 1.5,
            color: theme.colorScheme.outlineVariant,
          ),
        );
    }
  }
}

class _MiniBlockButton extends StatelessWidget {
  const _MiniBlockButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return IconButton(
      icon: Icon(icon, size: 18, color: effectiveColor),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: onTap,
    );
  }
}
