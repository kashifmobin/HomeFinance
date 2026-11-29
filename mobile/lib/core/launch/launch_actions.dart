import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ways into the app from outside it: the evening reminder (FAST-06), app shortcuts, the
/// home-screen widget and the Quick Settings tile (FAST-07). Each opens quick add.
enum LaunchAction {
  /// Quick add for an expense ("Add cash expense", the reminder, the widget and the tile).
  quickAddExpense('quick-add'),

  /// Quick add for income, for gifts such as Eidi ("Add Eidi").
  quickAddIncome('quick-add-income');

  const LaunchAction(this.id);

  /// What notifications, shortcuts and Android intents carry.
  final String id;

  static LaunchAction? fromId(String? id) =>
      LaunchAction.values.where((a) => a.id == id).firstOrNull;
}

/// The action waiting to be handled; `LaunchActionHandler` opens it once the app is signed in
/// and unlocked, then clears it.
class PendingLaunchAction extends Notifier<LaunchAction?> {
  @override
  LaunchAction? build() => null;

  // ignore: use_setters_to_change_properties
  void request(LaunchAction action) => state = action;

  void clear() => state = null;
}

final pendingLaunchActionProvider = NotifierProvider<PendingLaunchAction, LaunchAction?>(
  PendingLaunchAction.new,
);
