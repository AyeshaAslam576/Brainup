import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/widgets/today_focus_card.dart'; // Used in Week view
import '../../core/widgets/today_timeline_view.dart'; // Used in Today view
import '../../core/widgets/gesture_lecture_card.dart'; // Gesture-enabled lecture cards
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../data/models/lecture.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../viewmodels/timetable_instance_viewmodel.dart';
import 'add_edit_lecture_bottom_sheet.dart';
import 'timetable_upload_screen.dart';
import 'timetable_management_screen.dart';

class TimetableSetupScreen extends StatefulWidget {
  const TimetableSetupScreen({super.key});

  @override
  State<TimetableSetupScreen> createState() => _TimetableSetupScreenState();
}

class _TimetableSetupScreenState extends State<TimetableSetupScreen> {
  int _selectedView = 0; // 0 = Today, 1 = Week (default to Today)

  @override
  void initState() {
    super.initState();
    // Load data when screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableViewModel>().loadData();
      context.read<TimetableInstanceViewModel>().loadTimetables();
    });
  }

  Future<void> _showAddLectureSheet() async {
    AppHaptics.lightImpact();
    final viewModel = context.read<TimetableViewModel>();
    final result = await showCupertinoModalPopup<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => AddEditLectureBottomSheet(viewModel: viewModel),
    );

    if (result == true && mounted) {
      // Lecture was saved, data will update reactively
      AppHaptics.selection();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Premium Header with Gradient
              _buildPremiumHeader(),

              // Floating Transparent Segmented Control
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CupertinoSegmentedControl<int>(
                    padding: const EdgeInsets.all(2),
                    children: {
                      0: _buildSegmentButton('Today', _selectedView == 0),
                      1: _buildSegmentButton('Week', _selectedView == 1),
                    },
                    groupValue: _selectedView,
                    selectedColor: AppTheme.gradientBlue[0],
                    unselectedColor: Colors.transparent,
                    borderColor: Colors.transparent,
                    pressedColor:
                        Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.white.withValues(alpha: 0.3),
                    onValueChanged: (value) {
                      setState(() {
                        _selectedView = value;
                      });
                      AppHaptics.mediumImpact();
                    },
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Content View (Today or Week)
              Expanded(
                child: Consumer<TimetableViewModel>(
                  builder: (context, viewModel, _) {
                    if (viewModel.isLoading) {
                      return const Center(child: CupertinoActivityIndicator());
                    }

                    if (viewModel.lectures.isEmpty) {
                      return _buildEmptyState();
                    }

                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: Offset(
                                    _selectedView == 0 ? -0.1 : 0.1,
                                    0,
                                  ),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeInOutCubic,
                                  ),
                                ),
                            child: child,
                          ),
                        );
                      },
                      child: _selectedView == 0
                          ? _buildTodayView(viewModel)
                          : _buildWeekView(viewModel),
                    );
                  },
                ),
              ),

              // When timetable already exists, allow user to re-scan / update it
              _buildUpdateTimetableButton(),
            ],
          ),
        ),
      ),
    );
  }

  /// Bottom action buttons with clear hierarchy
  Widget _buildUpdateTimetableButton() {
    return Consumer2<TimetableViewModel, TimetableInstanceViewModel>(
      builder: (context, viewModel, instanceViewModel, _) {
        if (viewModel.lectures.isEmpty) {
          // When there is no timetable yet, the empty state already shows Scan / Upload
          return const SizedBox.shrink();
        }

        final hasMultipleTimetables =
            instanceViewModel.allTimetables.length > 1;

        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.black
                : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // PRIMARY ACTION: Update timetable
                  _PremiumButton(
                    onPressed: () {
                      AppHaptics.mediumImpact();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const TimetableUploadScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.gradientBlue[0],
                            AppTheme.gradientBlue[1],
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.gradientBlue[0].withValues(
                              alpha: 0.3,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              CupertinoIcons.camera_fill,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Update Timetable',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // SECONDARY ACTION: Manage timetables (lighter, less dominant)
                  if (hasMultipleTimetables) ...[
                    const SizedBox(height: 12),
                    _SubtleButton(
                      onPressed: () {
                        AppHaptics.lightImpact();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                const TimetableManagementScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.square_list,
                              color: AppTheme.gradientBlue[0],
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Manage Timetables',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.gradientBlue[0],
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Premium header with gradient background
  Widget _buildPremiumHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.gradientBlue[0],
            AppTheme.gradientBlue[1],
            AppTheme.gradientPurple[0],
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        // Reduced vertical padding for a less tall header
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                AppHaptics.lightImpact();
                Navigator.of(context).pop();
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  CupertinoIcons.back,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Title and Subtitle in a Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Timetable',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.8,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage your week effortlessly',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build segment button with enhanced styling
  Widget _buildSegmentButton(String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isSelected)
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(right: 6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white,
                    blurRadius: 3,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 15,
              color: isSelected
                  ? Colors.white
                  : (Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextSecondary
                        : const Color(0xFF3C3C43)),
              letterSpacing: isSelected ? -0.3 : -0.2,
            ),
          ),
        ],
      ),
    );
  }

  /// Build premium action card for empty state
  Widget _buildPremiumActionCard({
    required IconData icon,
    required List<Color> gradient,
    required String title,
    required String subtitle,
    required String emoji,
    required VoidCallback onTap,
  }) {
    return _PremiumButton(
      onPressed: () {
        AppHaptics.mediumImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon container with gradient
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: gradient[0].withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            // Text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.darkTextPrimary
                                : const Color(0xFF1C1C1E),
                            letterSpacing: -0.4,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextSecondary
                          : const Color(0xFF6E6E73),
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
            // Arrow icon
            Icon(
              CupertinoIcons.arrow_right,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : const Color(0xFF6E6E73),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  /// Get today's day of week (1 = Monday, 7 = Sunday)
  int _getTodayDayOfWeek() {
    final now = DateTime.now();
    return now.weekday;
  }

  Widget _buildTodayView(TimetableViewModel viewModel) {
    final todayDayOfWeek = _getTodayDayOfWeek();
    final todayLectures = viewModel.getLecturesForDay(todayDayOfWeek);

    return Container(
      key: const ValueKey('today_view'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Theme.of(context).brightness == Brightness.dark
                ? Colors.transparent
                : AppTheme.gradientBlue[0].withValues(alpha: 0.02),
            Colors.transparent,
          ],
          stops: const [0.0, 0.3],
        ),
      ),
      child: TodayTimelineView(lectures: todayLectures, viewModel: viewModel),
    );
  }

  Widget _buildWeekView(TimetableViewModel viewModel) {
    return SingleChildScrollView(
      key: const ValueKey('week_view'),
      padding: const EdgeInsets.symmetric(horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Today Focus Card
          const TodayFocusCard(),
          // Weekly view
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                ...List.generate(7, (index) {
                  final dayOfWeek = index + 1;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildDaySection(
                      dayOfWeek: dayOfWeek,
                      lectures: viewModel.getLecturesForDay(dayOfWeek),
                      viewModel: viewModel,
                    ),
                  );
                }),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySection({
    required int dayOfWeek,
    required List<Lecture> lectures,
    required TimetableViewModel viewModel,
  }) {
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final isToday = dayOfWeek == _getTodayDayOfWeek();

    // Today gets premium styling, other days get clean flat design
    if (isToday) {
      return _SubtleInteraction(
        child: GlassmorphismCard(
          padding: const EdgeInsets.all(24),
          customShadows: [
            BoxShadow(
              color: AppTheme.gradientBlue[0].withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Premium Today Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: AppTheme.gradientBlue),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gradientBlue[0].withValues(
                            alpha: 0.25,
                          ),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white,
                                blurRadius: 6,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          days[dayOfWeek - 1],
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${lectures.length} ${lectures.length == 1 ? 'lecture' : 'lectures'}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.gradientBlue[0],
                      ),
                    ),
                  ),
                ],
              ),
              _buildDayLectures(lectures, viewModel, isToday),
            ],
          ),
        ),
      );
    }

    // Other days: Clean flat white cards with minimal styling
    return _SubtleInteraction(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Simple Day Header (no gradient, no glow)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    days[dayOfWeek - 1],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextPrimary
                          : const Color(0xFF3C3C43),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${lectures.length} ${lectures.length == 1 ? 'lecture' : 'lectures'}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextTertiary
                        : const Color(0xFF6E6E73),
                  ),
                ),
              ],
            ),
            _buildDayLectures(lectures, viewModel, isToday),
          ],
        ),
      ),
    );
  }

  Widget _buildDayLectures(
    List<Lecture> lectures,
    TimetableViewModel viewModel,
    bool isToday,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lectures.isEmpty) ...[
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'No lectures scheduled',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkTextTertiary
                      : const Color(0xFF98989D),
                ),
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 20),
          ...lectures.map(
            (lecture) =>
                _buildLectureCard(lecture: lecture, viewModel: viewModel),
          ),
        ],
      ],
    );
  }

  Widget _buildLectureCard({
    required Lecture lecture,
    required TimetableViewModel viewModel,
  }) {
    return _SubtleInteraction(
      child: GestureLectureCard(
        key: ValueKey('week_lecture_${lecture.id}'),
        lecture: lecture,
        viewModel: viewModel,
        isTimelineView: false,
      ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          // Compact icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.gradientBlue[0],
                  AppTheme.gradientPurple[0],
                  AppTheme.gradientPurple[1],
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.gradientBlue[0].withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.calendar_today,
              color: Colors.white,
              size: 50,
            ),
          ),
          const SizedBox(height: 28),
          // Compact title
          const Text(
            'Get Started',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1C1C1E),
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how you\'d like to set up your timetable',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF3C3C43).withValues(alpha: 0.8),
              letterSpacing: -0.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),

          // Premium Action Cards
          _buildPremiumActionCard(
            icon: CupertinoIcons.text_alignleft,
            gradient: AppTheme.gradientBlue,
            title: 'Add Manually',
            subtitle: 'Enter lectures step by step',
            emoji: '📋',
            onTap: _showAddLectureSheet,
          ),

          const SizedBox(height: 12),

          _buildPremiumActionCard(
            icon: CupertinoIcons.camera_fill,
            gradient: AppTheme.gradientPink,
            title: 'Scan / Upload',
            subtitle: 'Upload your timetable image',
            emoji: '📸',
            onTap: () {
              AppHaptics.mediumImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const TimetableUploadScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Skip for now button
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              AppHaptics.lightImpact();
              Navigator.of(context).pop();
            },
            child: Text(
              'Skip for now',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : const Color(0xFF6E6E73),
                letterSpacing: -0.2,
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// Premium button with subtle scale animation on press
class _PremiumButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;

  const _PremiumButton({required this.onPressed, required this.child});

  @override
  State<_PremiumButton> createState() => _PremiumButtonState();
}

class _PremiumButtonState extends State<_PremiumButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        Future.delayed(const Duration(milliseconds: 50), widget.onPressed);
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}

/// Subtle button with lighter scale animation
class _SubtleButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;

  const _SubtleButton({required this.onPressed, required this.child});

  @override
  State<_SubtleButton> createState() => _SubtleButtonState();
}

class _SubtleButtonState extends State<_SubtleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        Future.delayed(const Duration(milliseconds: 50), widget.onPressed);
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}

/// Subtle interaction wrapper for cards
class _SubtleInteraction extends StatefulWidget {
  final Widget child;

  const _SubtleInteraction({required this.child});

  @override
  State<_SubtleInteraction> createState() => _SubtleInteractionState();
}

class _SubtleInteractionState extends State<_SubtleInteraction>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.7,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: FadeTransition(opacity: _fadeAnimation, child: widget.child),
    );
  }
}
