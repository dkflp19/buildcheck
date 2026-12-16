import 'package:material_ui/material_ui.dart';

/// Centres a screen's content and keeps it at most 640 px wide.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: child,
        ),
      ),
    );
  }
}

/// A one-line note that says which data the screen shows.
class DataLabel extends StatelessWidget {
  const DataLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: theme.colorScheme.outline),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A square game image (champion, item or rune) with a placeholder when
/// there is no image or it cannot be loaded, for example offline.
///
/// Screen readers announce [semanticLabel]; without one the image is
/// decorative and skipped, because the name is already written next to it.
class GameIcon extends StatelessWidget {
  const GameIcon({super.key, required this.url, this.size = 40, this.semanticLabel});

  final String url;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(Icons.image_not_supported_outlined, size: size * 0.5),
    );
    final image = url.isEmpty
        ? placeholder
        : ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder,
            ),
          );
    return Semantics(
      container: semanticLabel != null,
      label: semanticLabel,
      image: semanticLabel != null,
      excludeSemantics: true,
      child: image,
    );
  }
}
