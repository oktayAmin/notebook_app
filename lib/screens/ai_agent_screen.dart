import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/constants/app_strings.dart';
import '../core/utils/jalali_date.dart';
import '../models/ai_chat_session.dart';
import '../models/ai_config.dart';
import '../models/note.dart';
import '../services/ai_agent_service.dart';
import '../services/ai_chat_storage.dart';
import '../widgets/app_buttons.dart';

/// Interactive AI Notes Agent screen with persisted chat history list,
/// Telegram-style Voice-to-Chat input, and live execution of note actions.
class AiAgentScreen extends StatefulWidget {
  const AiAgentScreen({
    super.key,
    required this.notes,
    required this.onNotesUpdated,
    required this.aiSettingsListenable,
    required this.agentService,
    required this.chatStorage,
    required this.onOpenAiSettings,
    required this.onSaveResponseAsNote,
  });

  final List<Note> notes;
  final Future<void> Function(List<Note> updatedNotes) onNotesUpdated;
  final ValueListenable<AiSettings> aiSettingsListenable;
  final AiAgentService agentService;
  final AiChatStorage chatStorage;
  final VoidCallback onOpenAiSettings;
  final ValueChanged<String> onSaveResponseAsNote;

  @override
  State<AiAgentScreen> createState() => _AiAgentScreenState();
}

