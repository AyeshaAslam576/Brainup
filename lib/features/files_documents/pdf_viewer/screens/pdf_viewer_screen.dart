import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../viewmodels/pdf_viewer_viewmodel.dart';

/// PDF Viewer: app bar (file name, page indicator), bottom controls (zoom, jump to page),
/// double-tap zoom, last page persisted locally.
///
/// Performance: SfPdfViewer is keyed by file path so when the document changes the widget
/// is recreated and the previous viewer can be GC'd, avoiding holding two large PDFs in memory.
class PdfViewerScreen extends StatefulWidget {
  final File? file;
  final String? filePath;

  PdfViewerScreen({
    super.key,
    this.file,
    this.filePath,
  }) : assert(
          file != null || (filePath != null && filePath.isNotEmpty),
          'Provide either file or filePath',
        );

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> with WidgetsBindingObserver {
  late final PdfViewerController _pdfController;

  @override
  void initState() {
    super.initState();
    // Observe lifecycle so we can log and optionally release resources when app is backgrounded.
    WidgetsBinding.instance.addObserver(this);
    _pdfController = PdfViewerController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final viewModel = context.read<PdfViewerViewModel>();
      viewModel.attachController(_pdfController);
      if (widget.file != null) {
        viewModel.openFile(widget.file!);
      } else if (widget.filePath != null) {
        viewModel.openFilePath(widget.filePath!);
      }
    });
  }

  @override
  void dispose() {
    // Order matters: detach and clear state first so Syncfusion callbacks become no-ops,
    // then dispose the controller so we don't call into it after dispose.
    WidgetsBinding.instance.removeObserver(this);
    context.read<PdfViewerViewModel>().closeDocument();
    _pdfController.dispose();
    super.dispose();
    if (kDebugMode) debugPrint('[PdfViewer] screen disposed');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Log for debugging; on resume we rely on existing state — no re-open needed.
    if (kDebugMode) {
      debugPrint('[PdfViewer] lifecycle: $state');
    }
  }

  void _showJumpToPageDialog(BuildContext context, PdfViewerViewModel vm) {
    final controller = TextEditingController(text: '${vm.currentPage}');
    final theme = Theme.of(context);
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) {
            return CupertinoAlertDialog(
              title: const Text('Jump to page'),
              content: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CupertinoTextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      placeholder: 'Page (1–${vm.pageCount})',
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white12
                            : Colors.black12,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      onChanged: (_) => setState(() => error = null),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        error!,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                CupertinoDialogAction(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () {
                    final text = controller.text.trim();
                    final page = int.tryParse(text);
                    final count = vm.pageCount;
                    if (page == null || page < 1 || page > count) {
                      setState(() => error = 'Enter a page between 1 and $count');
                      return;
                    }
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
      // Proper dispose: avoid leaking the TextEditingController when dialog closes.
      controller.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Consumer<PdfViewerViewModel>(
          builder: (_, vm, __) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vm.currentDocument?.displayName ?? 'PDF Viewer',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17),
              ),
              if (vm.pageCount > 0)
                Text(
                  '${vm.currentPage} / ${vm.pageCount}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: theme.appBarTheme.foregroundColor?.withValues(alpha: 0.8) ??
                        (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
            ],
          ),
        ),
        titleSpacing: 0,
      ),
      body: Consumer<PdfViewerViewModel>(
        builder: (context, vm, _) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (vm.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      vm.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        vm.clearError();
                        if (widget.file != null) {
                          vm.openFile(widget.file!);
                        } else if (widget.filePath != null) {
                          vm.openFilePath(widget.filePath!);
                        }
                      },
                      child: const Text('Retry'),
                    ),
                  ],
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

          // Key by path so when document changes (e.g. open another file) Flutter recreates
          // the viewer; the old one can be GC'd and we don't hold two PDFs in memory.
          return Stack(
            children: [
              SfPdfViewer.file(
                file,
                key: ValueKey<String>(path),
                controller: _pdfController,
                scrollDirection: PdfScrollDirection.vertical,
                pageLayoutMode: PdfPageLayoutMode.continuous,
                initialPageNumber: vm.initialPageNumber,
                initialZoomLevel: 1.0,
                enableDoubleTapZooming: true,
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
              if (vm.pageCount > 0)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: Material(
                    elevation: 2,
                    borderRadius: BorderRadius.circular(12),
                    color: isDark
                        ? theme.colorScheme.surface
                        : theme.colorScheme.surface.withValues(alpha: 0.95),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.zoom_out),
                            onPressed: () => vm.zoomOut(),
                            tooltip: 'Zoom out',
                          ),
                          IconButton(
                            icon: const Icon(Icons.zoom_in),
                            onPressed: () => vm.zoomIn(),
                            tooltip: 'Zoom in',
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () => _showJumpToPageDialog(context, vm),
                            icon: const Icon(Icons.pageview, size: 20),
                            label: const Text('Jump to page'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
