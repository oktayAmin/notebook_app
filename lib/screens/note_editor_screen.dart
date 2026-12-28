import 'package:flutter/material.dart';

import '../models/note.dart';

class NoteEditorResult {
  const NoteEditorResult({this.note, this.deleted = false});

  final Note? note;
  final bool deleted;
}

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note});

  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late bool _isPinned;
  late int _colorIndex;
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
    _colorIndex = widget.note?.colorIndex ?? 0;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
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
      final changed =
          original.title != title ||
          original.content != content ||
          original.isPinned != _isPinned ||
          original.colorIndex != _colorIndex;
      return original.copyWith(
        title: title,
        content: content,
        isPinned: _isPinned,
        colorIndex: _colorIndex,
        updatedAt: changed ? now : original.updatedAt,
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

  Future<void> _confirmDelete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف یادداشت'),
        content: const Text('آیا از حذف این یادداشت مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('حذف'),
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
    ).cardColor(theme.brightness);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _saveAndClose();
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'بازگشت و ذخیره',
            onPressed: _saveAndClose,
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
              tooltip: _isPinned ? 'برداشتن سنجاق' : 'سنجاق کردن',
              onPressed: () => setState(() => _isPinned = !_isPinned),
            ),
            if (_isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'حذف یادداشت',
                onPressed: _confirmDelete,
              ),
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'ذخیره',
              onPressed: _saveAndClose,
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleController,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'عنوان یادداشت...',
                          border: InputBorder.none,
                        ),
                        textInputAction: TextInputAction.next,
                        maxLines: 2,
                      ),
                      const Divider(height: 8),
                      Expanded(
                        child: TextField(
                          controller: _contentController,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.6,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'متن خود را اینجا بنویسید...',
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
              _ColorPickerBar(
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

class _ColorPickerBar extends StatelessWidget {
  const _ColorPickerBar({
    required this.selectedIndex,
    required this.brightness,
    required this.onColorSelected,
  });

  final int selectedIndex;
  final Brightness brightness;
  final ValueChanged<int> onColorSelected;

  @override
  Widget build(BuildContext context) {
    final colors =
        brightness == Brightness.dark ? Note.darkColors : Note.lightColors;
    final borderColor = Theme.of(context).colorScheme.outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: borderColor.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        children: [
          Text(
            'رنگ:',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(colors.length, (index) {
                  final isSelected = index == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: InkWell(
                      onTap: () => onColorSelected(index),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors[index],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : borderColor.withValues(alpha: 0.4),
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: Theme.of(context).colorScheme.primary,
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
