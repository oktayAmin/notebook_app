import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_strings.dart';
import '../services/app_lock_service.dart';
import 'app_buttons.dart';
import 'app_dialogs.dart';

/// Custom dialog for setting up a password + secret question + generating
/// an offline master recovery code.
class SetupLockDialog extends StatefulWidget {
  const SetupLockDialog({super.key, required this.lockService});

  final AppLockService lockService;

  static Future<String?> show(
    BuildContext context, {
    required AppLockService lockService,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => SetupLockDialog(lockService: lockService),
    );
  }

  @override
  State<SetupLockDialog> createState() => _SetupLockDialogState();
}

class _SetupLockDialogState extends State<SetupLockDialog> {
  final _pwController = TextEditingController();
  final _confirmController = TextEditingController();
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pwController.dispose();
    _confirmController.dispose();
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pw = _pwController.text.trim();
    final confirm = _confirmController.text.trim();
    final q = _questionController.text.trim();
    final a = _answerController.text.trim();

    if (pw.length < 4) {
      setState(() => _error = AppStrings.passwordTooShortError);
      return;
    }
    if (pw != confirm) {
      setState(() => _error = AppStrings.passwordMismatchError);
      return;
    }
    if (q.isEmpty || a.isEmpty) {
      setState(() => _error = AppStrings.emptySecretFieldsError);
      return;
    }

    final code = await widget.lockService.enableLock(
      password: pw,
      secretQuestion: q,
      secretAnswer: a,
    );
    if (mounted) {
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: AppStrings.setPasswordTitle,
      icon: Icons.security_rounded,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _pwController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: AppStrings.passwordLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: AppStrings.confirmPasswordLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: AppStrings.secretQuestionLabel,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _answerController,
              decoration: const InputDecoration(
                labelText: AppStrings.secretAnswerLabel,
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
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
          icon: Icons.lock_rounded,
          compact: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

/// Shows the generated offline master recovery code with a copy button.
class RecoveryCodeDialog extends StatelessWidget {
  const RecoveryCodeDialog({super.key, required this.recoveryCode});

  final String recoveryCode;

  static Future<void> show(BuildContext context, String code) {
    return showDialog<void>(
      context: context,
      builder: (_) => RecoveryCodeDialog(recoveryCode: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppDialogShell(
      title: AppStrings.recoveryCodeTitle,
      icon: Icons.vpn_key_rounded,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.recoveryCodeDescription,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.4),
              ),
            ),
            child: SelectableText(
              recoveryCode,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: AppStrings.copyCodeButton,
          icon: Icons.copy_rounded,
          variant: AppButtonVariant.secondary,
          compact: true,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: recoveryCode));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text(AppStrings.codeCopiedMessage)),
            );
          },
        ),
        AppButton(
          label: AppStrings.okButton,
          compact: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
