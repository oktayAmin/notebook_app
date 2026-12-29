import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/ai_config.dart';
import '../models/note.dart';
import '../services/ai_agent_service.dart';
import '../widgets/app_buttons.dart';

/// Interactive AI Notes Agent screen that answers user questions grounded in
/// all notes and their chronological progression.
class AiAgentScreen extends StatefulWidget {
  const AiAgentScreen({
    super.key,
    required this.notes,
    required this.aiSettingsListenable,
    required this.agentService,
    required this.onOpenAiSettings,
    required this.onSaveResponseAsNote,
  });

  final List<Note> notes;
  final ValueListenable<AiSettings> aiSettingsListenable;
  final AiAgentService agentService;
  final VoidCallback onOpenAiSettings;
  final ValueChanged<String> onSaveResponseAsNote;

  @override
  State<AiAgentScreen> createState() => _AiAgentScreenState();
}

class _AiAgentScreenState extends State<AiAgentScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<AiChatMessage> _messages = [
    const AiChatMessage(isUser: false, text: AppStrings.aiAgentWelcome),
  ];
  bool _isSending = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? presetQuestion]) async {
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

    setState(() {
      _messages.add(AiChatMessage(isUser: true, text: text));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final reply = await widget.agentService.askAgent(
        config: config,
        notes: widget.notes,
        history: _messages.sublist(1, _messages.length - 1),
        question: text,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(AiChatMessage(isUser: false, text: reply));
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          AiChatMessage(
            isUser: false,
            text: e.toString().replaceFirst('Exception: ', ''),
            isError: true,
          ),
        );
        _isSending = false;
      });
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: theme.colorScheme.error.withValues(alpha: 0.1),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: theme.colorScheme.error),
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
              itemCount: _messages.length + (_isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isSending && index == _messages.length) {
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
                            'در حال تحلیل یادداشت‌ها...',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final msg = _messages[index];
                return Align(
                  alignment: msg.isUser
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.82,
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
                                    content:
                                        Text(AppStrings.aiSavedAsNoteMessage),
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
              child: Row(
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
                        fillColor: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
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
                  FloatingActionButton.small(
                    onPressed: _isSending ? null : () => _send(),
                    child: const Icon(Icons.send_rounded),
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
