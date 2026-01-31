import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../core/animations/page_transitions.dart';
import '../../views/tasks/task_manager_screen.dart';
import '../../views/files/files_documents_screen.dart';
import '../../views/ai_tools/ai_productivity_tools_screen.dart';

class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: AppTheme.getCardShadow(
                  Theme.of(context).brightness == Brightness.dark,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    context: context,
                    index: 0,
                    icon: CupertinoIcons.house_fill,
                    isSelected: currentIndex == 0,
                    onTap: () => onTap(0),
                  ),
                  _buildNavItem(
                    context: context,
                    index: 1,
                    icon: CupertinoIcons.checkmark_circle_fill,
                    isSelected: currentIndex == 1,
                    onTap: () => onTap(1),
                  ),
                  _buildNavItem(
                    context: context,
                    index: 2,
                    icon: CupertinoIcons.folder_fill,
                    isSelected: currentIndex == 2,
                    onTap: () => onTap(2),
                  ),
                  _buildNavItem(
                    context: context,
                    index: 3,
                    icon: CupertinoIcons.sparkles,
                    isSelected: currentIndex == 3,
                    onTap: () => onTap(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return _AnimatedNavItem(
      icon: icon,
      isSelected: isSelected,
      onTap: onTap,
    );
  }

  static void navigateToIndex(BuildContext context, int index) {
    if (index < 0 || index > 3) return;

    AppHaptics.lightImpact();

    Widget? screen;
    switch (index) {
      case 0:
        // Home - pop back to home if we're on another screen
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        return;
      case 1:
        screen = const TaskManagerScreen();
        break;
      case 2:
        screen = const FilesDocumentsScreen();
        break;
      case 3:
        screen = const AIProductivityToolsScreen();
        break;
    }

    if (screen != null) {
      // Use pushReplacement to replace current screen instead of stacking
      if (Navigator.of(context).canPop()) {
        // We're on a different screen, replace it
        context.pushReplacementWithTransition(screen);
      } else {
        // We're on home, push the new screen
        context.pushWithTransition(screen);
      }
    }
  }
}

class _AnimatedNavItem extends StatefulWidget {
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnimatedNavItem({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_AnimatedNavItem> createState() => _AnimatedNavItemState();
}

class _AnimatedNavItemState extends State<_AnimatedNavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _sizeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );

    _sizeAnimation = Tween<double>(begin: 24.0, end: 28.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    if (widget.isSelected) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(_AnimatedNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSelected != widget.isSelected) {
      if (widget.isSelected) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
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
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: widget.isSelected
                  ? LinearGradient(
                      colors: AppTheme.gradientBlue.map((c) => c.withValues(alpha: 0.2)).toList(),
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Animated indicator dot
                if (widget.isSelected)
                  Positioned(
                    top: 4,
                    child: AnimatedOpacity(
                      opacity: widget.isSelected ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.gradientBlue[0],
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                // Icon
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Icon(
                    widget.icon,
                    color: widget.isSelected
                        ? AppTheme.gradientBlue[0]
                        : (Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary),
                    size: _sizeAnimation.value,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

