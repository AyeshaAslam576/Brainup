import 'package:flutter/material.dart';

/// Displays current page / total pages (e.g. "3 / 12") with optional
/// progress bar and tap-to-jump. Theme-aware colors.
class PdfPageIndicator extends StatelessWidget {
  const PdfPageIndicator({
    super.key,
    required this.currentPage,
    required this.pageCount,
    this.style,
    this.showProgressBar = false,
    this.onTap,
  });

  final int currentPage;
  final int pageCount;
  final TextStyle? style;
  /// When true, shows a thin progress bar below the text.
  final bool showProgressBar;
  /// When set, the indicator is tappable (e.g. to open jump-to-page dialog).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveStyle = style ??
        theme.textTheme.bodySmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: theme.colorScheme.onSurface.withValues(
            alpha: isDark ? 0.85 : 0.75,
          ),
        );

    if (pageCount <= 0) return const SizedBox.shrink();

    final progress = currentPage.clamp(1, pageCount) / pageCount;

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$currentPage / $pageCount',
          style: effectiveStyle,
        ),
        if (showProgressBar) ...[
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 120.0;
              return SizedBox(
                width: width,
                height: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );

    if (onTap != null) {
      content = Semantics(
        button: true,
        label: 'Page $currentPage of $pageCount. Double tap to jump to page.',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: content,
          ),
        ),
      );
    } else {
      content = Semantics(
        label: 'Page $currentPage of $pageCount',
        child: content,
      );
    }

    return content;
  }
}
