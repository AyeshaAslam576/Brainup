import 'dart:typed_data';
import 'dart:ui';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/animations/haptic_feedback.dart';
import '../../../../core/animations/page_transitions.dart';
import '../../../../core/widgets/shimmer_skeleton.dart';
import '../../../../services/image_thumbnail_cache.dart';
import '../../background_remover_constants.dart';
import '../../background_remover_strings.dart';
import '../../routes/background_remover_routes.dart';
import '../../viewmodel/background_remover_viewmodel.dart';
import '../../data/recent_background_image.dart';

/// Entry screen: premium hero with "Pick Image" CTA → image picker → Processing.
/// Validates image size before navigating; shows error UI if too large.
class BackgroundRemoverHomeScreen extends StatefulWidget {
  const BackgroundRemoverHomeScreen({super.key});

  @override
  State<BackgroundRemoverHomeScreen> createState() =>
      _BackgroundRemoverHomeScreenState();
}

class _BackgroundRemoverHomeScreenState extends State<BackgroundRemoverHomeScreen>
    with TickerProviderStateMixin {
  static const Duration _enterDuration = kAnimEnter;

  late AnimationController _enterController;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;
  late Animation<double> _headlineFade;
  late Animation<double> _subtitleFade;
  late Animation<double> _illustrationFade;
  late Animation<double> _ctaFade;
  late Animation<double> _secondaryFade;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      duration: _enterDuration,
      vsync: this,
    );

    const curve = Curves.easeOutCubic;
    _contentFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: curve),
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enterController, curve: curve));

    const start = 0.15;
    const end = 0.95;
    _headlineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(start, start + 0.2, curve: curve),
      ),
    );
    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: Interval(start + 0.1, start + 0.35, curve: curve),
      ),
    );
    _illustrationFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: Interval(start + 0.2, start + 0.5, curve: curve),
      ),
    );
    _ctaFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: Interval(start + 0.4, end, curve: curve),
      ),
    );
    _secondaryFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: Interval(start + 0.55, end, curve: curve),
      ),
    );

    _enterController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<BackgroundRemoverViewModel>().loadRecents();
      }
    });
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
  }

  void _showPickSourceSheet(BuildContext context) {
    AppHaptics.lightImpact();
    final vm = context.read<BackgroundRemoverViewModel>();
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PickSourceSheet(
        onGallery: () async {
          Navigator.pop(ctx);
          final path = await vm.pickFromGallery();
          if (!mounted) return;
          if (path != null) {
            final isValid = await _isImageSizeValid(path);
            if (!mounted) return;
            if (isValid) {
              navigator.push(
                CupertinoSlideFadeRoute(
                  page: BackgroundRemoverRouteBuilder.processing(imagePath: path),
                ),
              );
            } else {
              AppHaptics.heavyImpact();
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: const Text(BackgroundRemoverStrings.errorImageTooLarge),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: errorColor,
                ),
              );
            }
          }
        },
        onCamera: () async {
          Navigator.pop(ctx);
          final path = await vm.pickFromCamera();
          if (!mounted) return;
          if (path != null) {
            final isValid = await _isImageSizeValid(path);
            if (!mounted) return;
            if (isValid) {
              navigator.push(
                CupertinoSlideFadeRoute(
                  page: BackgroundRemoverRouteBuilder.processing(imagePath: path),
                ),
              );
            } else {
              AppHaptics.heavyImpact();
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: const Text(BackgroundRemoverStrings.errorImageTooLarge),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: errorColor,
                ),
              );
            }
          }
        },
      ),
    );
  }

  /// Validates file size ≤ kMaxImageSizeBytes (avoids jank by not opening Processing).
  Future<bool> _isImageSizeValid(String path) async {
    try {
      final file = File(path);
      if (!file.existsSync()) return false;
      final length = await file.length();
      return length <= kMaxImageSizeBytes;
    } catch (_) {
      return false;
    }
  }

  void _openProcessingWithPath(BuildContext context, String path) {
    context.read<BackgroundRemoverViewModel>().selectRecent(path);
    context.pushWithTransition(
      BackgroundRemoverRouteBuilder.processing(imagePath: path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;
    final textSecondary =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width > 600;
    final horizontalPadding = isWide ? size.width * 0.12 : AppTheme.spacingM;
    final maxContentWidth = isWide ? 440.0 : double.infinity;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GlassAppBar(
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 0 : AppTheme.spacingM,
                      ),
                      child: AnimatedBuilder(
                        animation: _enterController,
                        builder: (context, child) {
                          return SlideTransition(
                            position: _contentSlide,
                            child: FadeTransition(
                              opacity: _contentFade,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    height: isWide ? 32 : 24,
                                  ),
                                  FadeTransition(
                                    opacity: _headlineFade,
                                    child: Text(
                                      BackgroundRemoverStrings.homeHeadline,
                                      style: AppTheme.getDisplaySmall(context)
                                          .copyWith(
                                            color: textPrimary,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.5,
                                          ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  SizedBox(
                                    height: isWide ? 16 : 12,
                                  ),
                                  FadeTransition(
                                    opacity: _subtitleFade,
                                    child: Text(
                                      BackgroundRemoverStrings.homeTagline,
                                      style: AppTheme.getBodyLarge(context)
                                          .copyWith(
                                            color: textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  SizedBox(height: AppTheme.spacingS),
                                  FadeTransition(
                                    opacity: _subtitleFade,
                                    child: Consumer<BackgroundRemoverViewModel>(
                                      builder: (context, vm, _) =>
                                          _ModeBadge(isEnhanced: vm.isEnhancedMode),
                                    ),
                                  ),
                                  SizedBox(
                                    height: isWide ? 48 : 40,
                                  ),
                                  FadeTransition(
                                    opacity: _illustrationFade,
                                    child: Hero(
                                      tag: kBackgroundRemoverHeroIllustrationTag,
                                      child: _IllustrationPlaceholder(
                                        isDark: isDark,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height: isWide ? 48 : 40,
                                  ),
                                  FadeTransition(
                                    opacity: _ctaFade,
                                    child: _GradientCtaButton(
                                      onPressed: () =>
                                          _showPickSourceSheet(context),
                                      label: BackgroundRemoverStrings.homePickImageButton,
                                    ),
                                  ),
                                  SizedBox(height: AppTheme.spacingM),
                                  FadeTransition(
                                    opacity: _secondaryFade,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          CupertinoIcons.wifi_slash,
                                          size: 14,
                                          color: textSecondary
                                              .withValues(alpha: 0.8),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          BackgroundRemoverStrings.homeOfflineHint,
                                          style: AppTheme.getCaption(context)
                                              .copyWith(
                                            color: textSecondary
                                                .withValues(alpha: 0.9),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Consumer<BackgroundRemoverViewModel>(
                                    builder: (context, vm, _) {
                                      // Show loading skeletons when recents haven't loaded yet
                                      if (!vm.recentsLoaded && vm.recentImages.isEmpty) {
                                        return Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            SizedBox(height: AppTheme.spacingL),
                                            Padding(
                                              padding: const EdgeInsets.only(left: 4),
                                              child: Text(
                                                BackgroundRemoverStrings.homeRecentLabel,
                                                style: AppTheme.getCaption(context).copyWith(
                                                  color: textSecondary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: AppTheme.spacingS),
                                            SizedBox(
                                              height: 100,
                                              child: ListView.separated(
                                                scrollDirection: Axis.horizontal,
                                                itemCount: 4,
                                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                                itemBuilder: (context, i) {
                                                  return ShimmerSkeleton(
                                                    width: 100,
                                                    height: 100,
                                                    borderRadius: BorderRadius.circular(
                                                      AppTheme.cardBorderRadius,
                                                    ),
                                                    isDark: isDark,
                                                  );
                                                },
                                              ),
                                            ),
                                            SizedBox(height: isWide ? 48 : 32),
                                          ],
                                        );
                                      }
                                      
                                      // Show nothing when recents are loaded but empty
                                      if (vm.recentImages.isEmpty) {
                                        return SizedBox(height: isWide ? 48 : 32);
                                      }
                                      
                                      // Show actual recent images
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(height: AppTheme.spacingL),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                left: 4),
                                            child: Text(
                                              BackgroundRemoverStrings.homeRecentLabel,
                                              style: AppTheme.getCaption(
                                                      context)
                                                  .copyWith(
                                                color: textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(
                                              height: AppTheme.spacingS),
                                          SizedBox(
                                            height: 100,
                                            child: ListView.separated(
                                              scrollDirection:
                                                  Axis.horizontal,
                                              itemCount: vm.recentImages.length,
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(width: 12),
                                              itemBuilder: (context, i) {
                                                final item =
                                                    vm.recentImages[i];
                                                return _RecentImageCard(
                                                  item: item,
                                                  thumbnailCache: context
                                                      .read<
                                                          ImageThumbnailCache>(),
                                                  onTap: () =>
                                                      _openProcessingWithPath(
                                                          context, item.path),
                                                );
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                              height: isWide ? 48 : 32),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Glassmorphism top app bar.
class _GlassAppBar extends StatelessWidget {
  const _GlassAppBar({
    required this.textPrimary,
    required this.textSecondary,
  });

  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final blur = AppTheme.getGlassBlurSigma();
    final opacity = AppTheme.getGlassOpacity(isDark);
    final borderOpacity = AppTheme.getGlassBorderOpacity(isDark);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur * 0.6, sigmaY: blur * 0.6),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingM,
            vertical: AppTheme.spacingS,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: borderOpacity),
                width: 1,
              ),
            ),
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
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(CupertinoIcons.back, color: textPrimary),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      BackgroundRemoverStrings.homeTitle,
                      style: AppTheme.getTitleMedium(context).copyWith(
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      BackgroundRemoverStrings.homeSubtitle,
                      style: AppTheme.getBodySmall(context).copyWith(
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Center illustration placeholder (concept: image + magic/scissors).
class _IllustrationPlaceholder extends StatelessWidget {
  const _IllustrationPlaceholder({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width > 600;
    final illustrationSize = isWide ? 200.0 : 160.0;

    return SizedBox(
      width: illustrationSize,
      height: illustrationSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: illustrationSize,
            height: illustrationSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        AppTheme.darkPrimary.withValues(alpha: 0.25),
                        AppTheme.gradientPurple.first.withValues(alpha: 0.2),
                      ]
                    : [
                        AppTheme.lightPrimary.withValues(alpha: 0.2),
                        AppTheme.gradientPurple.first.withValues(alpha: 0.15),
                      ],
              ),
            ),
          ),
          Icon(
            CupertinoIcons.photo_fill,
            size: illustrationSize * 0.45,
            color: isDark
                ? AppTheme.darkTextSecondary.withValues(alpha: 0.9)
                : AppTheme.lightTextSecondary.withValues(alpha: 0.9),
          ),
          Positioned(
            right: illustrationSize * 0.05,
            bottom: illustrationSize * 0.12,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.darkSurface
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppTheme.getCardShadow(isDark),
              ),
              child: Icon(
                CupertinoIcons.scissors,
                size: 28,
                color: AppTheme.gradientPurple.first,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded CTA with gradient and subtle shadow; haptic on tap.
class _GradientCtaButton extends StatelessWidget {
  const _GradientCtaButton({
    required this.onPressed,
    required this.label,
  });

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark
        ? AppTheme.darkGradientPrimary
        : AppTheme.lightGradientPrimary;
    final shadow = AppTheme.getButtonShadow(gradientColors.first);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          AppHaptics.lightImpact();
          onPressed();
        },
        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
            boxShadow: shadow,
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.getTitleMedium(context).copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet: Gallery or Camera.
class _PickSourceSheet extends StatelessWidget {
  const _PickSourceSheet({
    required this.onGallery,
    required this.onCamera,
  });

  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardBorderRadius),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                BackgroundRemoverStrings.homePickSourceTitle,
                style: AppTheme.getTitleMedium(context).copyWith(
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spacingL),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      icon: CupertinoIcons.photo_on_rectangle,
                      label: BackgroundRemoverStrings.homePickGallery,
                      onTap: onGallery,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  Expanded(
                    child: _SourceTile(
                      icon: CupertinoIcons.camera_fill,
                      label: BackgroundRemoverStrings.homePickCamera,
                      onTap: onCamera,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge showing "Enhanced Mode" (online) or "Offline Mode".
class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.isEnhanced});

  final bool isEnhanced;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final bgColor = isEnhanced
        ? AppTheme.gradientBlue.first.withValues(alpha: 0.2)
        : AppTheme.lightTextTertiary.withValues(alpha: 0.2);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingS,
        vertical: AppTheme.spacingXS,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isEnhanced ? CupertinoIcons.wifi : CupertinoIcons.wifi_slash,
            size: 12,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            isEnhanced ? BackgroundRemoverStrings.modeEnhanced : BackgroundRemoverStrings.modeOffline,
            style: AppTheme.getCaption(context).copyWith(color: textColor),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.buttonBorderRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppTheme.spacingL,
          ),
          child: Column(
            children: [
              Icon(icon, size: 36, color: textPrimary),
              const SizedBox(height: AppTheme.spacingS),
              Text(
                label,
                style: AppTheme.getBodyMedium(context).copyWith(
                  color: textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recent image card: thumbnail + blur overlay + date; scale animation on tap.
class _RecentImageCard extends StatefulWidget {
  const _RecentImageCard({
    required this.item,
    required this.thumbnailCache,
    required this.onTap,
  });

  final RecentBackgroundImage item;
  final ImageThumbnailCache thumbnailCache;
  final VoidCallback onTap;

  @override
  State<_RecentImageCard> createState() => _RecentImageCardState();
}

class _RecentImageCardState extends State<_RecentImageCard>
    with SingleTickerProviderStateMixin {
  static const Duration _scaleDuration = kAnimFast;

  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: _scaleDuration,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    AppHaptics.lightImpact();
    await _scaleController.forward();
    await _scaleController.reverse();
    if (mounted) widget.onTap();
  }

  static String _formatDate(DateTime t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(t.year, t.month, t.day);
    if (d == today) return BackgroundRemoverStrings.dateToday;
    if (d == yesterday) return BackgroundRemoverStrings.dateYesterday;
    return '${BackgroundRemoverStrings.monthsShort[t.month - 1]} ${t.day}';
  }

  @override
  Widget build(BuildContext context) {
    const size = 100.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: _onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SizedBox(
          width: size,
          height: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FutureBuilder<List<int>?>(
                  future: widget.thumbnailCache.getThumbnail(widget.item.path),
                  builder: (context, snapshot) {
                    if (snapshot.hasData && snapshot.data != null) {
                      return Image.memory(
                        Uint8List.fromList(snapshot.data!),
                        fit: BoxFit.cover,
                      );
                    }
                    if (File(widget.item.path).existsSync()) {
                      return Image.file(
                        File(widget.item.path),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => ShimmerSkeleton(
                          width: size,
                          height: size,
                          isDark: isDark,
                        ),
                      );
                    }
                    return ShimmerSkeleton(
                      width: size,
                      height: size,
                      isDark: isDark,
                    );
                  },
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: Text(
                    _formatDate(widget.item.timestamp),
                    style: AppTheme.getCaption(context).copyWith(
                      color: textColor,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
