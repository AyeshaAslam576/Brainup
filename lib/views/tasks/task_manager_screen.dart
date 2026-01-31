import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_bottom_navigation.dart';
import '../../core/animations/page_transitions.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../models/task_model.dart';
import '../../viewmodels/task_viewmodel.dart';
import 'task_detail_screen.dart';
import 'task_card.dart';
import 'add_edit_task_screen.dart';

class TaskManagerScreen extends StatefulWidget {
  const TaskManagerScreen({super.key});

  @override
  State<TaskManagerScreen> createState() => _TaskManagerScreenState();
}

class _TaskManagerScreenState extends State<TaskManagerScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  List<Animation<double>> _fadeAnimations = [];
  List<Animation<Offset>> _slideAnimations = [];

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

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

  void _updateAnimations(int taskCount) {
    _fadeAnimations = List.generate(
      taskCount,
      (index) => Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.05,
            0.4 + index * 0.1,
            curve: Curves.easeOutCubic,
          ),
        ),
      ),
    );

    _slideAnimations = List.generate(
      taskCount,
      (index) => Tween<Offset>(
        begin: const Offset(0, 0.2),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            index * 0.05,
            0.4 + index * 0.1,
            curve: Curves.easeOutCubic,
          ),
        ),
      ),
    );
  }

  void _onFilterChanged(String filter, TaskViewModel viewModel) {
    viewModel.setFilter(filter);
    // Restart animations
    _controller.reset();
    _controller.forward();
  }

  void _onTaskTapped(TaskModel task) {
    AppHaptics.lightImpact();
    context.pushWithTransition(
      TaskDetailScreen(task: task),
    );
  }

  Future<void> _onTaskCompleted(TaskModel task, TaskViewModel viewModel) async {
    AppHaptics.selection();
    await viewModel.toggleTaskCompletion(task);
  }

  Future<void> _onTaskDeleted(TaskModel task, TaskViewModel viewModel) async {
    AppHaptics.mediumImpact();
    await viewModel.deleteTask(task.id);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TaskViewModel>(
      builder: (context, viewModel, _) {
        final filteredTasks = viewModel.filteredTasks;
        
        // Update animations when task count changes
        if (filteredTasks.length != _fadeAnimations.length) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _updateAnimations(filteredTasks.length);
              _controller.reset();
              _controller.forward();
            }
          });
        }

        return Scaffold(
          resizeToAvoidBottomInset: false,
          bottomNavigationBar: AppBottomNavigation(
            currentIndex: 1,
            onTap: (index) {
              AppBottomNavigation.navigateToIndex(context, index);
            },
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () {
              AppHaptics.mediumImpact();
              _showAddTaskScreen(viewModel);
            },
            backgroundColor: AppTheme.gradientBlue[0],
            child: const Icon(
              CupertinoIcons.add,
              color: Colors.white,
            ),
          ),
          body: Container(
            decoration: AppTheme.getBackgroundGradient(context),
            child: SafeArea(
              child: Column(
                children: [
                  // Top floating header
                  _buildHeader(),
                  
                  // Filter chips
                  _buildFilterChips(viewModel),
                  
                  // Main content: Task list
                  Expanded(
                    child: viewModel.isLoading
                        ? const Center(child: CupertinoActivityIndicator())
                        : filteredTasks.isEmpty
                            ? _buildEmptyState()
                            : _buildTaskList(filteredTasks, viewModel),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? AppTheme.darkGradientPrimary
              : AppTheme.lightGradientPrimary,
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.getSoftShadow(isDark),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.checkmark_circle_fill,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Tasks',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.6,
                    height: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Stay focused, one step at a time',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                    height: 1.3,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Subject filter icon
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              AppHaptics.lightImpact();
              // TODO: Open bottom sheet for subject filter
            },
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(23),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.slider_horizontal_3,
                color: Colors.white,
                size: 21,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(TaskViewModel viewModel) {
    final filters = ['All', 'Today', 'Upcoming', 'Completed'];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = viewModel.selectedFilter == filter;
          
          return Padding(
            padding: EdgeInsets.only(right: index < filters.length - 1 ? 14 : 0),
            child: GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onTap: () {
                AppHaptics.selection();
                _onFilterChanged(filter, viewModel);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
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
                          isDark ? 0.12 : 0.28,
                        ),
                  borderRadius: BorderRadius.circular(24),
                  border: isSelected
                      ? null
                      : Border.all(
                          color: Colors.white.withValues(alpha: isDark ? 0.25 : 0.35),
                          width: 1.5,
                        ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.gradientBlue[0].withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTaskList(List<TaskModel> filteredTasks, TaskViewModel viewModel) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: filteredTasks.length,
      itemBuilder: (context, index) {
        final task = filteredTasks[index];
        
        if (index >= _fadeAnimations.length) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TaskCard(
              task: task,
              onTap: () => _onTaskTapped(task),
              onCompleted: () => _onTaskCompleted(task, viewModel),
              onDeleted: () => _onTaskDeleted(task, viewModel),
            ),
          );
        }

        return FadeTransition(
          opacity: _fadeAnimations[index],
          child: SlideTransition(
            position: _slideAnimations[index],
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TaskCard(
                task: task,
                onTap: () => _onTaskTapped(task),
                onCompleted: () => _onTaskCompleted(task, viewModel),
                onDeleted: () => _onTaskDeleted(task, viewModel),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return _EmptyStateWidget();
  }

  Future<void> _showAddTaskScreen(TaskViewModel viewModel) async {
    final result = await showCupertinoModalPopup<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => AddEditTaskScreen(
        viewModel: viewModel,
      ),
    );

    if (result == true && mounted) {
      _controller.reset();
      _controller.forward();
    }
  }
}

class _EmptyStateWidget extends StatefulWidget {
  @override
  State<_EmptyStateWidget> createState() => _EmptyStateWidgetState();
}

class _EmptyStateWidgetState extends State<_EmptyStateWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
      ),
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
    return Center(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: AppTheme.gradientPurple,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gradientPurple[0].withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark_circle,
                      color: Colors.white,
                      size: 60,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'No tasks yet',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextPrimary
                          : AppTheme.lightTextPrimary,
                      letterSpacing: -0.6,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Add one to get started.',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                      letterSpacing: -0.2,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

