import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/ai_config.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialogs.dart';

/// Settings screen for configuring GPT (OpenAI), Claude (Anthropic),
/// Gemini (Google), and Custom OpenAI-compatible API providers with
/// fast manual model name entry.
class AiSettingsScreen extends StatelessWidget {
  const AiSettingsScreen({
    super.key,
    required this.aiSettingsListenable,
    required this.onAiSettingsChanged,
  });

  final ValueListenable<AiSettings> aiSettingsListenable;
  final ValueChanged<AiSettings> onAiSettingsChanged;

  Future<void> _editProvider(
    BuildContext context,
    AiSettings current,
    AiProviderType type,
  ) async {
    final existing = current.configFor(type);
    final keyController = TextEditingController(text: existing.apiKey);
    final modelController = TextEditingController(text: existing.effectiveModel);
    final urlController = TextEditingController(text: existing.effectiveBaseUrl);
    var obscureKey = true;

    final saved = await showDialog<AiProviderConfig>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AppDialogShell(
            title: existing.displayName,
            icon: Icons.smart_toy_rounded,
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: keyController,
                    textDirection: TextDirection.ltr,
                    obscureText: obscureKey,
                    decoration: InputDecoration(
                      labelText: AppStrings.apiKeyLabel,
                      hintText: 'sk-... / AIza...',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setDialogState(() => obscureKey = !obscureKey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: modelController,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: AppStrings.modelNameLabel,
                      hintText: existing.defaultModel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlController,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: AppStrings.baseUrlLabel,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              AppButton(
                label: AppStrings.cancelButton,
                variant: AppButtonVariant.ghost,
                compact: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
              AppButton(
                label: AppStrings.saveButton,
                icon: Icons.check_rounded,
                compact: true,
                onPressed: () {
                  Navigator.of(context).pop(
                    existing.copyWith(
                      apiKey: keyController.text.trim(),
                      model: modelController.text.trim(),
                      baseUrl: urlController.text.trim(),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );

    if (saved != null) {
      final updatedConfigs =
          Map<AiProviderType, AiProviderConfig>.from(current.configs);
      updatedConfigs[type] = saved;
      final updated = current.copyWith(
        activeProvider: saved.isConfigured ? type : current.activeProvider,
        configs: updatedConfigs,
      );
      onAiSettingsChanged(updated);
    }
  }

  void _selectActive(AiSettings current, AiProviderType type) {
    onAiSettingsChanged(current.copyWith(activeProvider: type));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(AppStrings.aiSettingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: AppStrings.backAndSaveTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: ValueListenableBuilder<AiSettings>(
        valueListenable: aiSettingsListenable,
        builder: (context, current, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                AppStrings.activeAiProviderTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              for (final type in AiProviderType.values) ...[
                _ProviderCard(
                  config: current.configFor(type),
                  isActive: current.activeProvider == type,
                  onSelect: () => _selectActive(current, type),
                  onConfigure: () => _editProvider(context, current, type),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.config,
    required this.isActive,
    required this.onSelect,
    required this.onConfigure,
  });

  final AiProviderConfig config;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: isActive ? 2 : 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isActive
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isActive ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                isActive
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.displayName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      config.effectiveModel,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: config.isConfigured
                      ? Colors.green.withValues(alpha: 0.14)
                      : theme.colorScheme.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  config.isConfigured
                      ? AppStrings.aiConfiguredBadge
                      : AppStrings.aiNotConfiguredBadge,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: config.isConfigured
                        ? Colors.green.shade700
                        : theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: onConfigure,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