class _AiAgentScreenState extends State<AiAgentScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speechToText = SpeechToText();

  late List<Note> _liveNotes;
  List<AiChatSession> _sessions = [];
  late AiChatSession _activeSession;
  bool _isSending = false;
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _hasText = false;
  String _recognizedVoiceText = '';

  @override
  void initState() {
    super.initState();
    _liveNotes = List<Note>.from(widget.notes);
    _activeSession = _createEmptySession();
    _inputController.addListener(() {
      final nonEmpty = _inputController.text.trim().isNotEmpty;
      if (nonEmpty != _hasText) {
        setState(() => _hasText = nonEmpty);
      }
    });
    _loadChatHistory();
  }

  AiChatSession _createEmptySession() {
    return AiChatSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: AppStrings.newChatTooltip,
      updatedAt: DateTime.now(),
      messages: const [
        AiChatMessage(isUser: false, text: AppStrings.aiAgentWelcome),
      ],
    );
  }

  Future<void> _loadChatHistory() async {
    final loaded = await widget.chatStorage.loadSessions();
    if (!mounted) return;
    setState(() {
      _sessions = loaded;
      if (_sessions.isNotEmpty) {
        _activeSession = _sessions.first;
      }
    });
  }

  Future<void> _saveActiveSession() async {
    final idx = _sessions.indexWhere((s) => s.id == _activeSession.id);
    final updatedList = List<AiChatSession>.from(_sessions);
    if (idx >= 0) {
      updatedList[idx] = _activeSession;
    } else {
      updatedList.insert(0, _activeSession);
    }
    updatedList.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _sessions = updatedList;
    await widget.chatStorage.saveSessions(_sessions);
  }

  void _startNewChat() {
    setState(() {
      _activeSession = _createEmptySession();
    });
  }

  Future<void> _toggleTelegramVoice({bool autoSendOnStop = true}) async {
    if (_isListening) {
      await _speechToText.stop();
      final spoken = _recognizedVoiceText.trim().isNotEmpty
          ? _recognizedVoiceText.trim()
          : _inputController.text.trim();
      if (mounted) {
        setState(() => _isListening = false);
      }
      if (autoSendOnStop && spoken.isNotEmpty) {
        _inputController.clear();
        _recognizedVoiceText = '';
        await _send(spoken);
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

    _recognizedVoiceText = '';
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
        _recognizedVoiceText = spoken;
        _inputController.value = TextEditingValue(
          text: spoken,
          selection: TextSelection.collapsed(offset: spoken.length),
        );
      },
    );
  }

  Future<void> _cancelVoice() async {
    await _speechToText.cancel();
    _recognizedVoiceText = '';
    _inputController.clear();
    if (mounted) {
      setState(() => _isListening = false);
    }
  }

  Future<void> _openChatHistory() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.chatHistoryTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      AppButton(
                        label: AppStrings.newChatTooltip,
                        icon: Icons.add_comment_outlined,
                        compact: true,
                        onPressed: () {
                          Navigator.of(context).pop();
                          _startNewChat();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_sessions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        AppStrings.emptyChatHistory,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _sessions.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final session = _sessions[index];
                          final isSelected = session.id == _activeSession.id;
                          return ListTile(
                            selected: isSelected,
                            selectedTileColor:
                                theme.colorScheme.primary.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            leading: Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            title: Text(
                              session.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              JalaliDateFormatter.formatFull(session.updatedAt),
                              style: theme.textTheme.labelSmall,
                            ),
                            trailing: IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: theme.colorScheme.error,
                              ),
                              tooltip: AppStrings.deleteChatTooltip,
                              onPressed: () async {
                                final updated = List<AiChatSession>.from(
                                  _sessions,
                                )..removeWhere((s) => s.id == session.id);
                                await widget.chatStorage.saveSessions(updated);
                                if (!mounted) return;
                                setState(() {
                                  _sessions = updated;
                                  if (_activeSession.id == session.id) {
                                    _activeSession = _sessions.isNotEmpty
                                        ? _sessions.first
                                        : _createEmptySession();
                                  }
                                });
                                setSheetState(() {});
                              },
                            ),
                            onTap: () {
                              setState(() => _activeSession = session);
                              Navigator.of(context).pop();
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    if (_isListening) {
      _speechToText.stop();
    }
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? presetQuestion]) async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
    }

    final text = (presetQuestion ?? _inputController.text).trim();
    if (text.isEmpty || _isSending) return;

    final config = widget.aiSettingsListenable.value.activeConfig;
    if (!config.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.aiNoKeyWarning)),
      );
      return;
    }

    if (presetQuestion == null) {
      _inputController.clear();
    }

    final isFirstUserMessage =
        _activeSession.messages.where((m) => m.isUser).isEmpty;
    final nextMessages = [
      ..._activeSession.messages,
      AiChatMessage(isUser: true, text: text),
    ];

    setState(() {
      _activeSession = _activeSession.copyWith(
        title: isFirstUserMessage ? text : _activeSession.title,
        updatedAt: DateTime.now(),
        messages: nextMessages,
      );
      _isSending = true;
    });
    await _saveActiveSession();
    _scrollToBottom();

    try {
      final result = await widget.agentService.askAgent(
        config: config,
        notes: _liveNotes,
        history: nextMessages.sublist(1, nextMessages.length - 1),
        question: text,
      );

      var appliedSummaries = const <String>[];
      if (result.actions.isNotEmpty) {
        final applied = widget.agentService.applyActions(
          _liveNotes,
          result.actions,
        );
        _liveNotes = applied.notes;
        appliedSummaries = applied.summaries;
        await widget.onNotesUpdated(_liveNotes);
      }

      if (!mounted) return;
      setState(() {
        _activeSession = _activeSession.copyWith(
          updatedAt: DateTime.now(),
          messages: [
            ..._activeSession.messages,
            AiChatMessage(
              isUser: false,
              text: result.reply,
              appliedActions: appliedSummaries,
            ),
          ],
        );
        _isSending = false;
      });
      await _saveActiveSession();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _activeSession = _activeSession.copyWith(
          updatedAt: DateTime.now(),
          messages: [
            ..._activeSession.messages,
            AiChatMessage(
              isUser: false,
              text: e.toString().replaceFirst('Exception: ', ''),
              isError: true,
            ),
          ],
        );
        _isSending = false;
      });
      await _saveActiveSession();
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<AiSettings>(
      valueListenable: widget.aiSettingsListenable,
      builder: (context, aiSettings, _) {
        final activeConfig = aiSettings.activeConfig;
        final messages = _activeSession.messages;

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(AppStrings.aiAgentTitle),
                Text(
                  '${activeConfig.displayName} • ${activeConfig.effectiveModel}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history_rounded),
                tooltip: AppStrings.chatHistoryTitle,
                onPressed: _openChatHistory,
              ),
              IconButton(
                icon: const Icon(Icons.add_comment_outlined),
                tooltip: AppStrings.newChatTooltip,
                onPressed: _startNewChat,
              ),
              IconButton(
                icon: const Icon(Icons.key_rounded),
                tooltip: AppStrings.aiSettingsTitle,
                onPressed: widget.onOpenAiSettings,
              ),
              IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: AppStrings.backAndSaveTooltip,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          body: Column(
            children: [
              if (!activeConfig.isConfigured)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: theme.colorScheme.error.withValues(alpha: 0.1),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.aiNoKeyWarning,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                      AppButton(
                        label: AppStrings.settingsTitle,
                        compact: true,
                        variant: AppButtonVariant.secondary,
                        onPressed: widget.onOpenAiSettings,
                      ),
                    ],
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Row(
                  children: [
                    AppActionChipButton(
                      icon: Icons.trending_up_rounded,
                      label: AppStrings.aiPromptSummary,
                      onTap: () => _send(AppStrings.aiPromptSummary),
                    ),
                    const SizedBox(width: 8),
                    AppActionChipButton(
                      icon: Icons.checklist_rounded,
                      label: AppStrings.aiPromptTodo,
                      onTap: () => _send(AppStrings.aiPromptTodo),
                    ),
                    const SizedBox(width: 8),
                    AppActionChipButton(
                      icon: Icons.lightbulb_outline_rounded,
                      label: AppStrings.aiPromptInsights,
                      onTap: () => _send(AppStrings.aiPromptInsights),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isSending && index == messages.length) {
                      return Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'در حال تحلیل و اجرا...',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final msg = messages[index];
                    return Align(
                      alignment: msg.isUser
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.84,
                        ),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: msg.isError
                              ? theme.colorScheme.error.withValues(alpha: 0.12)
                              : msg.isUser
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(
                              msg.text,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: msg.isError
                                    ? theme.colorScheme.error
                                    : msg.isUser
                                        ? Colors.white
                                        : theme.colorScheme.onSurface,
                                height: 1.6,
                              ),
                            ),
                            if (msg.appliedActions.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: msg.appliedActions
                                    .map(
                                      (summary) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '✓ $summary',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: Colors.green.shade800,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            if (!msg.isUser && !msg.isError && index > 0) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: AppActionChipButton(
                                  icon: Icons.note_add_outlined,
                                  label: AppStrings.aiSaveAsNoteTooltip,
                                  onTap: () {
                                    widget.onSaveResponseAsNote(msg.text);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          AppStrings.aiSavedAsNoteMessage,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isListening)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.error,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'در حال شنیدن صدا... برای ارسال دکمه ارسال را بزنید',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _cancelVoice,
                                child: const Text(AppStrings.cancelButton),
                              ),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _inputController,
                              minLines: 1,
                              maxLines: 4,
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                hintText: AppStrings.aiAgentInputHint,
                                filled: true,
                                fillColor: theme
                                    .colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_isListening)
                            FloatingActionButton.small(
                              onPressed: () =>
                                  _toggleTelegramVoice(autoSendOnStop: true),
                              backgroundColor: theme.colorScheme.error,
                              tooltip: 'توقف و ارسال صدا',
                              child: const Icon(Icons.send_rounded),
                            )
                          else if (_hasText)
                            FloatingActionButton.small(
                              onPressed: _isSending ? null : () => _send(),
                              tooltip: 'ارسال',
                              child: const Icon(Icons.send_rounded),
                            )
                          else
                            FloatingActionButton.small(
                              onPressed: _isSending
                                  ? null
                                  : () => _toggleTelegramVoice(
                                        autoSendOnStop: true,
                                      ),
                              tooltip: AppStrings.voiceInputLabel,
                              child: const Icon(Icons.mic_rounded),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
