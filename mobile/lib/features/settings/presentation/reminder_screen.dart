import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/db_providers.dart';
import '../../../core/notifications/nudge_scheduler.dart';
import '../../../l10n/app_localizations.dart';

/// Default reminder time: 9 pm, after the day's spending.
const int defaultNudgeMinutes = 21 * 60;

/// Turns the evening reminder on or off and picks its time (FAST-06). The schedule itself is
/// kept in step with these settings by `LaunchActionHandler`.
class ReminderScreen extends ConsumerStatefulWidget {
  const ReminderScreen({super.key});

  @override
  ConsumerState<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends ConsumerState<ReminderScreen> {
  bool _denied = false;

  Future<void> _toggle(bool on, int? current) async {
    final settings = ref.read(settingsDaoProvider);
    if (!on) {
      await settings.setNudgeMinutes(null);
      return;
    }
    final allowed = await ref.read(nudgeSchedulerProvider).requestPermission();
    if (!mounted) return;
    setState(() => _denied = !allowed);
    if (allowed) await settings.setNudgeMinutes(current ?? defaultNudgeMinutes);
  }

  Future<void> _pickTime(int minutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked != null) {
      await ref.read(settingsDaoProvider).setNudgeMinutes(picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final minutes = ref.watch(appSettingsProvider).value?.nudgeMinutes;
    final on = minutes != null;
    final shown = minutes ?? defaultNudgeMinutes;
    final time = TimeOfDay(hour: shown ~/ 60, minute: shown % 60);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reminderTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpace.s4),
          children: [
            SwitchListTile(
              title: Text(l10n.reminderSwitch),
              value: on,
              onChanged: (v) => _toggle(v, minutes),
            ),
            ListTile(
              enabled: on,
              title: Text(l10n.reminderTime),
              trailing: Text(time.format(context), style: text.titleMedium),
              onTap: on ? () => _pickTime(shown) : null,
            ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpace.gutterMobile),
              child: Text(
                l10n.reminderHelp,
                style: text.bodyMedium?.copyWith(color: colors.inkMuted),
              ),
            ),
            if (_denied)
              Padding(
                padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
                child: Text(
                  l10n.reminderPermissionDenied,
                  style: text.bodyMedium?.copyWith(color: colors.danger),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
