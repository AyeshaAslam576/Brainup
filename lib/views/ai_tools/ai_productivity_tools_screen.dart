import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/page_transitions.dart';
import '../../core/animations/haptic_feedback.dart';
import 'text_summarizer_screen.dart';
import 'grammar_checker_screen.dart';
import 'text_to_speech_screen.dart';
import 'ai_chatbot_screen.dart';

class AIProductivityToolsScreen extends StatefulWidget {
  const AIProductivityToolsScreen({super.key});

  @override
  State<AIProductivityToolsScreen> createState() =>
      _AIProductivityToolsScreenState();
}

class _AIProductivityToolsScreenState extends State<AIProductivityToolsScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _fadeAnimations;
  late List<Animation<Offset>> _slideAnimations;

  final List<AITool> _tools = [
    AITool(
      icon: CupertinoIcons.text_bubble,
      name: 'Text Summarizer',
      description: 'Summarize long texts instantly',
      gradient: AppTheme.gradientPurple,
      screen: const TextSummarizerScreen(),
    ),
    AITool(
      icon: CupertinoIcons.checkmark_seal,
      name: 'Grammar Checker',
      description: 'Fix grammar and spelling errors',
      gradient: AppTheme.gradientPink,
      screen: const GrammarCheckerScreen(),
    ),
    AITool(
      icon: CupertinoIcons.speaker_2,
      name: 'Text-to-Speech',
      description: 'Convert text to natural speech',
      gradient: AppTheme.gradientBlue,
      screen: const TextToSpeechScreen(),
    ),
    AITool(
      icon: CupertinoIcons.chat_bubble_2,
      name: 'AI Chatbot',
      description: 'Get instant answers and help',
      gradient: AppTheme.gradientPurple,
      screen: const AIChatbotScreen(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Create staggered animations for each card
    _fadeAnimations = List.generate(
      _tools.length,
      (index) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.08, // 80ms delay between cards
            0.4 + index * 0.1,
            curve: Curves.easeOut,
          ),
        ),
      ),
    );

    _slideAnimations = List.generate(
      _tools.length,
      (index) => Tween<Offset>(
        begin: const Offset(0, 0.3),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.08,
            0.4 + index * 0.1,
            curve: Curves.easeOut,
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      floatingActionButton: null,
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 3,
        onTap: (index) {
          AppBottomNavigation.navigateToIndex(context, index);
        },
      ),
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Top floating header
              _buildHeader(),
              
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
                      final aspectRatio = itemWidth / (itemWidth * 1.15); // Height is 15% more than width
                      
                      return GridView.builder(
                        padding: const EdgeInsets.only(top: 20, bottom: 20),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: spacing,
                          childAspectRatio: aspectRatio,
                        ),
                        itemCount: _tools.length,
                        itemBuilder: (context, index) {
                          return _buildAnimatedCard(
                            index: index,
                            tool: _tools[index],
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

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkGradientPrimary
              : AppTheme.lightGradientPrimary,
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.getSoftShadow(
          Theme.of(context).brightness == Brightness.dark,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  CupertinoIcons.sparkles,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Productivity Tools',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Smart help for your studies',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedCard({
    required int index,
    required AITool tool,
  }) {
    return FadeTransition(
      opacity: _fadeAnimations[index],
      child: SlideTransition(
        position: _slideAnimations[index],
        child: _ToolCard(
          tool: tool,
          onTap: () {
            AppHaptics.mediumImpact();
            context.pushWithTransition(tool.screen);
          },
        ),
      ),
    );
  }
}

class _ToolCard extends StatefulWidget {
  final AITool tool;
  final VoidCallback onTap;

  const _ToolCard({
    required this.tool,
    required this.onTap,
  });

  @override
  State<_ToolCard> createState() => _ToolCardState();
}

class _ToolCardState extends State<_ToolCard>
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
            final iconSize = (constraints.maxWidth * 0.4).clamp(48.0, 72.0);
            final iconInnerSize = (iconSize * 0.5).clamp(24.0, 36.0);
            
            return GlassmorphismCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Rounded icon container with gradient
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
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      widget.tool.icon,
                      color: Colors.white,
                      size: iconInnerSize,
                    ),
                  ),
              
              const SizedBox(height: 12),
              
              // Tool name
              Flexible(
                child: Text(
                  widget.tool.name,
                  style: TextStyle(
                    fontSize: 15,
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
              
              const SizedBox(height: 4),
              
                  // Helper text
                  Flexible(
                    child: Text(
                      widget.tool.description,
                      style: TextStyle(
                        fontSize: 11,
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
              ),
            );
          },
        ),
      ),
    );
  }
}

class AITool {
  final IconData icon;
  final String name;
  final String description;
  final List<Color> gradient;
  final Widget screen;

  AITool({
    required this.icon,
    required this.name,
    required this.description,
    required this.gradient,
    required this.screen,
  });
}

