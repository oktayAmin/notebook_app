import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../core/utils/jalali_date.dart';
import '../models/app_settings.dart';
import '../models/note.dart';

class NoteEditorResult {
  const NoteEditorResult({this.note, this.deleted = false});

  final Note? note;
  final bool deleted;
}

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.note,
    required this.settings,
  });

  final Note? note;
  final AppSettings settings;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late bool _isPinned;
  int? _colorIndex;
  bool _hasPopped = false;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
    _isPinned = widget.note?.isPinned ?? false;
    _colorIndex = widget.note?.colorIndex;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (!_isEditing) {
      return title.isNotEmpty || content.isNotEmpty;
    }
    final original = widget.note!;
    return original.title != title ||
        original.content != content ||
        original.isPinned != _isPinned ||
        original.colorIndex != _colorIndex;
  }

  Note? _buildUpdatedNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty) {
      return null;
    }

    final now = DateTime.now();
    if (_isEditing) {
      final original = widget.note!;
      return original.copyWith(
        title: title,
        content: content,
        isPinned: _isPinned,
        colorIndex: _colorIndex,
        updatedAt: _hasChanges ? now : original.updatedAt,
      );
    }

    return Note(
      id: now.microsecondsSinceEpoch.toString(),
      title: title,
      content: content,
      createdAt: now,
      updatedAt: now,
      isPinned: _isPinned,
      colorIndex: _colorIndex,
    );
  }

  void _saveAndClose() {
    if (_hasPopped) return;
    _hasPopped = true;
    final updated = _buildUpdatedNote();
    Navigator.of(context).pop(
      updated != null ? NoteEditorResult(note: updated) : null,
    );
  }

  void _discardAndClose() {
    if (_hasPopped) return;
    _hasPopped = true;
    Navigator.of(context).pop();
  }

  Future<void> _handleBack() async {
    if (!widget.settings.confirmBeforeSave || !_hasChanges) {
      _saveAndClose();
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.saveConfirmTitle),
        content: const Text(AppStrings.saveConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text(AppStrings.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('discard'),
            child: const Text(AppStrings.discardButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('save'),
            child: const Text(AppStrings.saveButton),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (action == 'save') {
      _saveAndClose();
    } else if (action == 'discard') {
      _discardAndClose();
    }
  }

  Future<void> _shareNote() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty && content.isEmpty) return;

    final shareText = [
      if (title.isNotEmpty) title,
      if (content.isNotEmpty) content,
    ].join('\n\n');

    await SharePlus.instance.share(ShareParams(text: shareText));
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.deleteConfirmTitle),
        content: const Text(AppStrings.deleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AppStrings.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text(AppStrings.deleteAction),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted && !_hasPopped) {
      _hasPopped = true;
      Navigator.of(context).pop(const NoteEditorResult(deleted: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = Note(
      id: '',
      title: '',
      content: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      colorIndex: _colorIndex,
    ).resolveBackgroundColor(
      brightness: theme.brightness,
      defaultBgId: widget.settings.noteBgId,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: Text(
            _isEditing
                ? AppStrings.editNoteTitle
                : AppStrings.createNoteTitle,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: AppStrings.backAndSaveTooltip,
            onPressed: _handleBack,
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: AppStrings.shareAction,
              onPressed: _shareNote,
            ),
            IconButton(
              icon: Icon(
                _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
              tooltip:
                  _isPinned ? AppStrings.unpinAction : AppStrings.pinAction,
              onPressed: () => setState(() => _isPinned = !_isPinned),
            ),
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: AppStrings.deleteAction,
                onPressed: _confirmDelete,
              ),
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: AppStrings.saveTooltip,
              onPressed: _saveAndClose,
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.noteTitleLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.settings.showTitleCharCount)
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _titleController,
                              builder: (context, value, _) {
                                final count =
                                    JalaliDateFormatter.toPersianDigits(
                                  value.text.length.toString(),
                                );
                                return Text(
                                  '${AppStrings.titleCharCountPrefix}$count',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                      TextField(
                        controller: _titleController,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          hintText: AppStrings.noteTitleHint,
                          border: InputBorder.none,
                        ),
                        textInputAction: TextInputAction.next,
                        maxLines: 2,
                      ),
                      const Divider(height: 12),
                      Text(
                        AppStrings.noteContentLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: TextField(
                          controller: _contentController,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.7,
                          ),
                          decoration: const InputDecoration(
                            hintText: AppStrings.noteContentHint,
                            border: InputBorder.none,
                          ),
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _NoteColorBar(
                selectedIndex: _colorIndex,
                brightness: theme.brightness,
                onColorSelected: (index) => setState(() => _colorIndex = index),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoteColorBar extends StatelessWidget {
  const _NoteColorBar({
    required this.selectedIndex,
    required this.brightness,
    required this.onColorSelected,
  });

  final int? selectedIndex;
  final Brightness brightness;
  final ValueChanged<int?> onColorSelected;

  @override
  Widget build(BuildContext context) {
    final backgrounds = AppThemePresets.noteBackgrounds;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.palette_outlined,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(backgrounds.length, (index) {
                  final bg = backgrounds[index];
                  final isSelected = index == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: InkWell(
                      onTap: () => onColorSelected(isSelected ? null : index),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: bg.resolve(brightness),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline
                                    .withValues(alpha: 0.4),
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: theme.colorScheme.primary,
                              )
                            : null,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
