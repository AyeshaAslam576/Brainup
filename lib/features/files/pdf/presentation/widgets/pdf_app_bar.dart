import 'dart:ui';

import 'package:flutter/material.dart';

import 'pdf_page_indicator.dart';

void _showOverflowMenu(
  BuildContext context,
  ThemeData theme, {
  VoidCallback? onShare,
  VoidCallback? onRemoveFromRecents,
}) {
  final items = <PopupMenuEntry<String>>[];
  if (onShare != null) {
    items.add(
      PopupMenuItem<String>(
        value: 'share',
        child: Row(
          children: [
            Icon(
              Icons.share_rounded,
              size: 20,
              color: theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 12),
            Text(
              'Share',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
  if (onRemoveFromRecents != null) {
    items.add(
      PopupMenuItem<String>(
        value: 'remove',
        child: Row(
          children: [
            Icon(
              Icons.remove_circle_outline_rounded,
              size: 20,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: 12),
            Text(
              'Remove from recents',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
  if (items.isEmpty) return;
  final size = MediaQuery.sizeOf(context);
  final topPadding = MediaQuery.paddingOf(context).top;
  showMenu<String>(
    context: context,
    position: RelativeRect.fromLTRB(size.width - 220, topPadding + 56, 20, 0),
    items: items,
  ).then((value) {
    if (value == 'share') onShare?.call();
    if (value == 'remove') onRemoveFromRecents?.call();
  });
}

/// Premium PDF Reader AppBar: gradient, glassmorphism, refined typography,
/// back, title, page indicator (tappable), search, overflow menu.
class PdfAppBar extends StatelessWidget {
  const PdfAppBar({
    super.key,
    required this.title,
    this.currentPage = 0,
    this.pageCount = 0,
    this.onBack,
    this.onSearch,
    this.onTap,
    this.onPageIndicatorTap,
    this.onShare,
    this.onRemoveFromRecents,
    this.showRemoveFromRecents = false,
  });

  final String title;
  final int currentPage;
  final int pageCount;
  final VoidCallback? onBack;
  final VoidCallback? onSearch;
  final VoidCallback? onTap;
  final VoidCallback? onPageIndicatorTap;
  final VoidCallback? onShare;
  final VoidCallback? onRemoveFromRecents;
  final bool showRemoveFromRecents;

  static const double _blurSigma = 12.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.only(
          top: topPadding,
          left: 12,
          right: 12,
          bottom: 14,
        ),
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(
                alpha: isDark ? 0.3 : 0.1,
              ),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primary.withValues(
                      alpha: isDark ? 0.2 : 0.16,
                    ),
                    theme.colorScheme.primary.withValues(
                      alpha: isDark ? 0.1 : 0.08,
                    ),
                    theme.colorScheme.surface.withValues(
                      alpha: isDark ? 0.75 : 0.9,
                    ),
                  ],
                  stops: const [0.0, 0.35, 1.0],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    _PremiumCircleButton(
                      icon: Icons.arrow_back_rounded,
                      onPressed: onBack,
                      tooltip: 'Back',
                      theme: theme,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (pageCount > 0) ...[
                            const SizedBox(height: 3),
                            PdfPageIndicator(
                              currentPage: currentPage,
                              pageCount: pageCount,
                              onTap: onPageIndicatorTap,
                              showProgressBar: false,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _PremiumCircleButton(
                      icon: Icons.search_rounded,
                      onPressed: onSearch,
                      tooltip: 'Search in PDF',
                      theme: theme,
                    ),
                    if (onShare != null ||
                        (showRemoveFromRecents && onRemoveFromRecents != null)) ...[
                      const SizedBox(width: 4),
                      _PremiumCircleButton(
                        icon: Icons.more_vert_rounded,
                        onPressed: () {
                          _showOverflowMenu(
                            context,
                            theme,
                            onShare: onShare,
                            onRemoveFromRecents: showRemoveFromRecents
                                ? onRemoveFromRecents
                                : null,
                          );
                        },
                        tooltip: 'More options',
                        theme: theme,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumCircleButton extends StatelessWidget {
  const _PremiumCircleButton({
    required this.icon,
    this.onPressed,
    this.tooltip,
    required this.theme,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final ThemeData theme;

  static const double _size = 42.0;

  @override
  Widget build(BuildContext context) {
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(_size / 2),
        focusColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        child: Tooltip(
          message: tooltip ?? '',
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: isDark ? 0.14 : 0.06),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.12),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 22,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
