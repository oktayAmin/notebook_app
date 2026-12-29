import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../models/ai_config.dart';
import '../services/model_fetcher_service.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialogs.dart';

/// Settings screen for configuring GPT (OpenAI), Claude (Anthropic),
/// Gemini (Google), and Custom OpenAI-compatible API providers,
/// with live model fetching from the API Key and custom model entry.
class AiSettingsScreen extends StatelessWidget {
  const AiSettingsScreen({
    super.key,
    required this.aiSettingsListenable,
    required this.onAiSettingsChanged,
    this.modelFetcher,
  });

  final ValueListenable<AiSettings> aiSettingsListenable;
  final ValueChanged<AiSettings> onAiSettingsChanged;
  final ModelFetcherService? modelFetcher;

  Future<void> _editProvider(
    BuildContext context,
    AiSettings current,
    AiProviderType type,
  ) async {
    final existing = current.configFor(type);
    final keyController = TextEditingController(text: existing.apiKey);
    final newModelController = TextEditingController();
    final urlController = TextEditingController(text: existing.effectiveBaseUrl);
    final fetcher = modelFetcher ?? ModelFetcherService();

    var selectedModel = existing.effectiveModel;
    var customModels = List<String>.from(existing.customModels);
    var obscureKey = true;
    var isFetching = false;
    String? fetchMessage;
    var fetchError = false;

    List<String> buildModels() {
      final all = <String>[...existing.presetModels];
      for (final m in customModels) {
        if (m.trim().isNotEmpty && !all.contains(m.trim())) {
          all.add(m.trim());
        }
      }
      if (!all.contains(selectedModel) && selectedModel.trim().isNotEmpty) {
        all.add(selectedModel.trim());
      }
      return all;
    }

    final saved = await showDialog<AiProviderConfig>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final theme = Theme.of(context);
          final models = buildModels();

          void addCustomModel() {
            final name = newModelController.text.trim();
            if (name.isEmpty) return;
            setDialogState(() {
              if (!customModels.contains(name) &&
                  !existing.presetModels.contains(name)) {
                customModels.add(name);
              }
              selectedModel = name;
              newModelController.clear();
            });
          }

          Future<void> fetchFromApi() async {
            setDialogState(() {
              isFetching = true;
              fetchMessage = null;
              fetchError = false;
            });
            try {
              final fetched = await fetcher.fetchModels(
                existing.copyWith(
                  apiKey: keyController.text.trim(),
                  baseUrl: urlController.text.trim(),
                ),
              );
              setDialogState(() {
                customModels = [
                  ...fetched,
                  ...customModels.where((m) => !fetched.contains(m)),
                ];
                selectedModel = fetched.first;
                isFetching = false;
                fetchMessage =
                    '${AppStrings.fetchedModelsSuccess} (${fetched.length})';
                fetchError = false;
              });
            } catch (e) {
              setDialogState(() {
                isFetching = false;
                fetchMessage = e.toString().replaceFirst('Exception: ', '');
                fetchError = true;
              });
            }
          }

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
                  const SizedBox(height: 10),
                  AppButton(
                    label: isFetching
                        ? AppStrings.fetchingModelsLabel
                        : AppStrings.fetchModelsButton,
                    icon: Icons.cloud_download_outlined,
                    variant: AppButtonVariant.secondary,
                    compact: true,
                    onPressed: isFetching ? null : fetchFromApi,
                  ),
                  if (fetchMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      fetchMessage!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: fetchError
                            ? theme.colorScheme.error
                            : Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    AppStrings.modelListLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: models.map((modelName) {
                      final isSelected = selectedModel == modelName;
                      final isCustom = customModels.contains(modelName) &&
                          !existing.presetModels.contains(modelName);
                      return InputChip(
                        label: Text(
                          modelName,
                          textDirection: TextDirection.ltr,
                        ),
                        selected: isSelected,
                        onSelected: (_) =>
                            setDialogState(() => selectedModel = modelName),
                        onDeleted: isCustom
                            ? () {
                                setDialogState(() {
                                  customModels.remove(modelName);
                                  if (selectedModel == modelName) {
                                    selectedModel = existing.defaultModel;
                                  }
                                });
                              }
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newModelController,
                          textDirection: TextDirection.ltr,
                          onSubmitted: (_) => addCustomModel(),
                          decoration: const InputDecoration(
                            labelText: AppStrings.addCustomModelHint,
                            hintText: 'gemini-2.5-flash / gpt-4.1...',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppButton(
                        label: AppStrings.addModelButton,
                        icon: Icons.add_rounded,
                        variant: AppButtonVariant.secondary,
                        compact: true,
                        onPressed: addCustomModel,
                      ),
                    ],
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
                  final pendingModel = newModelController.text.trim();
                  if (pendingModel.isNotEmpty) {
                    if (!customModels.contains(pendingModel) &&
                        !existing.presetModels.contains(pendingModel)) {
                      customModels.add(pendingModel);
                    }
                    selectedModel = pendingModel;
                  }
                  Navigator.of(context).pop(
                    existing.copyWith(
                      apiKey: keyController.text.trim(),
                      model: selectedModel,
                      baseUrl: urlController.text.trim(),
                      customModels: customModels,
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

  void _selectModelInline(
    AiSettings current,
    AiProviderType type,
    String model,
  ) {
    final existing = current.configFor(type);
    final updatedConfigs =
        Map<AiProviderType, AiProviderConfig>.from(current.configs);
    updatedConfigs[type] = existing.copyWith(model: model);
    onAiSettingsChanged(
      current.copyWith(activeProvider: type, configs: updatedConfigs),
    );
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
                  onModelSelected: (m) => _selectModelInline(current, type, m),
                  onConfigure: () => _editProvider(context, current, type),
                ),
                const SizedBox(height: 12),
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
    required this.onModelSelected,
    required this.onConfigure,
  });

  final AiProviderConfig config;
  final bool isActive;
  final VoidCallback onSelect;
  final ValueChanged<String> onModelSelected;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final models = config.availableModels;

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final model in models)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(
                            model,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.labelSmall,
                          ),
                          visualDensity: VisualDensity.compact,
                          selected: config.effectiveModel == model,
                          onSelected: (_) => onModelSelected(model),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
