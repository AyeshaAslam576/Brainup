import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../models/task_model.dart';

class TaskCard extends StatefulWidget {
  final TaskModel task;
  final VoidCallback onTap;
  final VoidCallback onCompleted;
  final VoidCallback onDeleted;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onCompleted,
    required this.onDeleted,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _swipeController;
  double _dragOffset = 0.0;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.task.isCompleted;
    _swipeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _swipeController.dispose();
    super.dispose();
  }

  Color _getPriorityColor() {
    switch (widget.task.priority) {
      case TaskPriority.low:
        return Colors.green;
      case TaskPriority.medium:
        return Colors.blue;
      case TaskPriority.high:
        return Colors.orange;
      case TaskPriority.urgent:
        return Colors.red;
    }
  }

  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(date.year, date.month, date.day);
    final difference = taskDate.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference == -1) {
      return 'Yesterday';
    } else if (difference > 0 && difference <= 7) {
      return 'In $difference days';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _handleSwipeRight() {
    if (!_isCompleted) {
      _isCompleted = true;
      widget.onCompleted();
    }
    _swipeController.forward().then((_) {
      _swipeController.reset();
      _dragOffset = 0.0;
    });
  }

  void _handleSwipeLeft() {
    // Show confirmation dialog
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Are you sure you want to delete "${widget.task.title}"?'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(context).pop();
              widget.onDeleted();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    _swipeController.reset();
    _dragOffset = 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragOffset += details.delta.dx;
          _dragOffset = _dragOffset.clamp(-120.0, 120.0);
        });
        // Soft haptic feedback during drag
        if (_dragOffset.abs() > 30 && _dragOffset.abs() < 35) {
          AppHaptics.lightImpact();
        }
      },
      onHorizontalDragEnd: (details) {
        if (_dragOffset > 60) {
          // Swipe right - mark complete
          AppHaptics.selection();
          _swipeController.forward().then((_) {
            _handleSwipeRight();
          });
        } else if (_dragOffset < -60) {
          // Swipe left - delete
          AppHaptics.mediumImpact();
          _swipeController.forward().then((_) {
            _handleSwipeLeft();
          });
        } else {
          // Reset position with smooth animation
          _swipeController.animateTo(0.0, curve: Curves.easeOutCubic);
          setState(() {
            _dragOffset = 0.0;
          });
        }
      },
      child: Stack(
        children: [
          // Blur background for swipe actions
          if (_dragOffset.abs() > 20)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 8 * (_dragOffset.abs() / 120),
                    sigmaY: 8 * (_dragOffset.abs() / 120),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _dragOffset > 0
                          ? Colors.green.withValues(alpha: 0.15 * (_dragOffset / 120))
                          : Colors.red.withValues(alpha: 0.15 * (_dragOffset.abs() / 120)),
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                ),
              ),
            ),
          // Swipe action indicators
          if (_dragOffset > 30)
            Positioned(
              left: 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: Opacity(
                  opacity: (_dragOffset / 120).clamp(0.0, 1.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          if (_dragOffset < -30)
            Positioned(
              right: 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: Opacity(
                  opacity: (_dragOffset.abs() / 120).clamp(0.0, 1.0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.delete,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          // Main card content
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onTap: () {
                AppHaptics.lightImpact();
                widget.onTap();
              },
              onLongPress: () {
                AppHaptics.mediumImpact();
                // TODO: Edit task
              },
              child: Hero(
                tag: 'task_card_${widget.task.id}',
                child: GlassmorphismCard(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  child: Row(
                    children: [
                      // Priority indicator dot
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _getPriorityColor(),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _getPriorityColor().withValues(alpha: 0.6),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(width: 18),
                      
                      // Center content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Task title with strike-through if completed
                            _AnimatedStrikethroughText(
                              text: widget.task.title,
                              isStrikethrough: _isCompleted,
                            ),
                            
                            const SizedBox(height: 10),
                            
                            Row(
                              children: [
                                // Subject chip
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.gradientBlue[0].withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    widget.task.subject,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.gradientBlue[0],
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                
                                const SizedBox(width: 14),
                                
                                // Due date
                                Row(
                                  children: [
                                    Icon(
                                      CupertinoIcons.calendar,
                                      size: 15,
                                      color: Theme.of(context).brightness == Brightness.dark
                                          ? AppTheme.darkTextSecondary
                                          : AppTheme.lightTextSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _formatDueDate(widget.task.dueDate),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Theme.of(context).brightness == Brightness.dark
                                            ? AppTheme.darkTextSecondary
                                            : AppTheme.lightTextSecondary,
                                        letterSpacing: -0.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(width: 16),
                      
                      // Checkbox
                      _AnimatedCheckbox(
                        isChecked: _isCompleted,
                        onTap: () {
                          AppHaptics.selection();
                          setState(() {
                            _isCompleted = !_isCompleted;
                          });
                          widget.onCompleted();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedStrikethroughText extends StatelessWidget {
  final String text;
  final bool isStrikethrough;

  const _AnimatedStrikethroughText({
    required this.text,
    required this.isStrikethrough,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: isStrikethrough
            ? (isDark
                ? AppTheme.darkTextSecondary.withValues(alpha: 0.6)
                : AppTheme.lightTextSecondary.withValues(alpha: 0.6))
            : (isDark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary),
        decoration: isStrikethrough ? TextDecoration.lineThrough : TextDecoration.none,
        decorationThickness: 2.5,
        decorationColor: isDark
            ? AppTheme.darkTextSecondary
            : AppTheme.lightTextSecondary,
        letterSpacing: -0.3,
        height: 1.4,
      ),
      child: Text(text),
    );
  }
}

class _AnimatedCheckbox extends StatefulWidget {
  final bool isChecked;
  final VoidCallback onTap;

  const _AnimatedCheckbox({
    required this.isChecked,
    required this.onTap,
  });

  @override
  State<_AnimatedCheckbox> createState() => _AnimatedCheckboxState();
}

class _AnimatedCheckboxState extends State<_AnimatedCheckbox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkAnimation;
  late Animation<double> _bounceAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeInOut),
      ),
    );
    _checkAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.7, curve: Curves.easeOutCubic),
      ),
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.6, curve: Curves.elasticOut),
      ),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );
    
    if (widget.isChecked) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(_AnimatedCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isChecked != widget.isChecked) {
      if (widget.isChecked) {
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
      onTapDown: (_) {
        if (!widget.isChecked) {
          _controller.forward();
        }
      },
      onTapUp: (_) {
        if (!widget.isChecked) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            widget.onTap();
          });
        } else {
          widget.onTap();
        }
      },
      onTapCancel: () {
        if (!widget.isChecked) {
          _controller.reverse();
        }
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: widget.isChecked
                ? _bounceAnimation.value * _scaleAnimation.value
                : _scaleAnimation.value,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.isChecked
                      ? AppTheme.gradientBlue[0]
                      : (Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary),
                  width: 2.5,
                ),
                color: widget.isChecked
                    ? AppTheme.gradientBlue[0]
                    : Colors.transparent,
                boxShadow: widget.isChecked && _pulseAnimation.value > 0
                    ? [
                        BoxShadow(
                          color: AppTheme.gradientBlue[0].withValues(alpha: 
                            0.4 * (1 - _pulseAnimation.value),
                          ),
                          blurRadius: 12 * _pulseAnimation.value,
                          spreadRadius: 4 * _pulseAnimation.value,
                        ),
                      ]
                    : null,
              ),
              child: CustomPaint(
                painter: _CheckmarkPainter(
                  progress: _checkAnimation.value,
                  color: Colors.white,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CheckmarkPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    path.moveTo(size.width * 0.25, size.height * 0.5);
    path.lineTo(size.width * 0.45, size.height * 0.7);
    path.lineTo(size.width * 0.75, size.height * 0.3);

    final metrics = path.computeMetrics().first;
    final length = metrics.length * progress;
    final extractPath = metrics.extractPath(0, length);

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

