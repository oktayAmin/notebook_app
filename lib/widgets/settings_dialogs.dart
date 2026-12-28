import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';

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

/// Generic radio selection dialog used for Font Family, Font Size, etc.
class RadioOptionDialog<T> extends StatelessWidget {
  const RadioOptionDialog({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
  });

  final String title;
  final List<SelectableOption<T>> options;
  final T selectedValue;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      content: SingleChildScrollView(
        child: RadioGroup<T>(
          groupValue: selectedValue,
          onChanged: (value) => Navigator.of(context).pop(value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((option) {
              return RadioListTile<T>(
                value: option.value,
                title: Text(
                  option.label,
                  style: option.fontFamily != null
                      ? TextStyle(fontFamily: option.fontFamily)
                      : null,
                ),
              );
            }).toList(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancelButton),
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

/// Reusable color palette picker dialog.
class ColorSwatchDialog<T> extends StatelessWidget {
  const ColorSwatchDialog({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
  });

  final String title;
  final List<ColorSwatchOption<T>> options;
  final T selectedValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(title),
      content: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: options.map((option) {
          final isSelected = option.value == selectedValue;
          return InkWell(
            onTap: () => Navigator.of(context).pop(option.value),
            borderRadius: BorderRadius.circular(24),
            child: Tooltip(
              message: option.label,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: option.color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.outline.withValues(alpha: 0.4),
                    width: isSelected ? 3 : 1,
                  ),
                ),
                child: isSelected
                    ? Icon(
                        Icons.check,
                        size: 20,
                        color: option.color.computeLuminance() > 0.5
                            ? Colors.black87
                            : Colors.white,
                      )
                    : null,
              ),
            ),
          );
        }).toList(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancelButton),
        ),
      ],
    );
  }
}
