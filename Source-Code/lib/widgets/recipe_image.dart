import 'package:material_ui/material_ui.dart';

/// Displays a bundled recipe image with a gentle fade-in and a graceful
/// placeholder if the asset is missing or fails to load. No network images are
/// ever requested, keeping Cookiva fully offline.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.assetPath,
    this.semanticLabel,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackIcon = Icons.restaurant_menu_rounded,
  });

  final String assetPath;
  final String? semanticLabel;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Semantics(
      label: semanticLabel ?? 'Recipe image unavailable',
      image: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              scheme.primaryContainer,
              scheme.tertiaryContainer,
            ],
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          fallbackIcon,
          size: 38,
          color: scheme.onPrimaryContainer.withValues(alpha: 0.75),
        ),
      ),
    );

    Widget content;
    if (assetPath.trim().isEmpty) {
      content = fallback;
    } else {
      content = Image.asset(
        assetPath,
        fit: fit,
        width: width,
        height: height,
        semanticLabel: semanticLabel,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) => fallback,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            child: child,
          );
        },
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}
