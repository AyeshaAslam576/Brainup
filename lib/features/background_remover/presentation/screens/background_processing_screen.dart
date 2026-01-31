import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/animations/haptic_feedback.dart';
import '../../../../core/animations/page_transitions.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../background_remover_constants.dart';
import '../../background_remover_strings.dart';
import '../../routes/background_remover_routes.dart';
import '../../viewmodel/background_remover_viewmodel.dart';

/// Processing screen: full-screen modal, phase text, animated illustration
/// and gradient progress bar. Back disabled during processing; auto-navigates
/// to Preview on completion.
class BackgroundProcessingScreen extends StatefulWidget {
  const BackgroundProcessingScreen({super.key, this.initialImagePath});

  final String? initialImagePath;

  @override
  State<BackgroundProcessingScreen> createState() =>
      _BackgroundProcessingScreenState();
}

class _BackgroundProcessingScreenState
    extends State<BackgroundProcessingScreen>
    with TickerProviderStateMixin {
  static const Duration _illustrationDuration = Duration(milliseconds: 2000);
  static const Duration _shimmerDuration = Duration(milliseconds: 1500);

  late AnimationController _illustrationController;
  late Animation<double> _illustrationPulse;
  late Animation<double> _illustrationRotate;
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;
  bool _navigatedToPreview = false;
  bool _errorHapticFired = false;

  @override
  void initState() {
    super.initState();
    _illustrationController = AnimationController(
      duration: _illustrationDuration,
      vsync: this,
    )..repeat(reverse: true);
    _illustrationPulse = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _illustrationController,
        curve: Curves.easeInOut,
      ),
    );
    _illustrationRotate = Tween<double>(begin: 0.0, end: 0.02).animate(
      CurvedAnimation(
        parent: _illustrationController,
        curve: Curves.easeInOut,
      ),
    );

    _shimmerController = AnimationController(
      duration: _shimmerDuration,
      vsync: this,
    )..repeat();

    _shimmerAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<BackgroundRemoverViewModel>();
      vm.refreshConnectivity();
      if (widget.initialImagePath != null &&
          vm.selectedImagePath != widget.initialImagePath) {
        vm.setSelectedImage(widget.initialImagePath);
      }
      if (!vm.isProcessing && vm.selectedImagePath != null) {
        vm.startProcessing();
      }
    });
  }

  @override
  void dispose() {
    _illustrationController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  void _goToPreview(BuildContext context) {
    final vm = context.read<BackgroundRemoverViewModel>();
    context.pushWithTransition(
      BackgroundRemoverRouteBuilder.preview(
        resultPath: vm.resultImagePath ?? vm.selectedImagePath,
      ),
    );
  }

  /// Phase message from progress: 0–0.34 Analyzing, 0.34–0.67 Detecting, 0.67+ Removing.
  static String _phaseMessage(double progress) {
    if (progress < 0.34) return BackgroundRemoverStrings.processingPhaseAnalyzing;
    if (progress < 0.67) return BackgroundRemoverStrings.processingPhaseDetecting;
    return BackgroundRemoverStrings.processingPhaseRemoving;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final gradientColors = isDark
        ? AppTheme.darkGradientPrimary
        : AppTheme.lightGradientPrimary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Consumer<BackgroundRemoverViewModel>(
            builder: (context, vm, _) {
              final isProcessing = vm.isProcessing;
              final progress = vm.processingProgress;
              final hasResult =
                  !isProcessing && vm.resultImagePath != null && vm.resultImagePath!.isNotEmpty;

              if (hasResult && !_navigatedToPreview) {
                _navigatedToPreview = true;
                AppHaptics.mediumImpact();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _goToPreview(context);
                });
              }

              // Error state: show message + Retry; haptic once when shown
              if (vm.error != null && !vm.isProcessing) {
                if (!_errorHapticFired) {
                  _errorHapticFired = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) AppHaptics.heavyImpact();
                  });
                }
                return PopScope(
                  canPop: true,
                  child: _buildErrorState(context, vm.error!, textPrimary, textSecondary, isDark),
                );
              }

              _errorHapticFired = false;
              return PopScope(
                canPop: !isProcessing,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildAppBar(
                        context,
                        textPrimary,
                        textSecondary,
                        isProcessing,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingL,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _illustrationController,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: hasResult
                                        ? 1.0
                                        : _illustrationPulse.value,
                                    child: Transform.rotate(
                                      angle: hasResult
                                          ? 0.0
                                          : _illustrationRotate.value * 3.14159,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Hero(
                                  tag: kBackgroundRemoverHeroIllustrationTag,
                                  child: _ProcessingIllustration(
                                    isDark: isDark,
                                    isComplete: hasResult,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppTheme.spacingXL),
                              AnimatedSwitcher(
                                duration: kAnimFast,
                                child: Text(
                                  hasResult
                                      ? BackgroundRemoverStrings.processingDone
                                      : _phaseMessage(progress),
                                  key: ValueKey<String>(
                                      hasResult ? 'done' : _phaseMessage(progress)),
                                  style: AppTheme.getTitleMedium(context)
                                      .copyWith(color: textPrimary),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: AppTheme.spacingL),
                              _AnimatedGradientProgressBar(
                                progress: hasResult ? 1.0 : progress,
                                gradientColors: gradientColors,
                                shimmerAnimation: _shimmerAnimation,
                                isDark: isDark,
                              ),
                              if (hasResult) ...[
                                const SizedBox(height: AppTheme.spacingXL),
                                Hero(
                                  tag: kBackgroundRemoverResultHeroTag,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
                                    child: SizedBox(
                                      width: 80,
                                      height: 80,
                                      child: vm.resultImagePath != null &&
                                              File(vm.resultImagePath!).existsSync()
                                          ? Image.file(
                                              File(vm.resultImagePath!),
                                              fit: BoxFit.cover,
                                            )
                                          : const ShimmerSkeleton(
                                              width: 80,
                                              height: 80,
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spacingL),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () => _goToPreview(context),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.lightPrimary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppTheme.spacingM,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.buttonBorderRadius,
                                        ),
                                      ),
                                    ),
                                    child: const Text(BackgroundRemoverStrings.processingViewResult),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
            },
          ),
        ),
      ),
    );
  }

  /// Error state: icon, message, Retry button. Haptic on first show.
  Widget _buildErrorState(
    BuildContext context,
    String message,
    Color textPrimary,
    Color textSecondary,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAppBar(context, textPrimary, textSecondary, false),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.exclamationmark_triangle_fill,
                  size: 56,
                  color: isDark ? AppTheme.darkTextTertiary : AppTheme.lightTextTertiary,
                ),
                const SizedBox(height: AppTheme.spacingL),
                Text(
                  message,
                  style: AppTheme.getBodyLarge(context).copyWith(color: textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacingXL),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      AppHaptics.lightImpact();
                      context.read<BackgroundRemoverViewModel>().clearError();
                      context.read<BackgroundRemoverViewModel>().startProcessing();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.lightPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
                      ),
                    ),
                    child: const Text(BackgroundRemoverStrings.processingRetry),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    Color textPrimary,
    Color textSecondary,
    bool isProcessing,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingM,
        vertical: AppTheme.spacingS,
      ),
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: isProcessing
                ? null
                : () {
                    AppHaptics.lightImpact();
                    Navigator.of(context).pop();
                  },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                CupertinoIcons.back,
                color: isProcessing
                    ? textPrimary.withValues(alpha: 0.5)
                    : textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  BackgroundRemoverStrings.processingTitle,
                  style: AppTheme.getTitleLarge(context).copyWith(color: textPrimary),
                ),
                Consumer<BackgroundRemoverViewModel>(
                  builder: (context, vm, _) => _ModeBadge(isEnhanced: vm.isEnhancedMode),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge: "Enhanced Mode" or "Offline Mode".
class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.isEnhanced});

  final bool isEnhanced;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isEnhanced ? CupertinoIcons.wifi : CupertinoIcons.wifi_slash,
            size: 10,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            isEnhanced ? BackgroundRemoverStrings.modeEnhanced : BackgroundRemoverStrings.modeOffline,
            style: AppTheme.getCaption(context).copyWith(
              color: textColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Center illustration: custom painter style (rings + icon). Animations
/// are applied by parent (pulse/rotate).
class _ProcessingIllustration extends StatelessWidget {
  const _ProcessingIllustration({
    required this.isDark,
    required this.isComplete,
  });

  final bool isDark;
  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    const size = 140.0;
    final primary = isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary;
    final surface = isDark ? AppTheme.darkSurface : Colors.white;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ProcessingRingsPainter(
          color: primary,
          isComplete: isComplete,
        ),
        child: Center(
          child: Icon(
            isComplete ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.wand_stars,
            size: 48,
            color: surface.withValues(alpha: 0.95),
          ),
        ),
      ),
    );
  }
}

