import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/colors.dart';
import '../domain/app_lock_controller.dart';
import 'lock_screen.dart';

/// Puts the lock screen over the app while it is locked, instead of routing away, so the user
/// comes back to the screen they left. The app underneath keeps its state but is not painted,
/// tappable or read by screen readers. Used in `MaterialApp.builder`.
class AppLockGate extends ConsumerWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(appLockProvider);
    final covered = !lock.ready || lock.locked;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: covered, child: child),
        if (!lock.ready)
          // The saved lock is read within a frame; never flash the app before we know.
          ColoredBox(color: AppColors.of(context).bg)
        else if (lock.locked)
          // Its own navigator, for the "Forgot PIN" dialog and text-selection handles.
          HeroControllerScope.none(
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const LockScreen()),
            ),
          ),
      ],
    );
  }
}
