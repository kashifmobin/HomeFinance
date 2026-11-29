import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../../../app/theme/tokens/spacing.dart';
import '../../../core/db/db_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/domain/accounts_providers.dart';
import '../data/backup_service.dart';
import '../data/export_service.dart';
import '../data/file_handoff.dart';

/// CSV export through the share sheet (DASH-08, partial) and local backup / restore.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key, this.clock});

  /// For tests.
  final DateTime Function()? clock;

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  ExportPeriod _period = ExportPeriod.thisMonth;
  bool _busy = false;
  String? _message;
  bool _messageIsError = false;

  void _say(String message, {bool error = false}) => setState(() {
    _message = message;
    _messageIsError = error;
  });

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return;
    final handoff = ref.read(fileHandoffProvider);
    final file = await ExportService(ref.read(appDatabaseProvider)).exportCsv(
      profileId: profileId,
      period: _period,
      today: (widget.clock ?? DateTime.now)(),
      l10n: l10n,
      dir: await handoff.shareDir(),
    );
    if (!mounted) return;
    if (file == null) {
      _say(l10n.exportNothing);
      return;
    }
    await handoff.share(file, mimeType: 'text/csv', subject: l10n.exportHeading);
  });

  Future<void> _backup() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final handoff = ref.read(fileHandoffProvider);
    try {
      final now = (widget.clock ?? DateTime.now)();
      final stamp = now.toIso8601String().substring(0, 10);
      final file = File('${(await handoff.shareDir()).path}/home_ledger_backup_$stamp.db');
      await BackupService(ref.read(appDatabaseProvider)).backupTo(file.path);
      await handoff.share(file, mimeType: 'application/octet-stream', subject: l10n.backupHeading);
    } on Object catch (e) {
      debugPrint('Backup failed: ${e.runtimeType}'); // no contents in logs
      if (mounted) _say(l10n.backupFailed, error: true);
    }
  });

  Future<void> _restore() => _run(() async {
    final l10n = AppLocalizations.of(context);
    final handoff = ref.read(fileHandoffProvider);
    final path = await handoff.pickFile();
    if (path == null || !mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.restoreConfirmTitle),
        content: Text(l10n.restoreConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.lockForgotCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.restoreConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final db = ref.read(appDatabaseProvider);
    final service = BackupService(db);
    try {
      // A safety copy of this phone first, kept in the app's own folder.
      final private = await handoff.privateDir();
      await service.backupTo('${private.path}/before_restore.db');
      final result = await service.restoreFrom(path, profileId: ref.read(currentProfileIdProvider));
      if (mounted) _say(l10n.restoreDone(result.entries));
    } on RestoreException catch (e) {
      if (!mounted) return;
      _say(switch (e.error) {
        RestoreError.notABackup => l10n.restoreErrorNotBackup,
        RestoreError.newerVersion => l10n.restoreErrorNewer,
        RestoreError.otherAccount => l10n.restoreErrorOtherAccount,
        RestoreError.notSignedIn => l10n.accountErrorNotSignedIn,
      }, error: true);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    Widget help(String s) => Text(s, style: text.bodyMedium?.copyWith(color: colors.inkMuted));
    Widget heading(String s) => Semantics(header: true, child: Text(s, style: text.titleMedium));
    final full = FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSize.minTapTarget));
    final fullOutlined = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(AppSize.minTapTarget),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.all(AppSpace.gutterMobile),
          children: [
            heading(l10n.exportHeading),
            const SizedBox(height: AppSpace.s1),
            help(l10n.exportHelp),
            const SizedBox(height: AppSpace.s4),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final p in ExportPeriod.values)
                  ChoiceChip(
                    label: Text(l10n.exportPeriod(p.name)),
                    selected: _period == p,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              style: full,
              icon: const Icon(Icons.ios_share),
              label: Text(l10n.exportButton),
            ),
            const SizedBox(height: AppSpace.s10),
            heading(l10n.backupHeading),
            const SizedBox(height: AppSpace.s1),
            help(l10n.backupHelp),
            const SizedBox(height: AppSpace.s4),
            FilledButton.icon(
              onPressed: _busy ? null : _backup,
              style: full,
              icon: const Icon(Icons.save_alt),
              label: Text(l10n.backupButton),
            ),
            const SizedBox(height: AppSpace.s2),
            OutlinedButton.icon(
              onPressed: _busy ? null : _restore,
              style: fullOutlined,
              icon: const Icon(Icons.restore),
              label: Text(l10n.restoreButton),
            ),
            if (_message != null) ...[
              const SizedBox(height: AppSpace.s4),
              Semantics(
                liveRegion: true,
                child: Text(
                  _message!,
                  style: text.bodyMedium?.copyWith(
                    color: _messageIsError ? colors.danger : colors.ink,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
