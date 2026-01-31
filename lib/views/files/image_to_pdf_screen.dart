import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/animations/haptic_feedback.dart';
import '../../core/theme/app_theme.dart';
import '../../features/files/pdf/data/pdf_document_model.dart';
import '../../features/files/pdf/pdf.dart' as pdf_feature;
import '../../services/image_thumbnail_cache.dart';
import '../../services/image_to_pdf_service.dart';
import '../../viewmodels/image_to_pdf_viewmodel.dart';

const double _kImageToPdfHeaderHeight = 62;

/// Purple–bluish gradient for empty card, recents tiles and container.
const List<Color> _kPurpleBlueGradient = [
  Color(0xFF667EEA),
  Color(0xFF4FACFE),
];

/// Image → PDF: pick images, reorder, generate PDF offline. Premium UI.
/// Provides [ImageToPdfViewModel] and delegates state/actions to it.
class ImageToPDFScreen extends StatelessWidget {
  const ImageToPDFScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ImageToPdfViewModel>(
      create: (ctx) => ImageToPdfViewModel(ctx.read<ImageToPdfService>()),
      child: const _ImageToPDFView(),
    );
  }
}

class _ImageToPDFView extends StatefulWidget {
  const _ImageToPDFView();

  @override
  State<_ImageToPDFView> createState() => _ImageToPDFViewState();
}

