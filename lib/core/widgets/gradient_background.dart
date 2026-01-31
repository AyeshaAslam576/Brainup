import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable gradient background widget
class GradientBackground extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final AlignmentGeometry begin;
  final AlignmentGeometry end;
  final List<double>? stops;
  final bool useThemeGradient;

  const GradientBackground({
    super.key,
    required this.child,
    this.colors,
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
    this.stops,
    this.useThemeGradient = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    final gradientColors = colors ??
        (useThemeGradient
            ? (isDark ? AppTheme.darkGradientSoft : AppTheme.lightGradientSoft)
            : AppTheme.lightGradientSoft);
    
    final gradientStops = stops ?? const [0.0, 0.5, 1.0];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          colors: gradientColors,
          stops: gradientStops,
        ),
      ),
      child: child,
    );
  }
}

/// Primary gradient background (blue to purple)
class PrimaryGradientBackground extends StatelessWidget {
  final Widget child;

  const PrimaryGradientBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      colors: Theme.of(context).brightness == Brightness.dark
          ? AppTheme.darkGradientPrimary
          : AppTheme.lightGradientPrimary,
      child: child,
    );
  }
}







