import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';

/// Reusable empty state matching the clean centered layout.
class EmptyNotesView extends StatelessWidget {
  const EmptyNotesView({super.key, required this.hasSearch});

  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          hasSearch
              ? AppStrings.emptySearchTitle
              : AppStrings.emptyNotesMessage,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