class _ImageToPDFViewState extends State<_ImageToPDFView>
    with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<double> _entranceFade;
  late Animation<Offset> _entranceSlide;

  /// PDFs created by this feature (path contains 'image_to_pdf'), newest first.
  List<PdfDocumentModel> _recentPdfs = [];

  Future<void> _loadRecents() async {
    if (!mounted) return;
    final repo = context.read<pdf_feature.RecentPdfRepository>();
    final list = await repo.getRecentDocuments();
    if (!mounted) return;
    final filtered = list
        .where((doc) => doc.filePath.contains('image_to_pdf'))
        .toList();
    setState(() => _recentPdfs = filtered);
  }

  Future<void> _openRecentPdf(PdfDocumentModel doc) async {
    final file = File(doc.filePath);
    if (!file.existsSync()) {
      if (mounted) _loadRecents();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => pdf_feature.PdfReaderScreen(filePath: doc.filePath),
      ),
    );
    if (mounted) _loadRecents();
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _entranceFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceSlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRecents());
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages(BuildContext context, ImageToPdfViewModel vm) async {
    AppHaptics.mediumImpact();
    await vm.pickImages();
    if (!context.mounted) return;
    if (vm.error != null) {
      _showSnackBar(context, vm.error!, isError: true);
      vm.clearError();
    }
    if (vm.infoMessage != null) {
      _showSnackBar(context, vm.infoMessage!, isError: false);
      vm.clearInfoMessage();
    }
    Future.delayed(const Duration(milliseconds: 400), () {
      if (context.mounted) vm.clearStaggerNewIndices();
    });
  }

  void _removeImage(BuildContext context, ImageToPdfViewModel vm, int index) {
    final undo = vm.removeImage(index);
    if (undo == null) return;
    AppHaptics.lightImpact();
    _showSnackBarWithUndo(
      context,
      'Image removed',
      isError: false,
      onUndo: () => vm.insertImageAt(undo.index, undo.path),
    );
  }

  void _clearAll(ImageToPdfViewModel vm) {
    if (vm.imagePaths.isEmpty) return;
    AppHaptics.mediumImpact();
    vm.clearAll();
  }

  void _reorder(ImageToPdfViewModel vm, int oldIndex, int newIndex) {
    AppHaptics.selection();
    vm.reorder(oldIndex, newIndex);
  }

  Future<void> _takePhoto(BuildContext context, ImageToPdfViewModel vm) async {
    AppHaptics.mediumImpact();
    await vm.takePhoto();
    if (!context.mounted) return;
    if (vm.error != null) {
      _showSnackBar(context, vm.error!, isError: true);
      vm.clearError();
    }
    if (vm.infoMessage != null) {
      _showSnackBar(context, vm.infoMessage!, isError: false);
      vm.clearInfoMessage();
    }
    Future.delayed(const Duration(milliseconds: 400), () {
      if (context.mounted) vm.clearStaggerNewIndices();
    });
  }

  Future<void> _createPdf(BuildContext context, ImageToPdfViewModel vm) async {
    if (vm.imagePaths.isEmpty) return;
    AppHaptics.mediumImpact();
    final options = await _showCreatePdfDialog(context);
    if (options == null || !context.mounted) return;
    if (vm.imagePaths.length >= 30) {
      final confirmed = await _showLargePdfConfirmDialog(context, vm.imagePaths.length);
      if (!confirmed || !context.mounted) return;
    }
    final result = await vm.createPdf(
      outputFileName: options.fileName,
      pageSize: options.pageSize,
    );
    if (!context.mounted) return;
    if (result != null) {
      await context.read<pdf_feature.RecentPdfRepository>().addOrUpdateRecent(
        result.path,
        p.basename(result.path),
        1,
      );
      if (!context.mounted) return;
      _showSuccessSheet(
        context,
        path: result.path,
        pagesAdded: result.pagesAdded,
        skippedNotFound: result.skippedNotFound,
        whenClosed: () => _loadRecents(),
      );
    } else if (vm.error != null) {
      _showSnackBar(context, vm.error!, isError: true);
      vm.clearError();
    }
  }

  void _showSnackBar(BuildContext context, String message, {bool isError = true}) {
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.inverseSurface,
      ),
    );
  }

  void _showSnackBarWithUndo(
    BuildContext context,
    String message, {
    required bool isError,
    required VoidCallback onUndo,
  }) {
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.inverseSurface,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          textColor: theme.colorScheme.primary,
          onPressed: () {
            AppHaptics.lightImpact();
            onUndo();
          },
        ),
      ),
    );
  }

  Future<bool> _showLargePdfConfirmDialog(BuildContext context, int imageCount) async {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create large PDF?'),
        content: Text('Create PDF with $imageCount images? This may take a moment.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Create PDF'),
          ),
        ],
      ),
    ).then((v) => v ?? false);
  }

  Future<({String? fileName, ImageToPdfPageSize pageSize})?> _showCreatePdfDialog(BuildContext context) async {
    final now = DateTime.now();
    final defaultName =
        'Document_${now.year}${now.month.toString().padLeft(2, '0')}${now.day}';
    return showDialog<({String? fileName, ImageToPdfPageSize pageSize})>(
      context: context,
      builder: (ctx) => _CreatePdfDialog(
        defaultFileName: defaultName,
        onConfirm: (fileName, pageSize) => Navigator.of(ctx).pop((
          fileName: fileName,
          pageSize: pageSize,
        )),
        onCancel: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  void _showSuccessSheet(
    BuildContext context, {
    required String path,
    required int pagesAdded,
    int skippedNotFound = 0,
    VoidCallback? whenClosed,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SuccessBottomSheet(
        filePath: path,
        pagesAdded: pagesAdded,
        skippedNotFound: skippedNotFound,
        onOpenPdf: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => pdf_feature.PdfReaderScreen(filePath: path),
            ),
          ).then((_) => whenClosed?.call());
        },
        onShare: () {
          AppHaptics.lightImpact();
          Share.shareXFiles([XFile(path)]);
        },
        onDone: () => Navigator.of(ctx).pop(),
      ),
    ).then((_) => whenClosed?.call());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ImageToPdfViewModel>();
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
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, theme, isDark),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: FadeTransition(
                            opacity: _entranceFade,
                            child: SlideTransition(
                              position: _entranceSlide,
                              child: vm.imagePaths.isEmpty
                                  ? _buildEmptyState(context, vm, theme, isDark)
                                  : _buildImageList(context, vm, theme, isDark),
                            ),
                          ),
                        ),
                        if (vm.imagePaths.isEmpty) _buildRecentsSection(context, theme, isDark),
                      ],
                    ),
                  ),
                  if (vm.imagePaths.isNotEmpty) _buildCreateButton(context, vm, theme, isDark),
                ],
              ),
              if (vm.isGenerating) _buildLoadingOverlay(context, vm, theme),
            ],
          ),
        ),
      ),
    );
  }

  static const double _kRecentsSectionHeight = 220;

  Widget _buildRecentsSection(BuildContext context, ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Recent PDFs',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: _kRecentsSectionHeight,
            child: _recentPdfs.isEmpty
                ? Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _kPurpleBlueGradient[0].withValues(alpha: isDark ? 0.12 : 0.08),
                          _kPurpleBlueGradient[1].withValues(alpha: isDark ? 0.10 : 0.06),
                        ],
                      ),
                      border: Border.all(
                        color: _kPurpleBlueGradient[0].withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'No recent PDFs',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: _recentPdfs.length,
                    itemBuilder: (context, index) {
                      final doc = _recentPdfs[index];
                      return _ImageToPdfRecentTile(
                        document: doc,
                        theme: theme,
                        onTap: () => _openRecentPdf(doc),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeData theme, bool isDark) {
    final primaryColor = theme.colorScheme.primary;
    final surfaceColor = theme.colorScheme.surface;
    return Container(
      width: double.infinity,
      height: _kImageToPdfHeaderHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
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
        border: Border(
          bottom: BorderSide(
            color: primaryColor.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                AppHaptics.lightImpact();
                Navigator.of(context).pop();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: theme.colorScheme.onSurface,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Image → PDF',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Convert images to PDF',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ImageToPdfViewModel vm, ThemeData theme, bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _kPurpleBlueGradient[0].withValues(alpha: isDark ? 0.22 : 0.18),
                        _kPurpleBlueGradient[1].withValues(alpha: isDark ? 0.18 : 0.14),
                        theme.colorScheme.surface.withValues(alpha: isDark ? 0.35 : 0.82),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    border: Border.all(
                      color: _kPurpleBlueGradient[0].withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: _kPurpleBlueGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _kPurpleBlueGradient[0].withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.photo_library_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Add images',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select JPG or PNG images. Order them, then create your PDF—all offline.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.35,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'JPG, PNG • Order sets page order',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          Semantics(
                            button: true,
                            label: 'Take photo',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _takePhoto(context, vm),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: theme.colorScheme.primary.withValues(alpha: 0.5),
                                    ),
                                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.camera_alt_rounded, color: theme.colorScheme.primary, size: 20),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Take photo',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Add images',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _pickImages(context, vm),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary,
                                        theme.colorScheme.primary.withValues(alpha: 0.85),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: theme.colorScheme.primary.withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_photo_alternate_rounded, color: theme.colorScheme.onPrimary, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Add images',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          color: theme.colorScheme.onPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageList(BuildContext context, ImageToPdfViewModel vm, ThemeData theme, bool isDark) {
    final imagePaths = vm.imagePaths;
    final staggerNewIndices = vm.staggerNewIndices;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${imagePaths.length} image${imagePaths.length == 1 ? '' : 's'}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: () => _clearAll(vm),
                    icon: const Icon(Icons.delete_sweep_rounded, size: 20),
                    label: const Text('Clear all'),
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                  ),
                  IconButton(
                    onPressed: () => _takePhoto(context, vm),
                    icon: const Icon(Icons.camera_alt_rounded, size: 20),
                    tooltip: 'Take photo',
                    style: IconButton.styleFrom(foregroundColor: theme.colorScheme.primary),
                  ),
                  TextButton.icon(
                    onPressed: () => _pickImages(context, vm),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('Add more'),
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.primary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Semantics(
              label: 'Reorder list. ${imagePaths.length} image${imagePaths.length == 1 ? '' : 's'}.',
              child: ReorderableListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: imagePaths.length,
                onReorder: (oldIndex, newIndex) => _reorder(vm, oldIndex, newIndex),
                buildDefaultDragHandles: false,
                itemBuilder: (context, index) {
                  final path = imagePaths[index];
                  final isNew = staggerNewIndices.contains(index);
                  final minNew = staggerNewIndices.isEmpty ? index : staggerNewIndices.reduce((a, b) => a < b ? a : b);
                  final staggerDelay = isNew ? (index - minNew) * 0.05 : 0.0;
                  final thumbnailCache = context.read<ImageThumbnailCache>();
                  return _StaggeredImageTile(
                    key: ValueKey(path),
                    imagePath: path,
                    index: index,
                    totalCount: imagePaths.length,
                    onRemove: () => _removeImage(context, vm, index),
                    theme: theme,
                    thumbnailCache: thumbnailCache,
                    animateIn: isNew,
                    delaySeconds: staggerDelay,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateButton(BuildContext context, ImageToPdfViewModel vm, ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.2),
                  theme.colorScheme.surface.withValues(alpha: isDark ? 0.5 : 0.9),
                ],
              ),
              border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.25)),
            ),
            child: SafeArea(
              top: false,
              child: Semantics(
                button: true,
                label: 'Create PDF',
                enabled: !vm.isGenerating,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: vm.isGenerating ? null : () => _createPdf(context, vm),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.primary.withValues(alpha: 0.88),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, color: theme.colorScheme.onPrimary, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Create PDF',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay(BuildContext context, ImageToPdfViewModel vm, ThemeData theme) {
    final creationCurrent = vm.creationCurrent;
    final creationTotal = vm.creationTotal;
    final showProgress = creationTotal >= 10 &&
        creationTotal > 0 &&
        creationTotal < ImageToPdfService.isolateThreshold;
    return Positioned.fill(
      child: Container(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.7),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                        value: showProgress ? creationCurrent / creationTotal : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      showProgress
                          ? 'Creating PDF… $creationCurrent/$creationTotal'
                          : 'Creating PDF…',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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

/// Recent PDF tile with purple–bluish gradient (icon + card tint).
class _ImageToPdfRecentTile extends StatelessWidget {
  const _ImageToPdfRecentTile({
    required this.document,
    required this.theme,
    required this.onTap,
  });

  final PdfDocumentModel document;
  final ThemeData theme;
  final VoidCallback onTap;

  static String _relativeTime(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    final doc = document;
    final page = doc.lastOpenedPage ?? 1;
    final timeStr = _relativeTime(doc.lastOpenedAt);
    final subtitle = timeStr.isNotEmpty ? 'Page $page • $timeStr' : 'Page $page';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _kPurpleBlueGradient[0].withValues(alpha: 0.12),
                  _kPurpleBlueGradient[1].withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(
                color: _kPurpleBlueGradient[0].withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: _kPurpleBlueGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _kPurpleBlueGradient[0].withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.displayName,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StaggeredImageTile extends StatefulWidget {
  const _StaggeredImageTile({
    super.key,
    required this.imagePath,
    required this.index,
    required this.totalCount,
    required this.onRemove,
    required this.theme,
    this.thumbnailCache,
    required this.animateIn,
    required this.delaySeconds,
  });

  final String imagePath;
  final int index;
  final int totalCount;
  final VoidCallback onRemove;
  final ThemeData theme;
  final ImageThumbnailCache? thumbnailCache;
  final bool animateIn;
  final double delaySeconds;

  @override
  State<_StaggeredImageTile> createState() => _StaggeredImageTileState();
}

class _StaggeredImageTileState extends State<_StaggeredImageTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    if (widget.animateIn) {
      Future.delayed(
        Duration(milliseconds: (widget.delaySeconds * 1000).round()),
        () {
          if (mounted) _controller.forward();
        },
      );
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = _ImageTile(
      imagePath: widget.imagePath,
      index: widget.index,
      totalCount: widget.totalCount,
      onRemove: widget.onRemove,
      theme: widget.theme,
      thumbnailCache: widget.thumbnailCache,
    );
    if (!widget.animateIn) return child;
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: child),
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.imagePath,
    required this.index,
    required this.totalCount,
    required this.onRemove,
    required this.theme,
    this.thumbnailCache,
  });

  final String imagePath;
  final int index;
  final int totalCount;
  final VoidCallback onRemove;
  final ThemeData theme;
  final ImageThumbnailCache? thumbnailCache;

  Widget _buildLeading(ThemeData theme) {
    const size = 56.0;
    final placeholder = Container(
      width: size,
      height: size,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.8),
      child: Icon(Icons.photo_rounded, color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5), size: 28),
    );
    final file = File(imagePath);
    final errorWidget = Container(
      width: size,
      height: size,
      color: theme.colorScheme.errorContainer.withValues(alpha: 0.5),
      child: Icon(Icons.broken_image_rounded, color: theme.colorScheme.error),
    );
    if (thumbnailCache == null) {
      return Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => errorWidget,
      );
    }
    return FutureBuilder<List<int>?>(
      future: thumbnailCache!.getThumbnail(imagePath),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return placeholder;
        }
        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            Uint8List.fromList(bytes),
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Image.file(
              file,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => errorWidget,
            ),
          );
        }
        return Image.file(
          file,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => errorWidget,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    if (!file.existsSync()) return const SizedBox.shrink();
    return Semantics(
      label: 'Image ${index + 1} of $totalCount',
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildLeading(theme),
          ),
          title: Text(
            'Image ${index + 1}',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: 'Reorder list',
                child: ReorderableDragStartListener(
                  index: index,
                  child: Icon(Icons.drag_handle_rounded, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                label: 'Remove image ${index + 1}',
                child: IconButton(
                  icon: Icon(Icons.close_rounded, color: theme.colorScheme.error, size: 22),
                  onPressed: onRemove,
                  tooltip: 'Remove image ${index + 1}',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatePdfDialog extends StatefulWidget {
  const _CreatePdfDialog({
    required this.defaultFileName,
    required this.onConfirm,
    required this.onCancel,
  });

  final String defaultFileName;
  final void Function(String? fileName, ImageToPdfPageSize pageSize) onConfirm;
  final VoidCallback onCancel;

  @override
  State<_CreatePdfDialog> createState() => _CreatePdfDialogState();
}

class _CreatePdfDialogState extends State<_CreatePdfDialog> {
  late TextEditingController _nameController;
  late ImageToPdfPageSize _pageSize;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.defaultFileName);
    _pageSize = ImageToPdfPageSize.a4;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create PDF'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('File name (optional)'),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g. Report_Jan',
                border: OutlineInputBorder(),
                suffixText: '.pdf',
              ),
            ),
            const SizedBox(height: 16),
            const Text('Page size'),
            const SizedBox(height: 6),
            SegmentedButton<ImageToPdfPageSize>(
              segments: const [
                ButtonSegment(value: ImageToPdfPageSize.a4, label: Text('A4'), icon: Icon(Icons.description_outlined)),
                ButtonSegment(value: ImageToPdfPageSize.letter, label: Text('Letter'), icon: Icon(Icons.description_outlined)),
              ],
              selected: {_pageSize},
              onSelectionChanged: (s) => setState(() => _pageSize = s.first),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: widget.onCancel, child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final trimmed = _nameController.text.trim();
            widget.onConfirm(trimmed.isEmpty ? null : trimmed, _pageSize);
          },
          child: const Text('Create PDF'),
        ),
      ],
    );
  }
}

class _SuccessBottomSheet extends StatefulWidget {
  const _SuccessBottomSheet({
    required this.filePath,
    required this.pagesAdded,
    this.skippedNotFound = 0,
    required this.onOpenPdf,
    required this.onShare,
    required this.onDone,
  });

  final String filePath;
  final int pagesAdded;
  final int skippedNotFound;
  final VoidCallback onOpenPdf;
  final VoidCallback onShare;
  final VoidCallback onDone;

  @override
  State<_SuccessBottomSheet> createState() => _SuccessBottomSheetState();
}

class _SuccessBottomSheetState extends State<_SuccessBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: 0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: colorScheme.primary.withValues(alpha: 0.3), width: 1.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _scale,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: colorScheme.onPrimaryContainer,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'PDF created',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.skippedNotFound > 0
                    ? 'PDF created with ${widget.pagesAdded} page${widget.pagesAdded == 1 ? '' : 's'}. '
                        '${widget.skippedNotFound} image${widget.skippedNotFound == 1 ? '' : 's'} skipped (file not found).'
                    : 'Your PDF has been saved with ${widget.pagesAdded} page${widget.pagesAdded == 1 ? '' : 's'}. Open, share, or continue.',
                style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AppHaptics.lightImpact();
                        widget.onShare();
                      },
                      icon: const Icon(Icons.share_rounded, size: 20),
                      label: const Text('Share'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        AppHaptics.lightImpact();
                        widget.onDone();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.5)),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        AppHaptics.lightImpact();
                        widget.onOpenPdf();
                      },
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Open PDF'),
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
