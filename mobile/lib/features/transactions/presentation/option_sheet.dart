import 'package:material_ui/material_ui.dart';

/// A bottom sheet listing options (value, optional leading widget, label). Returns the picked
/// value, or null if dismissed, so use a non-null sentinel for "none".
Future<T?> showOptionSheet<T>(
  BuildContext context,
  List<(T, Widget?, String)> options,
  T? selected,
) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
    child: ListView(
      shrinkWrap: true,
      children: [
        for (final (value, leading, label) in options)
          ListTile(
            leading: leading,
            title: Text(label),
            selected: value == selected,
            trailing: value == selected ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(value),
          ),
      ],
    ),
  ),
);
