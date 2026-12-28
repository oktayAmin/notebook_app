import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';

/// Reusable empty state displayed when no notes exist or search has no matches.
class EmptyNotesView extends StatelessWidget {
  const EmptyNotesView({super.key, required this.hasSearch});

  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasSearch
                  ? AppStrings.emptySearchTitle
                  : AppStrings.emptyNotesMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? AppStrings.emptySearchHint
                  : AppStrings.emptyNotesHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
