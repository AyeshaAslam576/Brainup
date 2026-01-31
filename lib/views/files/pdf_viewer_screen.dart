import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../features/files/pdf/pdf.dart' as pdf_feature;
import '../../features/files/pdf/data/pdf_document_model.dart';
import '../../features/files/pdf/presentation/widgets/recent_pdf_list_tile.dart';

// Shared layout constants for floating header
const double _kFloatingHeaderHeight = 76;
const double _kFloatingHeaderMargin = 12;
const double _kFloatingHeaderHorizontalMargin = 20;

/// PDF Viewer hub: floating glassmorphic header, list-tile recents, FAB. Premium aesthetic.
class PDFViewerScreen extends StatefulWidget {
  const PDFViewerScreen({super.key});

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  String? _errorMessage;
  List<PdfDocumentModel> _recents = [];
  late AnimationController _entranceController;
  late Animation<double> _entranceFade;
  late Animation<Offset> _entranceSlide;

  Future<void> _loadRecents() async {
    final repo = context.read<pdf_feature.RecentPdfRepository>();
    final list = await repo.getRecentDocuments();
    if (mounted) setState(() => _recents = list);
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _entranceFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRecents();
      _entranceController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _openRecent(PdfDocumentModel doc) async {
    final file = File(doc.filePath);
    if (!file.existsSync()) {
      if (mounted) _loadRecents();
      return;
    }
    await Navigator.of(context).push(_pdfReaderRoute(doc.filePath));
    if (mounted) _loadRecents();
  }

  static PageRouteBuilder<void> _pdfReaderRoute(String path) {
    return PageRouteBuilder<void>(
      pageBuilder: (context, _, __) => pdf_feature.PdfReaderScreen(filePath: path),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const curve = Curves.easeOutCubic;
        final slide = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: curve));
        final fade = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(parent: animation, curve: curve),
        );
        return SlideTransition(
          position: slide,
          child: FadeTransition(opacity: fade, child: child),
        );
      },
      transitionDuration: const Duration(milliseconds: 320),
    );
  }

  Future<void> _openPdf() async {
    if (_isLoading) return;
    AppHaptics.mediumImpact();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: false,
        withReadStream: false,
        allowMultiple: false,
      );

      if (!mounted) return;

      if (result == null || result.files.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      final picked = result.files.single;
      final path = picked.path;

      if (path == null || path.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not access file. Try again or check storage permission.';
        });
        _showErrorSnackBar();
        return;
      }

      final file = File(path);
      if (!file.existsSync()) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'File no longer exists or cannot be read.';
        });
        _showErrorSnackBar();
        return;
      }

      setState(() => _isLoading = false);

      await Navigator.of(context).push(_pdfReaderRoute(path));
      if (mounted) _loadRecents();
    } on Exception catch (e) {
      if (!mounted) return;
      final message = _userFriendlyError(e);
      setState(() {
        _isLoading = false;
        _errorMessage = message;
      });
      _showErrorSnackBar();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Something went wrong. Please try again.';
      });
      _showErrorSnackBar();
    }
  }

  void _showErrorSnackBar() {
    if (!mounted || _errorMessage == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_errorMessage!),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.errorContainer,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Theme.of(context).colorScheme.onErrorContainer,
          onPressed: () {},
        ),
      ),
    );
  }

  String _userFriendlyError(Exception e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('permission') || msg.contains('access denied')) {
      return 'Storage access denied. Allow access in Settings.';
    }
    if (msg.contains('cancel') || msg.contains('abort')) {
      return 'Selection was cancelled.';
    }
    return 'Could not open file. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          top: true,
          bottom: true,
          left: true,
          right: true,
          child: Stack(
            children: [
              // Body: scrollable content with top padding so it flows under the header
              Positioned.fill(
                child: FadeTransition(
                  opacity: _entranceFade,
                  child: SlideTransition(
                    position: _entranceSlide,
                    child: RefreshIndicator(
                      onRefresh: _loadRecents,
                      color: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.surface,
                      child: Padding(
                        padding: const EdgeInsets.only(top: _kFloatingHeaderHeight + _kFloatingHeaderMargin + 8),
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            if (_recents.isNotEmpty) ...[
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(_kFloatingHeaderHorizontalMargin, 12, _kFloatingHeaderHorizontalMargin, 8),
                                  child: Text(
                                    'Recent',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(horizontal: _kFloatingHeaderHorizontalMargin),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final doc = _recents[index];
                                      return Dismissible(
                                        key: ValueKey<String>(doc.filePath),
                                        direction: DismissDirection.endToStart,
                                        background: Container(
                                          alignment: Alignment.centerRight,
                                          padding: const EdgeInsets.only(right: 20),
                                          margin: const EdgeInsets.only(bottom: 10),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.errorContainer,
                                            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
                                          ),
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            color: theme.colorScheme.onErrorContainer,
                                            size: 28,
                                          ),
                                        ),
                                        confirmDismiss: (direction) async {
                                          AppHaptics.lightImpact();
                                          await context.read<pdf_feature.RecentPdfRepository>().removeFromRecents(doc.filePath);
                                          if (mounted) _loadRecents();
                                          return true;
                                        },
                                        child: RecentPdfListTile(
                                          document: doc,
                                          animationIndex: index,
                                          onTap: () {
                                            AppHaptics.lightImpact();
                                            _openRecent(doc);
                                          },
                                        ),
                                      );
                                    },
                                    childCount: _recents.length,
                                  ),
                                ),
                              ),
                              const SliverToBoxAdapter(child: SizedBox(height: 100)),
                            ] else if (_isLoading)
                              const SliverFillRemaining(
                                child: Center(
                                  child: SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: CircularProgressIndicator(strokeWidth: 2.5),
                                  ),
                                ),
                              )
                            else
                              SliverFillRemaining(
                                child: _EmptyState(
                                  isDark: isDark,
                                  theme: theme,
                                  onOpenPdf: _openPdf,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Floating glassmorphic header
              Positioned(
                top: _kFloatingHeaderMargin,
                left: _kFloatingHeaderHorizontalMargin,
                right: _kFloatingHeaderHorizontalMargin,
                child: FadeTransition(
                  opacity: _entranceFade,
                  child: SlideTransition(
                    position: _entranceSlide,
                    child: _FloatingGlassHeader(
                      isDark: isDark,
                      theme: theme,
                      onBack: _isLoading
                          ? null
                          : () {
                              AppHaptics.lightImpact();
                              Navigator.of(context).pop();
                            },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _isLoading
          ? null
          : Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: FloatingActionButton.extended(
                heroTag: null,
                onPressed: _openPdf,
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                elevation: 0,
                focusElevation: 0,
                extendedPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                icon: const Icon(Icons.add_rounded, size: 24),
                label: Text(
                  'Open PDF',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
    );
  }
}

/// Premium floating header: glassmorphism, primary accent, refined typography.
class _FloatingGlassHeader extends StatelessWidget {
  const _FloatingGlassHeader({
    required this.isDark,
    required this.theme,
    this.onBack,
  });

  final bool isDark;
  final ThemeData theme;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    const double blurSigma = 12;
    final surfaceColor = theme.colorScheme.surface;
    final primaryColor = theme.colorScheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          height: _kFloatingHeaderHeight,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                primaryColor.withValues(alpha: isDark ? 0.22 : 0.18),
                primaryColor.withValues(alpha: isDark ? 0.12 : 0.10),
                surfaceColor.withValues(alpha: isDark ? 0.38 : 0.78),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withValues(
                  alpha: isDark ? 0.3 : 0.1,
                ),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onBack,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black)
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: theme.colorScheme.onSurface,
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PDF Viewer',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Read & manage documents',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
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

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    this.isDark,
    required this.theme,
    required this.onOpenPdf,
  });

  final bool? isDark;
  final ThemeData theme;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppTheme.gradientBlue,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.picture_as_pdf_rounded,
                  color: theme.colorScheme.onPrimary,
                  size: 40,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'No recent PDFs',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Open a PDF to start reading. Your recent files will appear here.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: onOpenPdf,
                icon: const Icon(Icons.folder_open_rounded, size: 22),
                label: const Text('Open PDF'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
