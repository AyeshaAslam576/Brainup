import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/widgets/animated_progress_ring.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../core/animations/page_transitions.dart';
import '../../core/animations/haptic_feedback.dart';
import '../ai_tools/ai_productivity_tools_screen.dart';
import '../files/files_documents_screen.dart';
import '../tasks/task_manager_screen.dart';
import '../timetable/timetable_setup_screen.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _progressController;
  late List<Animation<double>> _cardAnimations;
  int _selectedNavIndex = 0;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    
    // Main animation controller for staggered cards
    _mainController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Progress ring animation
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Staggered card animations
    _cardAnimations = List.generate(
      6, // Overview card + 4 feature cards + quick actions
      (index) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _mainController,
          curve: Interval(
            index * 0.1,
            0.5 + index * 0.1,
            curve: Curves.easeOut,
          ),
        ),
      ),
    );

    // Delay animations slightly to ensure layout is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isReady = true;
        });
        // Add a small delay before starting animations
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            _mainController.forward();
            _progressController.forward();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _mainController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show loading state until ready
    if (!_isReady) {
      return Scaffold(
        resizeToAvoidBottomInset: false,
        floatingActionButton: null,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE8F4FD),
                Color(0xFFF0F9FF),
                Color(0xFFFFF5F5),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          child: const Center(
            child: CupertinoActivityIndicator(),
          ),
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      floatingActionButton: null,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE8F4FD),
              Color(0xFFF0F9FF),
              Color(0xFFFFF5F5),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Section: Gradient header with greeting and avatar
              _buildTopSection(),
              
              // Main Content: Scrollable
              Expanded(
                child: CupertinoScrollbar(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        
                        // Today Overview Card
                        _buildAnimatedCard(
                          index: 0,
                          child: _buildTodayOverviewCard(),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Quick Actions
                        _buildAnimatedCard(
                          index: 1,
                          child: _buildQuickActions(),
                        ),
                        
                        const SizedBox(height: 24),
                        
                        // Feature Cards Grid (2x2)
                        _buildFeatureCardsGrid(),
                        
                        const SizedBox(height: 100), // Space for bottom nav
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      
      // Floating pill-style bottom navigation
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildTopSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF007AFF),
            Color(0xFF5856D6),
            Color(0xFFAF52DE),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Greeting text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good Morning, Student 👋',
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
              ],
            ),
          ),
          
          // Circular profile avatar
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              // Profile tap - to be implemented later
            },
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.person_fill,
                color: Color(0xFF007AFF),
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayOverviewCard() {
    return GlassmorphismCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              // Circular progress ring
              SizedBox(
                width: 100,
                height: 100,
                child: _buildProgressRing(),
              ),
              
              const SizedBox(width: 20),
              
              // Tasks and lecture info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tasks Due Today',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '3 of 5 completed',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[900],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.clock,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Next: Math Lecture',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '10:00 AM - 11:30 AM',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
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

  Widget _buildProgressRing() {
    final progress = 0.6; // 60% completion
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedProgressRing(
          progress: progress,
          size: 100,
          strokeWidth: 8,
          gradientColors: const [
            Color(0xFF007AFF),
            Color(0xFF5856D6),
            Color(0xFFAF52DE),
          ],
        ),
        Text(
          '${(progress * 100).toInt()}%',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF007AFF),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'icon': CupertinoIcons.text_bubble, 'label': 'Summarize'},
      {'icon': CupertinoIcons.doc_text, 'label': 'Scan to PDF'},
      {'icon': CupertinoIcons.timer, 'label': 'Study Timer'},
      {'icon': CupertinoIcons.add_circled, 'label': 'Add Task'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[900],
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            actions.length,
            (index) => Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index < actions.length - 1 ? 8 : 0,
                ),
                child: _buildQuickActionButton(
                  icon: actions[index]['icon'] as IconData,
                  label: actions[index]['label'] as String,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
  }) {
    return _AnimatedActionButton(
      onTap: () {
        // Action button tapped: $label
      },
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF667EEA),
                  Color(0xFF764BA2),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667EEA).withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCardsGrid() {
    final features = [
      {
        'icon': CupertinoIcons.sparkles,
        'title': 'AI Productivity Tools',
        'gradient': [Color(0xFFF093FB), Color(0xFFF5576C)],
      },
      {
        'icon': CupertinoIcons.folder_fill,
        'title': 'Files & Documents',
        'gradient': [Color(0xFF4FACFE), Color(0xFF00F2FE)],
      },
      {
        'icon': CupertinoIcons.checkmark_circle_fill,
        'title': 'Task Manager',
        'gradient': [Color(0xFF667EEA), Color(0xFF764BA2)],
      },
      {
        'icon': CupertinoIcons.calendar,
        'title': 'Timetable & Notifications',
        'gradient': [Color(0xFFF093FB), Color(0xFFF5576C)],
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Features',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.grey[900],
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildAnimatedCard(
                    index: 2,
                    child: _buildFeatureCard(features[0]),
                  ),
                  const SizedBox(height: 16),
                  _buildAnimatedCard(
                    index: 4,
                    child: _buildFeatureCard(features[2]),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  _buildAnimatedCard(
                    index: 3,
                    child: _buildFeatureCard(features[1]),
                  ),
                  const SizedBox(height: 16),
                  _buildAnimatedCard(
                    index: 5,
                    child: _buildFeatureCard(features[3]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureCard(Map<String, dynamic> feature) {
    return _AnimatedActionButton(
      onTap: () {
        AppHaptics.mediumImpact();
        // Navigate to respective screens with custom transitions
        if (feature['title'] == 'AI Productivity Tools') {
          context.pushWithTransition(
            const AIProductivityToolsScreen(),
          );
        } else if (feature['title'] == 'Files & Documents') {
          context.pushWithTransition(
            const FilesDocumentsScreen(),
          );
        } else if (feature['title'] == 'Task Manager') {
          context.pushWithTransition(
            const TaskManagerScreen(),
          );
        } else if (feature['title'] == 'Timetable & Notifications') {
          context.pushWithTransition(
            const TimetableSetupScreen(),
          );
        } else {
          // Feature tapped: ${feature['title']}
        }
      },
      child: GlassmorphismCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: feature['gradient'] as List<Color>,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: (feature['gradient'] as List<Color>)[0]
                        .withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                feature['icon'] as IconData,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              feature['title'] as String,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[900],
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedCard({
    required int index,
    required Widget child,
  }) {
    if (index >= _cardAnimations.length) {
      return child;
    }

    return FadeTransition(
      opacity: _cardAnimations[index],
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(_cardAnimations[index]),
        child: child,
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return AppBottomNavigation(
      currentIndex: _selectedNavIndex,
      onTap: (index) {
        _navigateToIndex(index);
      },
    );
  }

  void _navigateToIndex(int index) {
    if (_selectedNavIndex == index) return; // Already on this screen
    
    setState(() {
      _selectedNavIndex = index;
    });
    
    AppBottomNavigation.navigateToIndex(context, index);
  }
}

class _AnimatedActionButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _AnimatedActionButton({
    required this.child,
    required this.onTap,
  });

  @override
  State<_AnimatedActionButton> createState() => _AnimatedActionButtonState();
}

class _AnimatedActionButtonState extends State<_AnimatedActionButton>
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
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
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
      onTapDown: (_) {
        AppHaptics.lightImpact();
        _controller.forward();
      },
      onTapUp: (_) {
        _controller.reverse();
        // Schedule callback after frame to avoid mouse tracker issues
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onTap();
        });
      },
      onTapCancel: () {
        _controller.reverse();
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}
