import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/locale/locale_provider.dart';
import '../../../../l10n/app_localizations.dart';

const _languageOnboardingDoneKey = 'language_onboarding_done';

enum _LanguageChoice { system, fr, en }

class WelcomeLanguagePage extends ConsumerStatefulWidget {
  const WelcomeLanguagePage({super.key});

  static Future<bool> isDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_languageOnboardingDoneKey) ?? false;
  }

  @override
  ConsumerState<WelcomeLanguagePage> createState() => _WelcomeLanguagePageState();
}

class _WelcomeLanguagePageState extends ConsumerState<WelcomeLanguagePage> {
  _LanguageChoice _choice = _LanguageChoice.system;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final locale = ref.read(localeProvider);
      setState(() {
        _choice = switch (locale?.languageCode) {
          'fr' => _LanguageChoice.fr,
          'en' => _LanguageChoice.en,
          _ => _LanguageChoice.system,
        };
      });
    });
  }

  bool _systemSupported(Locale systemLocale) {
    return AppLocalizations.supportedLocales
        .any((l) => l.languageCode == systemLocale.languageCode);
  }

  Future<void> _applyAndContinue(_LanguageChoice choice) async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context)!;

    try {
      final systemLocale = Localizations.localeOf(context);
      final notifier = ref.read(localeProvider.notifier);

      if (choice == _LanguageChoice.fr) {
        await notifier.setLocale(const Locale('fr'));
      } else if (choice == _LanguageChoice.en) {
        await notifier.setLocale(const Locale('en'));
      } else {
        // System language. If unsupported, fallback to French.
        if (_systemSupported(systemLocale)) {
          await notifier.setLocale(null);
        } else {
          await notifier.setLocale(const Locale('fr'));
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_languageOnboardingDoneKey, true);

      if (!mounted) return;
      final chosenLabel = switch (choice) {
        _LanguageChoice.fr => l10n.languageFrench,
        _LanguageChoice.en => l10n.languageEnglish,
        _LanguageChoice.system => l10n.system,
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.language}: $chosenLabel')),
      );

      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      context.go('/splash');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final version = const String.fromEnvironment('APP_VERSION', defaultValue: 'dev');

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cs.primary.withValues(alpha: 0.18),
              cs.surface,
              cs.tertiary.withValues(alpha: 0.12),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cs.outline.withValues(alpha: 0.18)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 18,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.language_rounded, color: cs.primary),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${l10n.language} • v$version',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ChoiceCard(
                      label: l10n.languageFrench,
                      selected: _choice == _LanguageChoice.fr,
                      onTap: _saving ? null : () => setState(() => _choice = _LanguageChoice.fr),
                    ),
                    const SizedBox(height: 10),
                    _ChoiceCard(
                      label: l10n.languageEnglish,
                      selected: _choice == _LanguageChoice.en,
                      onTap: _saving ? null : () => setState(() => _choice = _LanguageChoice.en),
                    ),
                    const SizedBox(height: 10),
                    _ChoiceCard(
                      label: l10n.system,
                      selected: _choice == _LanguageChoice.system,
                      onTap: _saving ? null : () => setState(() => _choice = _LanguageChoice.system),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _saving ? null : () => _applyAndContinue(_choice),
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_forward_rounded),
                        label: Text(l10n.choose),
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

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? cs.primaryContainer : cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? cs.primary : cs.outline.withValues(alpha: 0.18),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

