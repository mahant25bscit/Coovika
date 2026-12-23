import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;

import '../../models/recipe.dart';
import '../../services/recipe_share_formatter.dart';
import '../../services/recipe_share_service.dart';

/// Opens the offline recipe share sheet for [recipe].
Future<void> showRecipeShareSheet(
  BuildContext context,
  Recipe recipe, {
  RecipeShareGateway gateway = const PlatformRecipeShareGateway(),
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => RecipeShareSheet(recipe: recipe, gateway: gateway),
  );
}

/// Bottom sheet with a share preview, a native share action and a clipboard
/// fallback. Copying to the clipboard happens fully on-device.
class RecipeShareSheet extends StatefulWidget {
  const RecipeShareSheet({
    super.key,
    required this.recipe,
    this.gateway = const PlatformRecipeShareGateway(),
  });

  final Recipe recipe;
  final RecipeShareGateway gateway;

  @override
  State<RecipeShareSheet> createState() => _RecipeShareSheetState();
}

class _RecipeShareSheetState extends State<RecipeShareSheet> {
  bool _busy = false;
  String? _status;
  bool _statusIsError = false;

  String get _shareText => RecipeShareFormatter.format(widget.recipe);

  void _setStatus(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _status = message;
      _statusIsError = isError;
    });
  }

  Future<void> _copyText({required bool fallback}) async {
    try {
      await widget.gateway.copyText(_shareText);
      _setStatus(
        fallback
            ? 'Sharing is unavailable right now — recipe text copied instead.'
            : 'Recipe text copied to clipboard.',
      );
    } catch (error) {
      debugPrint('RecipeShareSheet copy failed: $error');
      _setStatus(
        'Could not copy the recipe text. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
      _statusIsError = false;
    });
    try {
      final result = await widget.gateway.shareText(
        text: _shareText,
        subject: RecipeShareFormatter.subject(widget.recipe),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      if (result.status == ShareResultStatus.unavailable) {
        await _copyText(fallback: true);
      } else if (result.status == ShareResultStatus.dismissed) {
        _setStatus('Share sheet closed — nothing was shared.');
      } else {
        _setStatus('Recipe shared.');
      }
    } catch (error) {
      debugPrint('RecipeShareSheet share failed: $error');
      if (mounted) setState(() => _busy = false);
      await _copyText(fallback: true);
    }
  }

  Future<void> _copy() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
      _statusIsError = false;
    });
    await _copyText(fallback: false);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.ios_share_rounded,
                        size: 21,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Share recipe',
                            key: const Key('share_sheet_title'),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            widget.recipe.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('share_sheet_close'),
                      tooltip: 'Close share sheet',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 260),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            _shareText,
                            key: const Key('share_preview'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Prepared on this device from the bundled '
                              'recipe. The heritage note is labelled as '
                              'illustrative sample content and no personal '
                              'data is included.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_status != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(
                          _status!,
                          key: const Key('share_status'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: _statusIsError
                                ? scheme.error
                                : scheme.tertiary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('copy_recipe_text_button'),
                        onPressed: _busy ? null : _copy,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy text'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('share_recipe_button'),
                        onPressed: _busy ? null : _share,
                        icon: const Icon(Icons.ios_share_rounded, size: 18),
                        label: Text(_busy ? 'Working…' : 'Share'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
