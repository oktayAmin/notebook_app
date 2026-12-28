import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import 'app_buttons.dart';
import 'app_dialogs.dart';

class SelectableOption<T> {
  const SelectableOption({
    required this.value,
    required this.label,
    this.fontFamily,
  });

  final T value;
  final String label;
  final String? fontFamily;
}

/// Custom styled radio selection dialog using [AppDialogShell].
class RadioOptionDialog<T> extends StatelessWidget {
  const RadioOptionDialog({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
    this.icon = Icons.tune_rounded,
  });

  final String title;
  final List<SelectableOption<T>> options;
  final T selectedValue;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppDialogShell(
      title: title,
      icon: icon,
      content: SingleChildScrollView(
        child: RadioGroup<T>(
          groupValue: selectedValue,
          onChanged: (value) => Navigator.of(context).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((option) {
              final isSelected = option.value == selectedValue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: isSelected
                      ? theme.colorScheme.primary.withValues(alpha: 0.08)
                      : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.4)
                          : Colors.transparent,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: RadioListTile<T>(
                    value: option.value,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      option.label,
                      style: option.fontFamily != null
                          ? TextStyle(fontFamily: option.fontFamily)
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
      actions: [
        AppButton(
          label: AppStrings.cancelButton,
          variant: AppButtonVariant.ghost,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class ColorSwatchOption<T> {
  const ColorSwatchOption({
    required this.value,
    required this.label,
    required this.color,
  });

  final T value;
  final String label;
  final Color color;
}

/// Custom styled color palette picker dialog using [AppDialogShell].
class ColorSwatchDialog<T> extends StatelessWidget {
  const ColorSwatchDialog({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
    this.icon = Icons.palette_rounded,
  });

  final String title;
  final List<ColorSwatchOption<T>> options;
  final T selectedValue;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppDialogShell(
      title: title,
      icon: icon,
      content: Wrap(
        spacing: 14,
        runSpacing: 14,
        alignment: WrapAlignment.center,
        children: options.map((option) {
          final isSelected = option.value == selectedValue;
          return InkWell(
            onTap: () => Navigator.of(context).pop(option.value),
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: option.color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.outline.withValues(alpha: 0.4),
                      width: isSelected ? 3 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: option.color.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          size: 22,
                          color: option.color.computeLuminance() > 0.5
                              ? Colors.black87
                              : Colors.white,
                        )
                      : null,
                ),
                const SizedBox(height: 4),
                Text(
                  option.label,
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          );
        }).toList(),
      ),
      actions: [
        AppButton(
          label: AppStrings.cancelButton,
          variant: AppButtonVariant.ghost,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
