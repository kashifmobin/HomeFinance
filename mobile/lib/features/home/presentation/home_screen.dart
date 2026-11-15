import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../l10n/app_localizations.dart';

/// Home with no data yet (Phase 0 placeholder). Reads nothing from the network.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.translate),
            tooltip: l10n.homeLanguageTooltip,
            onPressed: () => context.push(AppRoutes.language),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.homeEmptyTitle, style: text.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: AppSpace.s2),
                Text(
                  l10n.homeEmptyBody,
                  style: text.bodyLarge?.copyWith(color: colors.inkMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
