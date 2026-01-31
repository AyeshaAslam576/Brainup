import 'package:flutter/material.dart';

/// Skeleton loader shown while the PDF document is loading.
/// Stacked page-like rectangles with shimmer, optional filename, progress bar.
/// Theme-aware for dark mode.
class PdfSkeletonLoader extends StatefulWidget {
  const PdfSkeletonLoader({super.key, this.fileName});

  /// Optional file name to show e.g. "Opening report.pdf…"
  final String? fileName;

  @override
  State<PdfSkeletonLoader> createState() => _PdfSkeletonLoaderState();
}

class _PdfSkeletonLoaderState extends State<PdfSkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _shimmer = Tween<double>(begin: -1.5, end: 1.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark
        ? theme.colorScheme.surfaceContainerHighest
        : theme.colorScheme.surfaceContainerLow;
    final highlightColor = isDark
        ? theme.colorScheme.surface
        : theme.colorScheme.surfaceContainerHighest;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: AnimatedBuilder(
          animation: _shimmer,
          builder: (context, child) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final pageW = (w * 0.85).clamp(200.0, 320.0);
                final pageH = (pageW * 1.35).clamp(280.0, 420.0);
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PagePlaceholder(
                        width: pageW,
                        height: pageH,
                        baseColor: baseColor,
                        highlightColor: highlightColor,
                        shimmerPosition: _shimmer.value,
                      ),
                      const SizedBox(height: 14),
                      _PagePlaceholder(
                        width: pageW * 0.96,
                        height: pageH * 0.35,
                        baseColor: baseColor,
                        highlightColor: highlightColor,
                        shimmerPosition: _shimmer.value,
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: pageW * 0.6,
                        child: LinearProgressIndicator(
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.primary.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        widget.fileName != null && widget.fileName!.isNotEmpty
                            ? 'Opening ${widget.fileName}…'
                            : 'Loading document…',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PagePlaceholder extends StatelessWidget {
  const _PagePlaceholder({
    required this.width,
    required this.height,
    required this.baseColor,
    required this.highlightColor,
    required this.shimmerPosition,
  });

  final double width;
  final double height;
  final Color baseColor;
  final Color highlightColor;
  final double shimmerPosition;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: CustomPaint(
          painter: _ShimmerPainter(
            highlightColor: highlightColor,
            position: shimmerPosition,
          ),
          size: Size(width, height),
        ),
      ),
    );
  }
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter({
    required this.highlightColor,
    required this.position,
  });

  final Color highlightColor;
  final double position;

  @override
  void paint(Canvas canvas, Size size) {
    final gradient = LinearGradient(
      begin: Alignment(-1.0 + position, 0),
      end: Alignment(1.0 + position, 0),
      colors: [
        Colors.transparent,
        highlightColor,
        Colors.transparent,
      ],
      stops: const [0.0, 0.5, 1.0],
    );
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = gradient.createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 40),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShimmerPainter old) =>
      old.position != position;
}

