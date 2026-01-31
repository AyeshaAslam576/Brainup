import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Lightweight shimmer skeleton for loading states. Uses opacity animation
/// only (compositor-friendly, 60fps, no jank). Use for image placeholders
/// and loading skeletons across Background Remover and other features.
class ShimmerSkeleton extends StatefulWidget {
  const ShimmerSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.isDark,
  });

  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final bool? isDark;

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.35, end: 0.65).animate(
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
    final isDark = widget.isDark ?? Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? AppTheme.darkTextTertiary : AppTheme.lightTextTertiary;
    final radius = widget.borderRadius ?? BorderRadius.circular(AppTheme.cardBorderRadius);

    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color.withValues(alpha: _opacity.value),
            borderRadius: radius,
          ),
        );
      },
    );
  }
}
