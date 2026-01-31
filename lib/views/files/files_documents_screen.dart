import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/page_transitions.dart';
import '../../core/animations/haptic_feedback.dart';
import 'pdf_viewer_screen.dart';
import 'image_to_pdf_screen.dart';
import '../../features/background_remover/background_remover.dart';
import 'add_watermark_screen.dart';
import 'pdf_generator_screen.dart';
import 'pdf_to_text_screen.dart';
import 'qr_scanner_screen.dart';
import 'qr_generator_screen.dart';

class FilesDocumentsScreen extends StatefulWidget {
  const FilesDocumentsScreen({super.key});

  @override
  State<FilesDocumentsScreen> createState() => _FilesDocumentsScreenState();
}

class _FilesDocumentsScreenState extends State<FilesDocumentsScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _fadeAnimations;
  late List<Animation<double>> _scaleAnimations;
  
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  
  final List<FileTool> _allTools = [
    FileTool(
      icon: CupertinoIcons.doc_text_fill,
      name: 'PDF Viewer',
      subtitle: 'View and read PDFs',
      gradient: AppTheme.gradientBlue,
      screen: const PDFViewerScreen(),
      category: 'PDFs',
    ),
    FileTool(
      icon: CupertinoIcons.photo_fill,
      name: 'Image → PDF',
      subtitle: 'Convert images to PDF',
      gradient: AppTheme.gradientPink,
      screen: const ImageToPDFScreen(),
      category: 'Images',
    ),
    FileTool(
      icon: CupertinoIcons.scissors,
      name: 'Background Remover',
      subtitle: 'Remove image backgrounds',
      gradient: AppTheme.gradientPurple,
      screen: const BackgroundRemoverHomeScreen(),
      category: 'Images',
    ),
    FileTool(
      icon: CupertinoIcons.paintbrush_fill,
      name: 'Add Watermark',
      subtitle: 'Add watermark to documents',
      gradient: AppTheme.gradientBlue,
      screen: const AddWatermarkScreen(),
      category: 'PDFs',
    ),
    FileTool(
      icon: CupertinoIcons.doc_on_doc_fill,
      name: 'PDF Generator',
      subtitle: 'Create PDFs from text',
      gradient: AppTheme.gradientPurple,
      screen: const PDFGeneratorScreen(),
      category: 'PDFs',
    ),
    FileTool(
      icon: CupertinoIcons.textformat,
      name: 'PDF → Text',
      subtitle: 'Extract text from PDFs',
      gradient: AppTheme.gradientPink,
      screen: const PDFToTextScreen(),
      category: 'PDFs',
    ),
    FileTool(
      icon: CupertinoIcons.qrcode_viewfinder,
      name: 'QR Scanner',
      subtitle: 'Scan QR codes',
      gradient: AppTheme.gradientBlue,
      screen: const QRScannerScreen(),
      category: 'Scans',
    ),
    FileTool(
      icon: CupertinoIcons.qrcode,
      name: 'QR Generator',
      subtitle: 'Generate QR codes',
      gradient: AppTheme.gradientPurple,
      screen: const QRGeneratorScreen(),
      category: 'Scans',
    ),
  ];

  List<FileTool> get _filteredTools {
    if (_selectedFilter == 'All') {
      return _allTools;
    }
    return _allTools.where((tool) => tool.category == _selectedFilter).toList();
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    // Listen to search text changes
    _searchController.addListener(() {
      setState(() {});
    });

    // Create staggered animations for cards
    _fadeAnimations = List.generate(
      _allTools.length,
      (index) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.05, // 50ms delay between cards
            0.3 + index * 0.08,
            curve: Curves.easeOut,
          ),
        ),
      ),
    );

    _scaleAnimations = List.generate(
      _allTools.length,
      (index) => Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.05,
            0.3 + index * 0.08,
            curve: Curves.easeOutBack,
          ),
        ),
      ),
    );

    // Start animations after frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
      // Restart animations for filtered results
      _controller.reset();
      _controller.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredTools = _filteredTools;
    
    return Scaffold(
      resizeToAvoidBottomInset: false,
      floatingActionButton: null,
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 2,
        onTap: (index) {
          AppBottomNavigation.navigateToIndex(context, index);
        },
      ),
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Top search bar
              _buildSearchBar(),
              
              // Filter chips
              _buildFilterChips(),
              
              // Main content: Grid of cards
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final spacing = 16.0;
                      final availableWidth = constraints.maxWidth - (spacing * (crossAxisCount - 1));
                      final itemWidth = availableWidth / crossAxisCount;
                      final aspectRatio = itemWidth / (itemWidth * 1.1); // Height is 10% more than width
                      
                      return GridView.builder(
                        padding: const EdgeInsets.only(top: 20, bottom: 20),
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: spacing,
                          childAspectRatio: aspectRatio,
                        ),
                        itemCount: filteredTools.length,
                        itemBuilder: (context, index) {
                          final tool = filteredTools[index];
                          final originalIndex = _allTools.indexOf(tool);
                          return _buildAnimatedCard(
                            index: originalIndex,
                            tool: tool,
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: GlassmorphismCard(
        padding: EdgeInsets.zero,
        child: CupertinoTextField(
          controller: _searchController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          placeholder: 'Search files and tools...',
          placeholderStyle: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            fontSize: 15,
          ),
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
            fontSize: 15,
          ),
          decoration: const BoxDecoration(),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Icon(
              CupertinoIcons.search,
              color: AppTheme.lightTextSecondary,
              size: 20,
            ),
          ),
          suffix: _searchController.text.isNotEmpty
              ? CupertinoButton(
                  padding: const EdgeInsets.only(right: 12),
                  minimumSize: Size.zero,
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                    });
                  },
                  child: Icon(
                    CupertinoIcons.clear_circled_solid,
                    color: AppTheme.lightTextSecondary,
                    size: 20,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = ['All', 'PDFs', 'Images', 'Scans'];
    
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;
          
          return Padding(
            padding: EdgeInsets.only(right: index < filters.length - 1 ? 12 : 0),
            child: GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onTap: () => _onFilterChanged(filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          colors: AppTheme.gradientBlue,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected
                      ? null
                      : Colors.white.withValues(alpha: 
                          Theme.of(context).brightness == Brightness.dark ? 0.1 : 0.3,
                        ),
                  borderRadius: BorderRadius.circular(22),
                  border: isSelected
                      ? null
                      : Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnimatedCard({
    required int index,
    required FileTool tool,
  }) {
    return FadeTransition(
      opacity: _fadeAnimations[index],
      child: ScaleTransition(
        scale: _scaleAnimations[index],
        child: _FileToolCard(
          tool: tool,
          onTap: () {
            AppHaptics.mediumImpact();
            // Hero animation for PDF Viewer
            if (tool.name == 'PDF Viewer') {
              Navigator.of(context).push(
                CupertinoPageRoute(
                  builder: (context) => Hero(
                    tag: 'pdf_viewer',
                    child: tool.screen,
                  ),
                ),
              );
            } else {
              context.pushWithTransition(tool.screen);
            }
          },
        ),
      ),
    );
  }
}

class _FileToolCard extends StatefulWidget {
  final FileTool tool;
  final VoidCallback onTap;

  const _FileToolCard({
    required this.tool,
    required this.onTap,
  });

  @override
  State<_FileToolCard> createState() => _FileToolCardState();
}

class _FileToolCardState extends State<_FileToolCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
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
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onTap();
        });
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final iconSize = (constraints.maxWidth * 0.4).clamp(44.0, 64.0);
            final iconInnerSize = (iconSize * 0.5).clamp(22.0, 32.0);
            
            return GlassmorphismCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon container with gradient
                  Container(
                    width: iconSize,
                    height: iconSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: widget.tool.gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(iconSize * 0.28),
                      boxShadow: [
                        BoxShadow(
                          color: widget.tool.gradient[0].withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.tool.icon,
                      color: Colors.white,
                      size: iconInnerSize,
                    ),
                  ),
              
              const SizedBox(height: 10),
              
              // Tool name
              Flexible(
                child: Text(
                  widget.tool.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              
                  if (widget.tool.subtitle != null) ...[
                    const SizedBox(height: 3),
                    // Subtitle
                    Flexible(
                      child: Text(
                        widget.tool.subtitle!,
                        style: TextStyle(
                          fontSize: 10,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class FileTool {
  final IconData icon;
  final String name;
  final String? subtitle;
  final List<Color> gradient;
  final Widget screen;
  final String category;

  FileTool({
    required this.icon,
    required this.name,
    this.subtitle,
    required this.gradient,
    required this.screen,
    required this.category,
  });
}

