import 'dart:ui';

import 'package:flutter/material.dart';

/// In-PDF search bar: query field, clear button when non-empty, result count,
/// prev/next, dismiss. Glassmorphism, theme-aware colors.
class PdfSearchBar extends StatelessWidget {
  const PdfSearchBar({
    super.key,
    required this.queryController,
    this.focusNode,
    this.hintText = 'Search in PDF',
    this.onSearch,
    this.onDismiss,
    this.onClear,
    this.resultLabel,
    this.hasResult = false,
    this.canGoPrevious = false,
    this.canGoNext = false,
    this.onPrevious,
    this.onNext,
  });

  final TextEditingController queryController;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onDismiss;
  /// Called when the user clears the query (e.g. clear button).
  final VoidCallback? onClear;
  final String? resultLabel;
  final bool hasResult;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  static const double _blurSigma = 8.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = theme.colorScheme.surface.withValues(
      alpha: isDark ? 0.92 : 0.96,
    );

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withValues(
                  alpha: isDark ? 0.25 : 0.06,
                ),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 22,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: queryController,
                      builder: (context, value, child) {
                        return TextField(
                          controller: queryController,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            hintText: hintText,
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.8),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 0,
                              vertical: 10,
                            ),
                            suffixIcon: value.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                    onPressed: () {
                                      queryController.clear();
                                      onClear?.call();
                                    },
                                    tooltip: 'Clear search',
                                  )
                                : null,
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          textInputAction: TextInputAction.search,
                          onSubmitted: (v) {
                            final q = v.trim();
                            if (q.isNotEmpty) onSearch?.call(q);
                          },
                        );
                      },
                    ),
                  ),
                  if (resultLabel != null && resultLabel!.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        resultLabel!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: hasResult
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (hasResult) ...[
                    IconButton(
                      icon: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: canGoPrevious
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                      ),
                      onPressed: canGoPrevious ? onPrevious : null,
                      tooltip: 'Previous match',
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: canGoNext
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                      ),
                      onPressed: canGoNext ? onNext : null,
                      tooltip: 'Next match',
                    ),
                  ],
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    onPressed: onDismiss,
                    tooltip: 'Close search',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
