import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassmorphismCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double? blurSigma;
  final List<BoxShadow>? customShadows;

  const GlassmorphismCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.onTap,
    this.backgroundColor,
    this.blurSigma,
    this.customShadows,
  });

  @override
  State<GlassmorphismCard> createState() => _GlassmorphismCardState();
}

class _GlassmorphismCardState extends State<GlassmorphismCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final opacity = widget.backgroundColor != null
        ? null
        : AppTheme.getGlassOpacity(isDark);
    final borderOpacity = widget.backgroundColor != null
        ? null
        : AppTheme.getGlassBorderOpacity(isDark);
    final blur = widget.blurSigma ?? AppTheme.getGlassBlurSigma();
    final shadows = widget.customShadows ?? AppTheme.getCardShadow(isDark);
    
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onTapDown: widget.onTap != null
          ? (_) => _scaleController.forward()
          : null,
      onTapUp: widget.onTap != null
          ? (_) {
              _scaleController.reverse();
              // Schedule callback after frame to avoid mouse tracker issues
              WidgetsBinding.instance.addPostFrameCallback((_) {
                widget.onTap!();
              });
            }
          : null,
      onTapCancel: widget.onTap != null
          ? () => _scaleController.reverse()
          : null,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          width: widget.width,
          height: widget.height,
          margin: widget.margin,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
            boxShadow: shadows,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
            child: Stack(
              children: [
                // Subtle blur layer behind card
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blur * 0.5, sigmaY: blur * 0.5),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
                    ),
                  ),
                ),
                // Main card content with backdrop filter
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: Container(
                    padding: widget.padding ?? const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: widget.backgroundColor ??
                          (isDark
                              ? Colors.white.withValues(alpha: opacity!)
                              : Colors.white.withValues(alpha: opacity!)),
                      borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
                      border: Border.all(
                        color: widget.backgroundColor != null
                            ? Colors.transparent
                            : (isDark
                                ? Colors.white.withValues(alpha: borderOpacity!)
                                : Colors.white.withValues(alpha: borderOpacity!)),
                        width: 1.5,
                      ),
                    ),
                    child: widget.child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
