import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../core/utils/jalali_date.dart';
import '../models/app_settings.dart';
import '../models/note.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/settings_dialogs.dart';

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
  late List<String> _imagePaths;
  bool _hasPopped = false;

  final ImagePicker _imagePicker = ImagePicker();
  final SpeechToText _speechToText = SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  String _textBeforeVoice = '';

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
    _imagePaths = List<String>.from(widget.note?.imagePaths ?? const []);
  }

  @override
  void dispose() {
    if (_isListening) {
      _speechToText.stop();
    }
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (!_isEditing) {
      return title.isNotEmpty || content.isNotEmpty || _imagePaths.isNotEmpty;
    }
    final original = widget.note!;
    return original.title != title ||
        original.content != content ||
        original.isPinned != _isPinned ||
        original.colorIndex != _colorIndex ||
        !_listEquals(original.imagePaths, _imagePaths);
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Note? _buildUpdatedNote() {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty && _imagePaths.isEmpty) {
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
        clearColorIndex: _colorIndex == null,
        imagePaths: _imagePaths,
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
      imagePaths: _imagePaths,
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

    final choice = await AppConfirmDialog.showSaveConfirmation(context);
    if (!mounted) return;
    if (choice == ConfirmDialogChoice.confirm) {
      _saveAndClose();
    } else if (choice == ConfirmDialogChoice.discard) {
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
    final shouldDelete = await AppConfirmDialog.showDeleteConfirmation(context);
    if (shouldDelete && mounted && !_hasPopped) {
      _hasPopped = true;
      Navigator.of(context).pop(const NoteEditorResult(deleted: true));
    }
  }

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speechToText.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }
      return;
    }

    if (!_speechAvailable) {
      _speechAvailable = await _speechToText.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted && _isListening) {
              setState(() => _isListening = false);
            }
          }
        },
        onError: (_) {
          if (mounted && _isListening) {
            setState(() => _isListening = false);
          }
        },
      );
    }

    if (!_speechAvailable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.voiceUnavailableMessage)),
      );
      return;
    }

    _textBeforeVoice = _contentController.text;
    final locales = await _speechToText.locales();
    final persianLocale = locales
        .where((l) => l.localeId.toLowerCase().startsWith('fa'))
        .firstOrNull;

    setState(() => _isListening = true);
    await _speechToText.listen(
      localeId: persianLocale?.localeId ?? 'fa_IR',
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        final spoken = result.recognizedWords.trim();
        if (spoken.isEmpty) return;

        final separator =
            _textBeforeVoice.isEmpty || _textBeforeVoice.endsWith('\n')
                ? ''
                : ' ';
        final combined = '$_textBeforeVoice$separator$spoken';
        _contentController.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );
      },
    );
  }

  Future<void> _pickImage() async {
    final sourceChoice = await ImageSourceDialog.show(context);
    if (sourceChoice == null) return;

    final picked = await _imagePicker.pickImage(
      source: sourceChoice == PickImageSourceChoice.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 85,
    );

    if (picked != null && mounted) {
      setState(() {
        _imagePaths = [..._imagePaths, picked.path];
      });
    }
  }

  void _insertAtCursor(String snippet) {
    final text = _contentController.text;
    final selection = _contentController.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, snippet);
    _contentController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + snippet.length),
    );
  }

  Future<void> _pickCardColor() async {
    final brightness = Theme.of(context).brightness;
    final backgrounds = AppThemePresets.noteBackgrounds;
    final currentId = _colorIndex != null
        ? backgrounds[_colorIndex!.clamp(0, backgrounds.length - 1)].id
        : widget.settings.noteBgId;

    final selectedId = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.cardColorLabel,
        icon: Icons.palette_rounded,
        selectedValue: currentId,
        options: backgrounds
            .map(
              (bg) => ColorSwatchOption<String>(
                value: bg.id,
                label: bg.label,
                color: bg.resolve(brightness),
              ),
            )
            .toList(),
      ),
    );

    if (selectedId != null && mounted) {
      final index = backgrounds.indexWhere((b) => b.id == selectedId);
      if (index >= 0) {
        setState(() => _colorIndex = index);
      }
    }
  }

  void _previewImage(String path) {
    final file = File(path);
    if (!file.existsSync()) return;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topLeft,
          children: [
            InteractiveViewer(
              child: Image.file(file, fit: BoxFit.contain),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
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
              if (_isListening)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: InkWell(
                    onTap: _toggleVoiceInput,
                    child: Row(
                      children: [
                        Icon(
                          Icons.graphic_eq_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.voiceListeningLabel,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.stop_circle_outlined,
                          color: theme.colorScheme.error,
                        ),
                      ],
                    ),
                  ),
                ),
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          hintText: AppStrings.noteTitleHint,
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                        textInputAction: TextInputAction.next,
                        maxLines: 2,
                      ),
                      Divider(
                        height: 16,
                        thickness: 1,
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                      if (_imagePaths.isNotEmpty) ...[
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _imagePaths.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final path = _imagePaths[index];
                              final file = File(path);
                              return Stack(
                                children: [
                                  GestureDetector(
                                    onTap: () => _previewImage(path),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: file.existsSync()
                                          ? Image.file(
                                              file,
                                              width: 92,
                                              height: 92,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 92,
                                              height: 92,
                                              color: theme.colorScheme
                                                  .surfaceContainerHighest,
                                              child: const Icon(
                                                Icons.broken_image_outlined,
                                              ),
                                            ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    left: 4,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _imagePaths.removeAt(index);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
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
                            height: 1.75,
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
              _EditorRichToolbar(
                isListening: _isListening,
                isPinned: _isPinned,
                onVoiceTap: _toggleVoiceInput,
                onImageTap: _pickImage,
                onChecklistTap: () => _insertAtCursor('\n☐ '),
                onTimestampTap: () => _insertAtCursor(
                  '${JalaliDateFormatter.formatFull(DateTime.now())}\n',
                ),
                onColorTap: _pickCardColor,
                onPinTap: () => setState(() => _isPinned = !_isPinned),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorRichToolbar extends StatelessWidget {
  const _EditorRichToolbar({
    required this.isListening,
    required this.isPinned,
    required this.onVoiceTap,
    required this.onImageTap,
    required this.onChecklistTap,
    required this.onTimestampTap,
    required this.onColorTap,
    required this.onPinTap,
  });

  final bool isListening;
  final bool isPinned;
  final VoidCallback onVoiceTap;
  final VoidCallback onImageTap;
  final VoidCallback onChecklistTap;
  final VoidCallback onTimestampTap;
  final VoidCallback onColorTap;
  final VoidCallback onPinTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.9),
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            AppActionChipButton(
              icon: isListening ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: AppStrings.voiceInputLabel,
              isActive: isListening,
              onTap: onVoiceTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.add_photo_alternate_rounded,
              label: AppStrings.addImageLabel,
              onTap: onImageTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.checklist_rounded,
              label: AppStrings.insertChecklistLabel,
              onTap: onChecklistTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.schedule_rounded,
              label: AppStrings.insertTimestampLabel,
              onTap: onTimestampTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.palette_outlined,
              label: AppStrings.cardColorLabel,
              onTap: onColorTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              tooltip: isPinned ? AppStrings.unpinAction : AppStrings.pinAction,
              isActive: isPinned,
              onTap: onPinTap,
            ),
          ],
        ),
      ),
    );
  }
}
