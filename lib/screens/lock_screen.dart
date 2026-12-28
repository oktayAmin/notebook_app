import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../services/app_lock_service.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_dialogs.dart';

/// Lock screen shown at startup when password lock is enabled,
/// supporting password unlock, secret question recovery, and offline recovery code.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.lockService,
    required this.nextScreen,
  });

  final AppLockService lockService;
  final Widget nextScreen;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  String? _errorText;
  AppLockState _lockState = const AppLockState();

  @override
  void initState() {
    super.initState();
    _loadLockState();
  }

  Future<void> _loadLockState() async {
    final state = await widget.lockService.loadState();
    if (!mounted) return;
    setState(() => _lockState = state);
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _unlockAndProceed() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => widget.nextScreen),
    );
  }

  Future<void> _tryUnlock() async {
    final ok = await widget.lockService.verifyPassword(_passwordController.text);
    if (!mounted) return;
    if (ok) {
      _unlockAndProceed();
    } else {
      setState(() => _errorText = AppStrings.wrongPasswordError);
    }
  }

  Future<void> _openRecoveryFlow() async {
    final mode = await showDialog<String>(
      context: context,
      builder: (_) => AppDialogShell(
        title: AppStrings.forgotPasswordButton,
        icon: Icons.lock_reset_rounded,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              label: AppStrings.recoverWithQuestionTitle,
              icon: Icons.help_outline_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop('question'),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: AppStrings.recoverWithCodeTitle,
              icon: Icons.vpn_key_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop('code'),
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

    if (!mounted || mode == null) return;
    if (mode == 'question') {
      await _recoverWithQuestion();
    } else if (mode == 'code') {
      await _recoverWithCode();
    }
  }

  Future<void> _recoverWithQuestion() async {
    final answerController = TextEditingController();
    final newPwController = TextEditingController();
    String? error;

    final success = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialogShell(
          title: AppStrings.recoverWithQuestionTitle,
          subtitle: _lockState.secretQuestion,
          icon: Icons.help_outline_rounded,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: answerController,
                decoration: const InputDecoration(
                  labelText: AppStrings.secretAnswerLabel,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPwController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.newPasswordLabel,
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            AppButton(
              label: AppStrings.cancelButton,
              variant: AppButtonVariant.ghost,
              compact: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            AppButton(
              label: AppStrings.saveButton,
              compact: true,
              onPressed: () async {
                final valid = await widget.lockService
                    .verifySecretAnswer(answerController.text);
                if (!valid) {
                  setDialogState(() => error = AppStrings.wrongAnswerError);
                  return;
                }
                if (newPwController.text.trim().length < 4) {
                  setDialogState(() => error = AppStrings.passwordTooShortError);
                  return;
                }
                await widget.lockService
                    .updatePassword(newPwController.text.trim());
                if (context.mounted) Navigator.of(context).pop(true);
              },
            ),
          ],
        ),
      ),
    );

    if (success == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.resetPasswordSuccess)),
      );
      _unlockAndProceed();
    }
  }

  Future<void> _recoverWithCode() async {
    final codeController = TextEditingController();
    final newPwController = TextEditingController();
    String? error;

    final success = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialogShell(
          title: AppStrings.recoverWithCodeTitle,
          icon: Icons.vpn_key_rounded,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: codeController,
                decoration: const InputDecoration(
                  hintText: 'FN-XXXX-XXXX-XXXX',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPwController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.newPasswordLabel,
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            AppButton(
              label: AppStrings.cancelButton,
              variant: AppButtonVariant.ghost,
              compact: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            AppButton(
              label: AppStrings.saveButton,
              compact: true,
              onPressed: () async {
                final valid = await widget.lockService
                    .verifyRecoveryCode(codeController.text);
                if (!valid) {
                  setDialogState(
                    () => error = AppStrings.wrongRecoveryCodeError,
                  );
                  return;
                }
                if (newPwController.text.trim().length < 4) {
                  setDialogState(() => error = AppStrings.passwordTooShortError);
                  return;
                }
                await widget.lockService
                    .updatePassword(newPwController.text.trim());
                if (context.mounted) Navigator.of(context).pop(true);
              },
            ),
          ],
        ),
      ),
    );

    if (success == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.resetPasswordSuccess)),
      );
      _unlockAndProceed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.lock_rounded,
                    size: 38,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.lockScreenTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.lockScreenSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  onSubmitted: (_) => _tryUnlock(),
                  decoration: InputDecoration(
                    hintText: AppStrings.enterPasswordHint,
                    errorText: _errorText,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: AppStrings.unlockButton,
                    icon: Icons.lock_open_rounded,
                    onPressed: _tryUnlock,
                  ),
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: AppStrings.forgotPasswordButton,
                  variant: AppButtonVariant.ghost,
                  compact: true,
                  onPressed: _openRecoveryFlow,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