class _ProcessingRingsPainter extends CustomPainter {
  _ProcessingRingsPainter({required this.color, required this.isComplete});

  final Color color;
  final bool isComplete;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2 - 8;
    for (int i = 3; i >= 1; i--) {
      final radius = maxRadius * (i / 3);
      final paint = Paint()
        ..color = color.withValues(alpha: isComplete ? 0.2 : 0.15 + 0.08 * (i / 3))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ProcessingRingsPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isComplete != isComplete;
  }
}

/// Gradient progress bar with optional shimmer sweep.
class _AnimatedGradientProgressBar extends StatelessWidget {
  const _AnimatedGradientProgressBar({
    required this.progress,
    required this.gradientColors,
    required this.shimmerAnimation,
    required this.isDark,
  });

  final double progress;
  final List<Color> gradientColors;
  final Animation<double> shimmerAnimation;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    const height = 10.0;
    const shimmerWidth = 40.0;
    final bgColor = isDark
        ? AppTheme.darkTextSecondary.withValues(alpha: 0.2)
        : AppTheme.lightTextSecondary.withValues(alpha: 0.2);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return AnimatedBuilder(
              animation: shimmerAnimation,
              builder: (context, _) {
                final left = (w * progress.clamp(0.0, 1.0) - shimmerWidth) *
                    shimmerAnimation.value;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: double.infinity,
                      height: height,
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(
                            AppTheme.buttonBorderRadius),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        height: height,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: gradientColors,
                          ),
                          borderRadius: BorderRadius.circular(
                              AppTheme.buttonBorderRadius),
                        ),
                      ),
                    ),
                    Positioned(
                      left: left.clamp(0.0, w - shimmerWidth),
                      top: 0,
                      bottom: 0,
                      width: shimmerWidth,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Colors.transparent,
                                Colors.white.withValues(alpha: 0.35),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// A widget that sizes its child to a fraction of the parent width.
class FractionallySizedBox extends StatelessWidget {
  const FractionallySizedBox({
    super.key,
    required this.widthFactor,
    required this.child,
  });

  final double widthFactor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth * widthFactor).clamp(0.0, constraints.maxWidth);
        return SizedBox(width: width, child: child);
      },
    );
  }
}
