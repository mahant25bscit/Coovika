import 'package:material_ui/material_ui.dart';

/// Asks for confirmation before removing every saved favourite.
Future<bool> showClearFavouritesDialog(
  BuildContext context, {
  required int count,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final String content;
      if (count == 1) {
        content =
            'This removes your saved recipe from this device. You can add it again anytime.';
      } else {
        content =
            'This removes all $count saved recipes from this device. You can add them again anytime.';
      }
      return AlertDialog(
        title: const Text('Clear all favourites?'),
        content: Text(content),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_clear_favourites'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
