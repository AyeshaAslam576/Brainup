import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../data/models/lecture.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../views/timetable/add_edit_lecture_bottom_sheet.dart';

/// A lecture card widget with gesture-based interactions:
/// - Swipe right → Edit
/// - Swipe left → Delete (with confirmation)
/// - Long press → Context menu (Edit, Delete, Reschedule)
class GestureLectureCard extends StatefulWidget {
  final Lecture lecture;
  final TimetableViewModel viewModel;
  final bool isCompleted;
  final bool isCurrent;
  final Color? subjectColor;
  final bool isTimelineView; // Whether this is in timeline view (affects layout)

  const GestureLectureCard({
    super.key,
    required this.lecture,
    required this.viewModel,
    this.isCompleted = false,
    this.isCurrent = false,
    this.subjectColor,
    this.isTimelineView = false,
  });

  @override
  State<GestureLectureCard> createState() => _GestureLectureCardState();
}

class _GestureLectureCardState extends State<GestureLectureCard> {

  void _handleEdit() {
    AppHaptics.selection();
    showCupertinoModalPopup<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (context) => AddEditLectureBottomSheet(
        viewModel: widget.viewModel,
        lecture: widget.lecture,
      ),
    );
  }


  void _handleReschedule() {
    AppHaptics.selection();
    // Reschedule is the same as edit, but we could add specific logic here
    _handleEdit();
  }

  void _showContextMenu() {
    AppHaptics.mediumImpact();
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(
          widget.lecture.subjectName,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
          ),
        ),
        message: Text(
          '${TimetableViewModel.formatTime(widget.lecture.startTime)} - ${TimetableViewModel.formatTime(widget.lecture.endTime)}',
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
          ),
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _handleEdit();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.pencil, size: 20),
                SizedBox(width: 8),
                Text('Edit'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _handleReschedule();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.calendar, size: 20),
                SizedBox(width: 8),
                Text('Reschedule'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(context);
              _handleDeleteWithConfirmation();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.delete, size: 20),
                SizedBox(width: 8),
                Text('Delete'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subjectColor = widget.subjectColor ??
        _getColorFromString(widget.lecture.subjectName);

    return GestureDetector(
      onLongPress: _showContextMenu,
      child: Dismissible(
        key: Key('lecture_${widget.lecture.id}'),
        direction: DismissDirection.horizontal,
        background: _buildSwipeBackground(
          isLeft: false,
          color: AppTheme.gradientBlue[0],
          icon: CupertinoIcons.pencil,
          label: 'Edit',
        ),
        secondaryBackground: _buildSwipeBackground(
          isLeft: true,
          color: Colors.red,
          icon: CupertinoIcons.delete,
          label: 'Delete',
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            // Swipe right → Edit (no confirmation needed)
            AppHaptics.selection();
            _handleEdit();
            return false; // Don't dismiss, edit handles navigation
          } else {
            // Swipe left → Delete (needs confirmation)
            return await _handleDeleteWithConfirmation();
          }
        },
        child: widget.isTimelineView
            ? _buildTimelineCard(subjectColor)
            : _buildWeekCard(subjectColor),
      ),
    );
  }

  Future<bool> _handleDeleteWithConfirmation() async {
    AppHaptics.mediumImpact();
    
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete Lecture'),
        content: Text(
          'Are you sure you want to delete "${widget.lecture.subjectName}"?',
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(context).pop(true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await widget.viewModel.deleteLecture(widget.lecture.id);
      if (success && mounted) {
        AppHaptics.selection();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Lecture deleted'),
            backgroundColor: AppTheme.gradientPink[0],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        return true;
      }
    }
    return false;
  }

  Widget _buildSwipeBackground({
    required bool isLeft,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment:
            isLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(Color subjectColor) {
    final startTime = TimetableViewModel.formatTime(widget.lecture.startTime);
    final endTime = TimetableViewModel.formatTime(widget.lecture.endTime);
    final duration = widget.lecture.endTime - widget.lecture.startTime;

    return Opacity(
      opacity: widget.isCompleted ? 0.6 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: GestureDetector(
          onTap: () {
            AppHaptics.lightImpact();
            _handleEdit();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: GlassmorphismCard(
              padding: EdgeInsets.zero,
              customShadows: [
                BoxShadow(
                  color: (widget.isCurrent 
                      ? AppTheme.gradientPink[0] 
                      : subjectColor).withValues(alpha: 0.15),
                  blurRadius: widget.isCurrent ? 20 : 12,
                  offset: const Offset(0, 4),
                  spreadRadius: widget.isCurrent ? 2 : 0,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 6),
                ),
              ],
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Subject color indicator stripe with glow
                  Container(
                    width: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: widget.isCurrent
                            ? [
                                AppTheme.gradientPink[0],
                                AppTheme.gradientPink[1],
                              ]
                            : [
                                subjectColor,
                                subjectColor.withValues(alpha: 0.7),
                              ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        bottomLeft: Radius.circular(24),
                      ),
                      boxShadow: widget.isCurrent
                          ? [
                              BoxShadow(
                                color: AppTheme.gradientPink[0].withValues(alpha: 0.6),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                  ),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Time column
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              startTime,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: widget.isCurrent
                                    ? AppTheme.gradientPink[0]
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextPrimary
                                        : const Color(0xFF1C1C1E)),
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              endTime,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? AppTheme.darkTextSecondary
                                    : const Color(0xFF3C3C43),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: (widget.isCurrent
                                        ? AppTheme.gradientPink[0]
                                        : subjectColor)
                                    .withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${duration ~/ 60}h ${duration % 60}m',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: widget.isCurrent
                                      ? AppTheme.gradientPink[0]
                                      : subjectColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        // Lecture details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.lecture.subjectName,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppTheme.darkTextPrimary
                                            : AppTheme.lightTextPrimary,
                                        letterSpacing: -0.4,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.isCurrent)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: AppTheme.gradientPink,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Now',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: widget.lecture.type ==
                                              LectureType.lecture
                                          ? Colors.blue.withValues(alpha: 0.20)
                                          : Colors.orange.withValues(alpha: 0.20),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      widget.lecture.type.label,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: widget.lecture.type ==
                                                LectureType.lecture
                                            ? Colors.blue.shade700
                                            : Colors.orange.shade800,
                                      ),
                                    ),
                                  ),
                                  if (widget.lecture.room != null &&
                                      widget.lecture.room!.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.building_2_fill,
                                          size: 14,
                                          color: Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? AppTheme.darkTextSecondary
                                              : const Color(0xFF6E6E73),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          widget.lecture.room!,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Theme.of(context)
                                                        .brightness ==
                                                    Brightness.dark
                                                ? AppTheme.darkTextSecondary
                                                : const Color(0xFF6E6E73),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildWeekCard(Color subjectColor) {
    final startTime = TimetableViewModel.formatTime(widget.lecture.startTime);
    final endTime = TimetableViewModel.formatTime(widget.lecture.endTime);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () {
          AppHaptics.lightImpact();
          _handleEdit();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkDivider.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : Colors.black.withValues(alpha: 0.08),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 60,
                decoration: BoxDecoration(
                  color: subjectColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.lecture.subjectName,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '$startTime - $endTime',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.darkTextSecondary
                                : const Color(0xFF3C3C43),
                          ),
                        ),
                        if (widget.lecture.room != null &&
                            widget.lecture.room!.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.building_2_fill,
                                size: 13,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? AppTheme.darkTextSecondary
                                    : const Color(0xFF6E6E73),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.lecture.room!,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.darkTextSecondary
                                      : const Color(0xFF6E6E73),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: widget.lecture.type == LectureType.lecture
                      ? Colors.blue.withValues(alpha: 0.20)
                      : Colors.orange.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.lecture.type.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: widget.lecture.type == LectureType.lecture
                        ? Colors.blue.shade700
                        : Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Generate a consistent color from a string
  Color _getColorFromString(String str) {
    int hash = str.hashCode;
    final colors = [
      AppTheme.gradientBlue[0],
      AppTheme.gradientPurple[0],
      AppTheme.gradientPink[0],
      const Color(0xFF34C759), // Green
      const Color(0xFFFF9500), // Orange
      const Color(0xFFFF3B30), // Red
      const Color(0xFF5AC8FA), // Light Blue
      const Color(0xFFFF2D55), // Pink
    ];
    return colors[hash.abs() % colors.length];
  }
}

