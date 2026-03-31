import 'package:electradesk/core/security/session_lock_provider.dart';
import 'package:electradesk/core/security/session_service.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LockPage extends ConsumerStatefulWidget {
  const LockPage({super.key});

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  final _pwd = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _pwd.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.read(authNotifierProvider).valueOrNull;
    if (user == null) {
      ref.read(sessionLockProvider.notifier).unlock();
      context.go('/login');
      return;
    }
    if (_pwd.text.trim().isEmpty) return;

    setState(() => _loading = true);
    try {
      final ok = await ref
          .read(authNotifierProvider.notifier)
          .login(user.login, _pwd.text);
      if (!mounted) return;
      if (ok) {
        ref.read(sessionLockProvider.notifier).unlock();
        await SessionService.markActivity();
        if (!mounted) return;
        context.go('/');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.wrongCredentials)),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authNotifierProvider).valueOrNull;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'Session expirée', // l10n-exempt
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      user == null ? l10n.backToLogin : 'Déverrouillez pour continuer.', // l10n-exempt
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    if (user != null)
                      AppTextField(
                        controller: _pwd,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: l10n.password,
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                        onSubmitted: (_) => _unlock(),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _unlock,
                        child: _loading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(user == null ? l10n.signIn : 'Déverrouiller'), // l10n-exempt
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

