import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../../core/animations/haptic_feedback.dart';
import '../data/recent_pdf_repository.dart';
import '../viewmodel/pdf_reader_viewmodel.dart';
import 'widgets/pdf_app_bar.dart';
import 'widgets/pdf_bottom_sheet.dart';
import 'widgets/pdf_search_bar.dart';
import 'widgets/pdf_skeleton_loader.dart';

/// PDF Reader with book-like interaction:
/// - Pinch and double-tap to zoom only (no zoom buttons).
/// - Single tap toggles reader UI (app bar + bottom info).
/// - UI auto-hides after 3 seconds of inactivity.
/// - Smooth fade + slide animations.
class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({
    super.key,
    this.file,
    this.filePath,
  });

  final File? file;
  final String? filePath;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen>
    with WidgetsBindingObserver {
  late final PdfViewerController _pdfController;
  bool _uiVisible = true;
  Timer? _hideTimer;
  static const Duration _autoHideDuration = Duration(seconds: 3);
  static const Duration _animationDuration = Duration(milliseconds: 250);

  /// Stored so we can call closeDocument() in dispose() without using context.
  PdfReaderViewModel? _viewModel;

  // Search
  bool _searchVisible = false;
  late final TextEditingController _searchQueryController;
  late final FocusNode _searchFocusNode;
  PdfTextSearchResult? _searchResult;
  VoidCallback? _searchResultListener;

  void _toggleUi() {
    AppHaptics.selection();
    setState(() {
      _uiVisible = !_uiVisible;
      if (_uiVisible) {
        _scheduleAutoHide();
      } else {
        _hideTimer?.cancel();
        _hideTimer = null;
      }
    });
  }

  /// Schedules UI auto-hide. Must not be called from initState (uses MediaQuery).
  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    final disableAnimations = mounted
        ? MediaQuery.disableAnimationsOf(context)
        : false;
    final duration = disableAnimations ? Duration.zero : _autoHideDuration;
    _hideTimer = Timer(duration, () {
      if (mounted) {
        setState(() {
          _uiVisible = false;
          _hideTimer = null;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pdfController = PdfViewerController();
    _searchQueryController = TextEditingController();
    _searchFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final viewModel = context.read<PdfReaderViewModel>();
      _viewModel = viewModel;
      viewModel.attachController(_pdfController);
      if (widget.file != null) {
        viewModel.openFile(widget.file!);
      } else if (widget.filePath != null) {
        viewModel.openFilePath(widget.filePath!);
      }
      _scheduleAutoHide();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    if (_searchResult != null && _searchResultListener != null) {
      _searchResult!.removeListener(_searchResultListener!);
    }
    _searchResult?.clear();
    _searchQueryController.dispose();
    _searchFocusNode.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _viewModel?.closeDocument();
    _pdfController.dispose();
    super.dispose();
    if (kDebugMode) debugPrint('[PdfReader] screen disposed');
  }

  void _openSearch() {
    AppHaptics.lightImpact();
    setState(() {
      _searchVisible = true;
      _searchQueryController.clear();
      _searchResult?.clear();
      _searchResult = null;
      _searchResultListener = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _closeSearch() {
    AppHaptics.lightImpact();
    if (_searchResult != null && _searchResultListener != null) {
      _searchResult!.removeListener(_searchResultListener!);
    }
    _searchResult?.clear();
    setState(() {
      _searchVisible = false;
      _searchResult = null;
      _searchResultListener = null;
    });
    FocusScope.of(context).unfocus();
  }

  void _runSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    if (_searchResult != null && _searchResultListener != null) {
      _searchResult!.removeListener(_searchResultListener!);
    }
    _searchResult?.clear();
    final result = _pdfController.searchText(q);
    _searchResult = result;
    void listener() {
      if (mounted) setState(() {});
    }
    _searchResultListener = listener;
    result.addListener(listener);
    setState(() {});
  }

  void _searchNext() {
    AppHaptics.selection();
    final r = _searchResult;
    if (r == null || !r.hasResult) return;
    final total = r.totalInstanceCount;
    final current = r.currentInstanceIndex;
    if (total > 0 && current >= total && r.isSearchCompleted) {
      r.nextInstance();
    } else {
      r.nextInstance();
    }
  }

  void _searchPrevious() {
    AppHaptics.selection();
    _searchResult?.previousInstance();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (kDebugMode) debugPrint('[PdfReader] lifecycle: $state');
  }

  void _showJumpToPageDialog(BuildContext context, PdfReaderViewModel vm) {
    final count = vm.pageCount;
    if (count <= 0) return;
    final controller = TextEditingController(text: '${vm.currentPage}');
    final theme = Theme.of(context);

    void applyPage(int page) {
      final clamped = page.clamp(1, count);
      controller.text = '$clamped';
      vm.jumpToPage(clamped);
    }

    showDialog<void>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              backgroundColor: theme.colorScheme.surface,
              title: Text(
                'Jump to page',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton.filled(
                        onPressed: () {
                          final p = int.tryParse(controller.text) ?? vm.currentPage;
                          applyPage(p - 1);
                          setState(() => error = null);
                          AppHaptics.selection();
                        },
                        icon: const Icon(Icons.remove_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '1–$count',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: theme.colorScheme.surfaceContainerHighest,
                            errorText: error,
                            errorStyle: TextStyle(
                              color: theme.colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          onChanged: (_) => setState(() => error = null),
                          onSubmitted: (v) {
                            final page = int.tryParse(v.trim());
                            if (page == null || page < 1 || page > count) {
                              setState(() =>
                                  error = 'Enter a page between 1 and $count');
                              return;
                            }
                            applyPage(page);
                            Navigator.of(ctx).pop();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        onPressed: () {
                          final p = int.tryParse(controller.text) ?? vm.currentPage;
                          applyPage(p + 1);
                          setState(() => error = null);
                          AppHaptics.selection();
                        },
                        icon: const Icon(Icons.add_rounded),
                        style: IconButton.styleFrom(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                ),
                FilledButton(
                  onPressed: () {
                    final text = controller.text.trim();
                    final page = int.tryParse(text);
                    if (page == null || page < 1 || page > count) {
                      setState(() => error = 'Enter a page between 1 and $count');
                      return;
                    }
                    AppHaptics.lightImpact();
                    Navigator.of(ctx).pop();
                    vm.jumpToPage(page);
                  },
                  child: const Text('Go'),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      controller.dispose();
    });
  }

  void _handleShare(BuildContext context, String? filePath) {
    if (filePath == null || filePath.isEmpty) return;
    AppHaptics.lightImpact();
    Clipboard.setData(ClipboardData(text: filePath));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'File path copied',
            style: TextStyle(color: Theme.of(context).colorScheme.onInverseSurface),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.inverseSurface,
        ),
      );
    }
  }

  void _handleRemoveFromRecents(BuildContext context, String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    AppHaptics.lightImpact();
    await context.read<RecentPdfRepository>().removeFromRecents(filePath);
    if (context.mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        top: true,
        bottom: true,
        left: true,
        right: true,
        child: Consumer<PdfReaderViewModel>(
          builder: (context, vm, _) {
            if (vm.isLoading) {
              final loadingName = widget.filePath != null
                  ? widget.filePath!.split(RegExp(r'[/\\]')).last
                  : widget.file?.path.split(RegExp(r'[/\\]')).last;
              return PdfSkeletonLoader(
                fileName: loadingName,
              );
            }
            if (vm.error != null) {
              return Semantics(
                label: 'Error loading PDF. ${vm.error}',
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer
                                .withValues(alpha: 0.4),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 48,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          vm.error!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Check the file and try again, or open another file.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () {
                                AppHaptics.lightImpact();
                                Navigator.of(context).maybePop();
                              },
                              icon: const Icon(Icons.folder_open_rounded, size: 20),
                              label: const Text('Open another file'),
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                foregroundColor: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: () {
                                AppHaptics.lightImpact();
                                vm.clearError();
                                if (widget.file != null) {
                                  vm.openFile(widget.file!);
                                } else if (widget.filePath != null) {
                                  vm.openFilePath(widget.filePath!);
                                }
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 20),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
          final path = vm.currentDocument?.filePath;
          if (path == null || path.isEmpty) {
            return const Center(child: Text('No document loaded'));
          }
          final file = File(path);
          if (!file.existsSync()) {
            return const Center(child: Text('File not found'));
          }

          final disableAnimations = MediaQuery.disableAnimationsOf(context);
          final animDuration = disableAnimations ? Duration.zero : _animationDuration;

          return Semantics(
            label: 'PDF Reader. Page ${vm.currentPage} of ${vm.pageCount}.',
            child: Stack(
              children: [
                // Full-screen PDF: pinch and double-tap zoom only (no tap here — SfPdfViewer can consume it)
                Positioned.fill(
                  child: SfPdfViewer.file(
                    file,
                    key: ValueKey<String>(path),
                    controller: _pdfController,
                    scrollDirection: PdfScrollDirection.vertical,
                    pageLayoutMode: PdfPageLayoutMode.continuous,
                    initialPageNumber: vm.initialPageNumber,
                    initialZoomLevel: 1.0,
                    enableDoubleTapZooming: true,
                    currentSearchTextHighlightColor: theme.colorScheme.primary.withValues(alpha: 0.5),
                    otherSearchTextHighlightColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                    onDocumentLoaded: (details) {
                      if (!context.mounted) return;
                      vm.onDocumentLoaded(details.document.pages.count);
                    },
                    onPageChanged: (details) {
                      if (!context.mounted) return;
                      vm.onPageChanged(details.newPageNumber);
                    },
                    onDocumentLoadFailed: (details) {
                      if (!context.mounted) return;
                      vm.setError(details.description);
                    },
                    onZoomLevelChanged: (details) {
                      if (!context.mounted) return;
                      vm.onZoomLevelChanged(details.newZoomLevel);
                    },
                  ),
                ),
                // Reading progress bar (thin bar at top, below status bar, when UI visible)
                if (vm.pageCount > 0 && _uiVisible)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: SafeArea(
                      top: true,
                      bottom: false,
                      left: false,
                      right: false,
                      child: IgnorePointer(
                        child: SizedBox(
                          height: 3,
                          child: LinearProgressIndicator(
                            value: (vm.currentPage.clamp(1, vm.pageCount) /
                                vm.pageCount),
                            minHeight: 3,
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                // Tap-catcher: when UI is hidden, this receives tap to show UI again (above PDF, below overlays)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: _uiVisible,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _toggleUi,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                // Top overlay: app bar with fade + slide (below search bar in stack)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: IgnorePointer(
                    ignoring: !_uiVisible,
                    child: AnimatedSlide(
                      duration: animDuration,
                      curve: Curves.easeInOutCubic,
                      offset: _uiVisible ? Offset.zero : const Offset(0, -1),
                      child: AnimatedOpacity(
                        duration: animDuration,
                        curve: Curves.easeInOutCubic,
                        opacity: _uiVisible ? 1.0 : 0.0,
                        child: PdfAppBar(
                          title: vm.currentDocument?.displayName ?? 'PDF Reader',
                          currentPage: vm.currentPage,
                          pageCount: vm.pageCount,
                          onBack: () {
                            AppHaptics.lightImpact();
                            Navigator.of(context).maybePop();
                          },
                          onSearch: _openSearch,
                          onTap: _toggleUi,
                          onPageIndicatorTap: () {
                            AppHaptics.lightImpact();
                            _showJumpToPageDialog(context, vm);
                            _scheduleAutoHide();
                          },
                          onShare: () => _handleShare(context, path),
                          onRemoveFromRecents: () =>
                              _handleRemoveFromRecents(context, path),
                          showRemoveFromRecents: true,
                        ),
                      ),
                    ),
                  ),
                ),
                // Search bar: slides from top, minimal, dismissible (on top of app bar)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: IgnorePointer(
                    ignoring: !_searchVisible,
                    child: AnimatedSlide(
                      duration: animDuration,
                      curve: Curves.easeInOutCubic,
                      offset: _searchVisible ? Offset.zero : const Offset(0, -1),
                      child: AnimatedOpacity(
                        duration: animDuration,
                        curve: Curves.easeInOutCubic,
                        opacity: _searchVisible ? 1.0 : 0.0,
                        child: PdfSearchBar(
                          queryController: _searchQueryController,
                          focusNode: _searchFocusNode,
                          hintText: 'Search in PDF',
                          onSearch: _runSearch,
                          onDismiss: _closeSearch,
                          onClear: () => _runSearch(''),
                          resultLabel: _searchResult == null
                              ? null
                              : _searchResult!.hasResult
                                  ? '${_searchResult!.currentInstanceIndex} of ${_searchResult!.totalInstanceCount}'
                                  : (_searchResult!.isSearchCompleted ? 'No results' : 'Searching…'),
                          hasResult: _searchResult?.hasResult ?? false,
                          canGoPrevious: (_searchResult?.hasResult ?? false) &&
                              (_searchResult!.currentInstanceIndex > 1),
                          canGoNext: (_searchResult?.hasResult ?? false) &&
                              (_searchResult!.currentInstanceIndex < _searchResult!.totalInstanceCount ||
                                  !_searchResult!.isSearchCompleted),
                          onPrevious: _searchPrevious,
                          onNext: _searchNext,
                        ),
                      ),
                    ),
                  ),
                ),
                // Bottom overlay: info bar with fade + slide
                if (vm.pageCount > 0)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 24,
                    child: IgnorePointer(
                      ignoring: !_uiVisible,
                      child: AnimatedSlide(
                        duration: animDuration,
                        curve: Curves.easeInOutCubic,
                        offset: _uiVisible ? Offset.zero : const Offset(0, 1),
                        child: AnimatedOpacity(
                          duration: animDuration,
                          curve: Curves.easeInOutCubic,
                          opacity: _uiVisible ? 1.0 : 0.0,
                          child: PdfBottomSheet(
                            currentPage: vm.currentPage,
                            pageCount: vm.pageCount,
                            onJumpToPage: () {
                              AppHaptics.lightImpact();
                              _showJumpToPageDialog(context, vm);
                              _scheduleAutoHide();
                            },
                            onTapBar: _toggleUi,
                          ),
                        ),
                      ),
                    ),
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
