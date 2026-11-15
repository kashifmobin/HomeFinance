import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/app_language.dart';

/// Pick English or Urdu. On first run ([firstRun]) it is the first screen and the title is shown
/// in both languages, since we don't yet know which one the person reads. One tap saves and moves on.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key, required this.firstRun});

  final bool firstRun;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final current = Localizations.localeOf(context).languageCode;

    Future<void> choose(AppLanguage language) async {
      await ref.read(languageActionsProvider).choose(language);
      // First run: the router's redirect moves on to Home once the choice is saved.
      if (!firstRun && context.mounted && context.canPop()) context.pop();
    }

    final title = firstRun
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final lang in AppLanguage.values)
                _InOwnLanguage(
                  language: lang,
                  child: Builder(
                    builder: (context) => Text(
                      lookupAppLocalizations(Locale(lang.code)).languageTitle,
                      locale: Locale(lang.code),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ),
            ],
          )
        : null;

    return Scaffold(
      appBar: firstRun ? null : AppBar(title: Text(l10n.languageTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.gutterMobile,
            AppSpace.s10,
            AppSpace.gutterMobile,
            AppSpace.s6,
          ),
          children: [
            if (title != null) ...[
              Semantics(header: true, child: title),
              const SizedBox(height: AppSpace.s2),
              Text(
                l10n.languageChangeLater,
                style: text.bodyLarge?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AppSpace.s6),
            ],
            for (final lang in AppLanguage.values) ...[
              _LanguageOption(
                language: lang,
                label: switch (lang) {
                  AppLanguage.english => l10n.languageNameEnglish,
                  AppLanguage.urdu => l10n.languageNameUrdu,
                },
                selected: !firstRun && current == lang.code,
                onTap: () => choose(lang),
              ),
              const SizedBox(height: AppSpace.s4),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shows [child] in [language]'s own type (Urdu font and line height), whatever the app's
/// language is. With [ownDirection] it is also laid out in that language's direction.
class _InOwnLanguage extends StatelessWidget {
  const _InOwnLanguage({required this.language, required this.child, this.ownDirection = true});

  final AppLanguage language;
  final Widget child;
  final bool ownDirection;

  @override
  Widget build(BuildContext context) {
    final urdu = language == AppLanguage.urdu;
    final themed = Theme(
      data: AppTheme.build(Theme.of(context).brightness, urdu: urdu),
      child: child,
    );
    if (!ownDirection) return themed;
    return Directionality(
      textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
      child: themed,
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.language,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? colors.accentSoft : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? colors.accent : colors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.s6,
                vertical: AppSpace.s4,
              ),
              child: Row(
                children: [
                  Expanded(
                    // Each name in its own script and type ("English", "اردو"), lined up with
                    // the screen's start edge.
                    child: _InOwnLanguage(
                      language: language,
                      ownDirection: false,
                      child: Builder(
                        builder: (context) => Text(
                          label,
                          locale: Locale(language.code),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check_circle, color: colors.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
