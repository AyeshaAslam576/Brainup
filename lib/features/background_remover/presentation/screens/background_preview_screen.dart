import 'dart:ui';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:braintask/services/background_remover_export_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/animations/haptic_feedback.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../background_remover_constants.dart';
import '../../background_remover_strings.dart';
import '../../viewmodel/background_remover_viewmodel.dart';

enum ExportAction { saveAsPng, saveAsJpg, saveToGallery, share }

/// Preview screen: full-screen before/after comparison, slider, pinch-zoom,
/// checker pattern for transparency, floating toolbar.
class BackgroundPreviewScreen extends StatefulWidget {
  const BackgroundPreviewScreen({super.key, this.initialResultPath});

  final String? initialResultPath;

  @override
  State<BackgroundPreviewScreen> createState() => _BackgroundPreviewScreenState();
}

class _BackgroundPreviewScreenState extends State<BackgroundPreviewScreen>
    with TickerProviderStateMixin {
  static const double _initialSliderPosition = 0.5;
  static const int _checkerSize = 12;

  final TransformationController _transformController =
      TransformationController();
  late AnimationController _enterController;
  late Animation<double> _enterFade;
  double _sliderPosition = _initialSliderPosition;
  double _lastHapticPosition = _initialSliderPosition;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      duration: kAnimMedium,
      vsync: this,
    );
    _enterFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOut),
    );
    _enterController.forward();
  }

  @override
  void dispose() {
    _enterController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _onSliderDrag(double position) {
    setState(() => _sliderPosition = position.clamp(0.0, 1.0));
    if ((_sliderPosition - _lastHapticPosition).abs() > 0.05) {
      AppHaptics.selection();
      _lastHapticPosition = _sliderPosition;
    }
  }

  void _undoSlider() {
    AppHaptics.lightImpact();
    setState(() {
      _sliderPosition = _initialSliderPosition;
      _lastHapticPosition = _initialSliderPosition;
    });
  }

  void _resetAll() {
    AppHaptics.lightImpact();
    setState(() {
      _sliderPosition = _initialSliderPosition;
      _lastHapticPosition = _initialSliderPosition;
    });
    _transformController.value = Matrix4.identity();
  }

  void _export(BuildContext context) {
    AppHaptics.lightImpact();
    final vm = context.read<BackgroundRemoverViewModel>();
    if (vm.resultImagePath == null && (widget.initialResultPath == null || widget.initialResultPath!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(BackgroundRemoverStrings.errorNoImageToExport),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ExportBottomSheet(
        vm: vm,
        isDark: Theme.of(context).brightness == Brightness.dark,
        onOptionTap: (action) async {
          Navigator.pop(sheetContext);
          final resultPath = vm.resultImagePath ?? widget.initialResultPath ?? '';
          if (resultPath.isEmpty) return;
          final result = await _runExport(vm, action, resultPath);
          if (!context.mounted) return;
          _showExportToast(context, result, resultPath, action);
        },
      ),
    );
  }

  Future<ExportResult> _runExport(
    BackgroundRemoverViewModel vm,
    ExportAction action,
    String resultPath,
  ) async {
    switch (action) {
      case ExportAction.saveAsPng:
        return vm.exportSaveAsPng();
      case ExportAction.saveAsJpg:
        return vm.exportSaveAsJpg();
      case ExportAction.saveToGallery:
        return vm.exportToGallery();
      case ExportAction.share:
        return vm.exportShare();
    }
  }

  void _showExportToast(
    BuildContext context,
    ExportResult result,
    String imagePath,
    ExportAction action,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    if (result.success) {
      final message = _exportSuccessMessage(action);
      final previewPath = File(imagePath).existsSync()
          ? imagePath
          : (result.path != null && File(result.path!).existsSync()
              ? result.path!
              : null);
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              if (previewPath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(previewPath),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
              if (previewPath != null) const SizedBox(width: 12),
              Expanded(
                child: Text(message),
              ),
            ],
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(result.message ?? BackgroundRemoverStrings.errorExportFailed),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  static String _exportSuccessMessage(ExportAction action) {
    switch (action) {
      case ExportAction.saveAsPng:
        return BackgroundRemoverStrings.exportSuccessPng;
      case ExportAction.saveAsJpg:
        return BackgroundRemoverStrings.exportSuccessJpg;
      case ExportAction.saveToGallery:
        return BackgroundRemoverStrings.exportSuccessGallery;
      case ExportAction.share:
        return BackgroundRemoverStrings.exportSuccessShared;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Consumer<BackgroundRemoverViewModel>(
            builder: (context, vm, _) {
              final beforePath = vm.selectedImagePath;
              final afterPath =
                  vm.resultImagePath ?? widget.initialResultPath ?? '';
              final hasBefore = beforePath != null &&
                  beforePath.isNotEmpty &&
                  File(beforePath).existsSync();
              final hasAfter = afterPath.isNotEmpty &&
                  File(afterPath).existsSync();

              return Stack(
                fit: StackFit.expand,
                children: [
                  FadeTransition(
                    opacity: _enterFade,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildAppBar(context, textPrimary, textSecondary),
                        Expanded(
                          child: Hero(
                            tag: kBackgroundRemoverResultHeroTag,
                            child: RepaintBoundary(
                              child: _ComparisonView(
                                beforePath: hasBefore ? beforePath : null,
                                afterPath: hasAfter ? afterPath : null,
                                sliderPosition: _sliderPosition,
                                onSliderDrag: _onSliderDrag,
                                transformController: _transformController,
                                checkerSize: _checkerSize,
                                isDark: isDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: AppTheme.spacingM,
                    right: AppTheme.spacingM,
                    bottom: AppTheme.spacingL,
                    child: _FloatingToolbar(
                      onUndo: _undoSlider,
                      onReset: _resetAll,
                      onExport: () => _export(context),
                      isDark: isDark,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    Color textPrimary,
    Color textSecondary,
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
            onPressed: () {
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
              child: Icon(CupertinoIcons.back, color: textPrimary),
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Text(
            BackgroundRemoverStrings.previewTitle,
            style: AppTheme.getTitleLarge(context).copyWith(color: textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Before/after comparison with pinch-zoom and draggable slider.
class _ComparisonView extends StatelessWidget {
  const _ComparisonView({
    required this.beforePath,
    required this.afterPath,
    required this.sliderPosition,
    required this.onSliderDrag,
    required this.transformController,
    required this.checkerSize,
    required this.isDark,
  });

  final String? beforePath;
  final String? afterPath;
  final double sliderPosition;
  final ValueChanged<double> onSliderDrag;
  final TransformationController transformController;
  final int checkerSize;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: () {
        AppHaptics.lightImpact();
        transformController.value = Matrix4.identity();
      },
      child: InteractiveViewer(
        transformationController: transformController,
        minScale: 0.5,
        maxScale: 4.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                  painter: CheckerboardPainter(
                    checkerSize: checkerSize.toDouble(),
                    isDark: isDark,
                  ),
                  size: Size(w, h),
                ),
                if (beforePath != null)
                  ClipRect(
                    clipper: _LeftClipper(sliderPosition),
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Image.file(
                          File(beforePath!),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => ShimmerSkeleton(
                            width: w,
                            height: h,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (afterPath != null && afterPath!.isNotEmpty)
                  ClipRect(
                    clipper: _RightClipper(sliderPosition),
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Image.file(
                          File(afterPath!),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => ShimmerSkeleton(
                            width: w,
                            height: h,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (beforePath == null && (afterPath == null || afterPath!.isEmpty))
                  Center(
                    child: ShimmerSkeleton(
                      width: 160,
                      height: 160,
                      isDark: isDark,
                    ),
                  ),
                _SliderHandle(
                  position: sliderPosition,
                  width: w,
                  height: h,
                  onDrag: onSliderDrag,
                  isDark: isDark,
                ),
              ],
            ),
            );
          },
        ),
      ),
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  _LeftClipper(this.position);
  final double position;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, position * size.width, size.height);

  @override
  bool shouldReclip(covariant _LeftClipper old) => old.position != position;
}

class _RightClipper extends CustomClipper<Rect> {
  _RightClipper(this.position);
  final double position;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(position * size.width, 0, size.width, size.height);

  @override
  bool shouldReclip(covariant _RightClipper old) => old.position != position;
}

/// Draggable vertical slider handle with haptic on drag.
class _SliderHandle extends StatelessWidget {
  const _SliderHandle({
    required this.position,
    required this.width,
    required this.height,
    required this.onDrag,
    required this.isDark,
  });

  final double position;
  final double width;
  final double height;
  final ValueChanged<double> onDrag;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final x = position * width;
    final lineColor = isDark ? Colors.white70 : Colors.black87;
    final handleColor = isDark ? AppTheme.darkSurface : Colors.white;

    return Positioned(
      left: 0,
      top: 0,
      right: 0,
      bottom: 0,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) {
          final localX = (x + details.delta.dx).clamp(0.0, width);
          onDrag(localX / width);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: x - 1,
              top: 0,
              bottom: 0,
              width: 2,
              child: Container(color: lineColor),
            ),
            Positioned(
              left: x - 20,
              top: height / 2 - 20,
              child: IgnorePointer(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: handleColor,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.getCardShadow(isDark),
                    border: Border.all(
                      color: lineColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.compare_arrows,
                    size: 20,
                    color: isDark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Checkerboard for transparency preview.
class CheckerboardPainter extends CustomPainter {
  CheckerboardPainter({required this.checkerSize, required this.isDark});

  final double checkerSize;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final light = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA);
    final dark = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFD1D1D6);

    for (var y = 0.0; y < size.height; y += checkerSize) {
      for (var x = 0.0; x < size.width; x += checkerSize) {
        final isLight = ((x / checkerSize).floor() + (y / checkerSize).floor()) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, checkerSize, checkerSize),
          Paint()..color = isLight ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CheckerboardPainter old) =>
      old.checkerSize != checkerSize || old.isDark != isDark;
}

/// Export bottom sheet: Save as PNG/JPG, Save to gallery, Share. Glassmorphism + animated entrance.
class _ExportBottomSheet extends StatefulWidget {
  const _ExportBottomSheet({
    required this.vm,
    required this.isDark,
    required this.onOptionTap,
  });

  final BackgroundRemoverViewModel vm;
  final bool isDark;
  final void Function(ExportAction action) onOptionTap;

  @override
  State<_ExportBottomSheet> createState() => _ExportBottomSheetState();
}

class _ExportBottomSheetState extends State<_ExportBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: kAnimMedium,
      vsync: this,
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blur = AppTheme.getGlassBlurSigma();
    final opacity = AppTheme.getGlassOpacity(widget.isDark);
    final borderOpacity = AppTheme.getGlassBorderOpacity(widget.isDark);
    final surface = widget.isDark ? AppTheme.darkSurface : Colors.white;
    final textColor = widget.isDark
        ? AppTheme.darkTextPrimary
        : AppTheme.lightTextPrimary;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppTheme.cardBorderRadius),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur * 0.6, sigmaY: blur * 0.6),
        child: Container(
          decoration: BoxDecoration(
            color: surface.withValues(alpha: opacity),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.cardBorderRadius),
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: borderOpacity),
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.spacingL,
                AppTheme.spacingM,
                AppTheme.spacingL,
                AppTheme.spacingXL,
              ),
              child: SlideTransition(
                position: _slideAnim,
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        BackgroundRemoverStrings.previewExportTitle,
                        style: AppTheme.getTitleMedium(context).copyWith(
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingL),
                      Row(
                        children: [
                          Expanded(
                            child: _ExportOptionTile(
                              icon: CupertinoIcons.photo,
                              label: BackgroundRemoverStrings.exportSaveAsPng,
                              subtitle: BackgroundRemoverStrings.exportSaveAsPngSubtitle,
                              onTap: () => widget.onOptionTap(ExportAction.saveAsPng),
                            ),
                          ),
                          Expanded(
                            child: _ExportOptionTile(
                              icon: CupertinoIcons.doc_fill,
                              label: BackgroundRemoverStrings.exportSaveAsJpg,
                              subtitle: BackgroundRemoverStrings.exportSaveAsJpgSubtitle,
                              onTap: () => widget.onOptionTap(ExportAction.saveAsJpg),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingS),
                      Row(
                        children: [
                          Expanded(
                            child: _ExportOptionTile(
                              icon: CupertinoIcons.photo_on_rectangle,
                              label: BackgroundRemoverStrings.exportSaveToGallery,
                              subtitle: BackgroundRemoverStrings.exportSaveToGallerySubtitle,
                              onTap: () => widget.onOptionTap(ExportAction.saveToGallery),
                            ),
                          ),
                          Expanded(
                            child: _ExportOptionTile(
                              icon: CupertinoIcons.share,
                              label: BackgroundRemoverStrings.exportShare,
                              subtitle: BackgroundRemoverStrings.exportShareSubtitle,
                              onTap: () => widget.onOptionTap(ExportAction.share),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportOptionTile extends StatelessWidget {
  const _ExportOptionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final subColor = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppTheme.spacingM,
            horizontal: AppTheme.spacingS,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 32, color: textColor),
              const SizedBox(height: AppTheme.spacingXS),
              Text(
                label,
                style: AppTheme.getBodyMedium(context).copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                subtitle,
                style: AppTheme.getCaption(context).copyWith(color: subColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Glassmorphism floating toolbar: Undo, Reset, Export.
class _FloatingToolbar extends StatelessWidget {
  const _FloatingToolbar({
    required this.onUndo,
    required this.onReset,
    required this.onExport,
    required this.isDark,
    required this.textPrimary,
    required this.textSecondary,
  });

  final VoidCallback onUndo;
  final VoidCallback onReset;
  final VoidCallback onExport;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    final blur = AppTheme.getGlassBlurSigma();
    final opacity = AppTheme.getGlassOpacity(isDark);
    final borderOpacity = AppTheme.getGlassBorderOpacity(isDark);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur * 0.6, sigmaY: blur * 0.6),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingM,
            vertical: AppTheme.spacingS,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: borderOpacity),
              width: 1,
            ),
            boxShadow: AppTheme.getCardShadow(isDark),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ToolbarButton(
                icon: CupertinoIcons.arrow_uturn_left,
                label: BackgroundRemoverStrings.previewUndo,
                onTap: onUndo,
                textSecondary: textSecondary,
              ),
              _ToolbarButton(
                icon: CupertinoIcons.arrow_counterclockwise,
                label: BackgroundRemoverStrings.previewReset,
                onTap: onReset,
                textSecondary: textSecondary,
              ),
              _ToolbarButton(
                icon: CupertinoIcons.square_arrow_up,
                label: BackgroundRemoverStrings.previewExport,
                onTap: onExport,
                textSecondary: textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.textSecondary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingM,
            vertical: AppTheme.spacingS,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: textSecondary),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTheme.getCaption(context).copyWith(color: textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
