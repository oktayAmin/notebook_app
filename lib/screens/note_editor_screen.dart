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
import '../models/note_block.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/block_editor_item.dart';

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
  late final FocusNode _titleFocusNode;
  late bool _isPinned;
  late String _category;
  int? _colorIndex;
  late List<NoteBlock> _blocks;
  final Map<String, TextEditingController> _blockControllers = {};
  final Map<String, FocusNode> _blockFocusNodes = {};
  String? _focusedBlockId;
  bool _titleFocused = false;
  bool _hasPopped = false;

  final ImagePicker _imagePicker = ImagePicker();
  final SpeechToText _speechToText = SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  String _textBeforeVoice = '';
  TextEditingController? _voiceTargetController;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _titleFocusNode = FocusNode();
    _isPinned = widget.note?.isPinned ?? false;
    _category = widget.note?.category ?? AppThemePresets.noteCategories.first;
    _colorIndex = widget.note?.colorIndex;

    final initialBlocks = widget.note?.effectiveBlocks ?? [];
    if (initialBlocks.isEmpty) {
      final firstId = _newId();
      _blocks = [
        NoteBlock(id: firstId, type: NoteBlockType.paragraph),
      ];
    } else {
      _blocks = List<NoteBlock>.from(initialBlocks);
    }

    for (final b in _blocks) {
      _ensureBlockControllers(b);
    }
    _voiceTargetController = _blockControllers[_blocks.first.id];
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  void _ensureBlockControllers(NoteBlock block) {
    _blockControllers.putIfAbsent(
      block.id,
      () => TextEditingController(text: block.text),
    );
    _blockFocusNodes.putIfAbsent(block.id, () => FocusNode());
  }

  @override
  void dispose() {
    if (_isListening) {
      _speechToText.stop();
    }
    _titleController.dispose();
    _titleFocusNode.dispose();
    for (final c in _blockControllers.values) {
      c.dispose();
    }
    for (final f in _blockFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  List<NoteBlock> _syncedBlocks() {
    return _blocks.map((b) {
      final c = _blockControllers[b.id];
      return c != null ? b.copyWith(text: c.text) : b;
    }).toList();
  }

  bool get _hasChanges {
    final title = _titleController.text.trim();
    final synced = _syncedBlocks();
    final hasNonEmptyBlock = synced.any(
      (b) =>
          b.text.trim().isNotEmpty ||
          b.type == NoteBlockType.image ||
          b.type == NoteBlockType.divider ||
          b.isChecked,
    );

    if (!_isEditing) {
      return title.isNotEmpty || hasNonEmptyBlock;
    }

    final original = widget.note!;
    final origBlocks = original.effectiveBlocks;
    if (original.title != title ||
        original.isPinned != _isPinned ||
        original.category != _category ||
        original.colorIndex != _colorIndex ||
        origBlocks.length != synced.length) {
      return true;
    }
    for (var i = 0; i < synced.length; i++) {
      if (synced[i].type != origBlocks[i].type ||
          synced[i].text != origBlocks[i].text ||
          synced[i].isChecked != origBlocks[i].isChecked ||
          synced[i].imagePath != origBlocks[i].imagePath) {
        return true;
      }
    }
    return false;
  }

  Note? _buildUpdatedNote() {
    final title = _titleController.text.trim();
    final synced = _syncedBlocks().where((b) {
      if (b.type == NoteBlockType.image || b.type == NoteBlockType.divider) {
        return true;
      }
      return b.text.trim().isNotEmpty;
    }).toList();

    if (title.isEmpty && synced.isEmpty) {
      return null;
    }

    final now = DateTime.now();
    if (_isEditing) {
      final original = widget.note!;
      return original.copyWith(
        title: title,
        isPinned: _isPinned,
        category: _category,
        colorIndex: _colorIndex,
        clearColorIndex: _colorIndex == null,
        blocks: synced,
        updatedAt: _hasChanges ? now : original.updatedAt,
      );
    }

    return Note(
      id: _newId(),
      title: title,
      createdAt: now,
      updatedAt: now,
      isPinned: _isPinned,
      category: _category,
      colorIndex: _colorIndex,
      blocks: synced,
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
    final draft = _buildUpdatedNote();
    if (draft == null) return;
    final text = draft.toShareableText();
    if (text.isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _confirmDelete() async {
    final shouldDelete = await AppConfirmDialog.showDeleteConfirmation(context);
    if (shouldDelete && mounted && !_hasPopped) {
      _hasPopped = true;
      Navigator.of(context).pop(const NoteEditorResult(deleted: true));
    }
  }

  TextEditingController _resolveVoiceTarget() {
    if (_titleFocused) return _titleController;
    if (_focusedBlockId != null && _blockControllers.containsKey(_focusedBlockId)) {
      return _blockControllers[_focusedBlockId]!;
    }
    if (_voiceTargetController != null) return _voiceTargetController!;
    if (_blocks.isNotEmpty) {
      final firstText = _blocks.firstWhere(
        (b) => b.type != NoteBlockType.divider,
        orElse: () => _blocks.first,
      );
      final controller = _blockControllers[firstText.id];
      if (controller != null) return controller;
    }
    return _titleController;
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

    final target = _resolveVoiceTarget();
    _voiceTargetController = target;
    _textBeforeVoice = target.text;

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

        final activeTarget = _voiceTargetController ?? target;
        final separator =
            _textBeforeVoice.isEmpty || _textBeforeVoice.endsWith('\n')
                ? ''
                : ' ';
        final combined = '$_textBeforeVoice$separator$spoken';
        activeTarget.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );
      },
    );
  }

  void _addBlock(NoteBlockType type, {String? imagePath, String text = ''}) {
    final newBlock = NoteBlock(
      id: '${_newId()}_${_blocks.length}',
      type: type,
      text: text,
      imagePath: imagePath,
    );
    _ensureBlockControllers(newBlock);

    final insertIndex = _focusedBlockId != null
        ? (_blocks.indexWhere((b) => b.id == _focusedBlockId) + 1)
            .clamp(0, _blocks.length)
        : _blocks.length;

    setState(() {
      _blocks.insert(insertIndex, newBlock);
      _focusedBlockId = newBlock.id;
      _titleFocused = false;
      _voiceTargetController = _blockControllers[newBlock.id];
    });

    if (type != NoteBlockType.divider && type != NoteBlockType.image) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _blockFocusNodes[newBlock.id]?.requestFocus();
      });
    }
  }

  Future<void> _pickImageBlock() async {
    final sourceChoice = await ImageSourceDialog.show(context);
    if (sourceChoice == null) return;

    final picked = await _imagePicker.pickImage(
      source: sourceChoice == PickImageSourceChoice.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 85,
    );

    if (picked != null && mounted) {
      _addBlock(NoteBlockType.image, imagePath: picked.path);
    }
  }

  Future<void> _showAddBlockSheet() async {
    final selected = await showDialog<NoteBlockType>(
      context: context,
      builder: (_) => AppDialogShell(
        title: AppStrings.addBlockLabel,
        icon: Icons.widgets_rounded,
        content: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            AppActionChipButton(
              icon: Icons.notes_rounded,
              label: AppStrings.blockParagraph,
              onTap: () => Navigator.of(context).pop(NoteBlockType.paragraph),
            ),
            AppActionChipButton(
              icon: Icons.title_rounded,
              label: AppStrings.blockHeading,
              onTap: () => Navigator.of(context).pop(NoteBlockType.heading),
            ),
            AppActionChipButton(
              icon: Icons.checklist_rounded,
              label: AppStrings.blockChecklist,
              onTap: () => Navigator.of(context).pop(NoteBlockType.checklist),
            ),
            AppActionChipButton(
              icon: Icons.add_photo_alternate_rounded,
              label: AppStrings.blockImage,
              onTap: () => Navigator.of(context).pop(NoteBlockType.image),
            ),
            AppActionChipButton(
              icon: Icons.format_quote_rounded,
              label: AppStrings.blockQuote,
              onTap: () => Navigator.of(context).pop(NoteBlockType.quote),
            ),
            AppActionChipButton(
              icon: Icons.horizontal_rule_rounded,
              label: AppStrings.blockDivider,
              onTap: () => Navigator.of(context).pop(NoteBlockType.divider),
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
      ),
    );

    if (selected == null || !mounted) return;
    if (selected == NoteBlockType.image) {
      await _pickImageBlock();
    } else {
      _addBlock(selected);
    }
  }

  void _insertTimestamp() {
    final stamp = JalaliDateFormatter.formatFull(DateTime.now());
    final target = _resolveVoiceTarget();
    final text = target.text;
    final selection = target.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, '$stamp ');
    target.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + stamp.length + 1),
    );
  }

  void _moveBlock(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _blocks.length) return;
    setState(() {
      final item = _blocks.removeAt(index);
      _blocks.insert(target, item);
    });
  }

  void _removeBlock(int index) {
    final removed = _blocks[index];
    setState(() {
      _blocks.removeAt(index);
      if (_focusedBlockId == removed.id) {
        _focusedBlockId = null;
      }
      if (_blocks.isEmpty) {
        final fallback = NoteBlock(id: _newId(), type: NoteBlockType.paragraph);
        _ensureBlockControllers(fallback);
        _blocks.add(fallback);
      }
    });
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
          automaticallyImplyLeading: false,
          title: Text(
            _isEditing
                ? AppStrings.editNoteTitle
                : AppStrings.createNoteTitle,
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
            IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: AppStrings.backAndSaveTooltip,
              onPressed: _handleBack,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _toggleVoiceInput,
          tooltip: AppStrings.voiceInputLabel,
          backgroundColor:
              _isListening ? theme.colorScheme.error : theme.colorScheme.primary,
          child: Icon(_isListening ? Icons.stop_rounded : Icons.mic_rounded),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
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
                  color: theme.colorScheme.error.withValues(alpha: 0.12),
                  child: InkWell(
                    onTap: _toggleVoiceInput,
                    child: Row(
                      children: [
                        Icon(
                          Icons.graphic_eq_rounded,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.voiceListeningLabel,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.error,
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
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
                              final count = JalaliDateFormatter.toPersianDigits(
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
                    Focus(
                      onFocusChange: (hasFocus) {
                        if (hasFocus) {
                          setState(() {
                            _titleFocused = true;
                            _focusedBlockId = null;
                            _voiceTargetController = _titleController;
                          });
                        }
                      },
                      child: TextField(
                        controller: _titleController,
                        focusNode: _titleFocusNode,
                        style: theme.textTheme.titleLarge?.copyWith(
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
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final cat in AppThemePresets.noteCategories)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(cat),
                                selected: _category == cat,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setState(() => _category = cat),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(
                          AppThemePresets.noteBackgrounds.length,
                          (index) {
                            final bg = AppThemePresets.noteBackgrounds[index];
                            final selected = _colorIndex == index;
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: InkWell(
                                onTap: () => setState(
                                  () => _colorIndex = selected ? null : index,
                                ),
                                customBorder: const CircleBorder(),
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: bg.resolve(theme.brightness),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outline
                                              .withValues(alpha: 0.4),
                                      width: selected ? 2.5 : 1,
                                    ),
                                  ),
                                  child: selected
                                      ? Icon(
                                          Icons.check,
                                          size: 14,
                                          color: theme.colorScheme.primary,
                                        )
                                      : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Divider(
                      height: 20,
                      thickness: 1,
                      color: theme.colorScheme.outlineVariant
                          .withValues(alpha: 0.5),
                    ),
                    for (var i = 0; i < _blocks.length; i++)
                      BlockEditorItem(
                        key: ValueKey(_blocks[i].id),
                        block: _blocks[i],
                        controller: _blockControllers[_blocks[i].id]!,
                        focusNode: _blockFocusNodes[_blocks[i].id]!,
                        isFocused: _focusedBlockId == _blocks[i].id,
                        canMoveUp: i > 0,
                        canMoveDown: i < _blocks.length - 1,
                        onFocusChanged: (hasFocus) {
                          if (hasFocus) {
                            setState(() {
                              _titleFocused = false;
                              _focusedBlockId = _blocks[i].id;
                              _voiceTargetController =
                                  _blockControllers[_blocks[i].id];
                            });
                          }
                        },
                        onChanged: (text) {
                          _blocks[i] = _blocks[i].copyWith(text: text);
                        },
                        onToggleCheck: (checked) {
                          setState(() {
                            _blocks[i] = _blocks[i].copyWith(isChecked: checked);
                          });
                        },
                        onChecklistSubmitted: () =>
                            _addBlock(NoteBlockType.checklist),
                        onMoveUp: () => _moveBlock(i, -1),
                        onMoveDown: () => _moveBlock(i, 1),
                        onDelete: () => _removeBlock(i),
                        onImageTap: _blocks[i].imagePath != null
                            ? () => _previewImage(_blocks[i].imagePath!)
                            : null,
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => _addBlock(NoteBlockType.checklist),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text(AppStrings.addNewItemLabel),
                      ),
                    ),
                  ],
                ),
              ),
              _GutenbergToolbar(
                isPinned: _isPinned,
                onAddBlockTap: _showAddBlockSheet,
                onChecklistTap: () => _addBlock(NoteBlockType.checklist),
                onImageTap: _pickImageBlock,
                onHeadingTap: () => _addBlock(NoteBlockType.heading),
                onQuoteTap: () => _addBlock(NoteBlockType.quote),
                onTimestampTap: _insertTimestamp,
                onPinTap: () => setState(() => _isPinned = !_isPinned),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GutenbergToolbar extends StatelessWidget {
  const _GutenbergToolbar({
    required this.isPinned,
    required this.onAddBlockTap,
    required this.onChecklistTap,
    required this.onImageTap,
    required this.onHeadingTap,
    required this.onQuoteTap,
    required this.onTimestampTap,
    required this.onPinTap,
  });

  final bool isPinned;
  final VoidCallback onAddBlockTap;
  final VoidCallback onChecklistTap;
  final VoidCallback onImageTap;
  final VoidCallback onHeadingTap;
  final VoidCallback onQuoteTap;
  final VoidCallback onTimestampTap;
  final VoidCallback onPinTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.96),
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
              icon: Icons.add_box_rounded,
              label: AppStrings.addBlockLabel,
              isActive: true,
              onTap: onAddBlockTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.checklist_rounded,
              label: AppStrings.blockChecklist,
              onTap: onChecklistTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.add_photo_alternate_rounded,
              label: AppStrings.addImageLabel,
              onTap: onImageTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.title_rounded,
              label: AppStrings.blockHeading,
              onTap: onHeadingTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.format_quote_rounded,
              label: AppStrings.blockQuote,
              onTap: onQuoteTap,
            ),
            const SizedBox(width: 8),
            AppActionChipButton(
              icon: Icons.schedule_rounded,
              label: AppStrings.insertTimestampLabel,
              onTap: onTimestampTap,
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
