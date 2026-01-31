import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../data/models/lecture.dart';
import '../../services/conflict_detection_service.dart';

/// Widget that shows conflict indicators on lecture cards
class ConflictIndicatorWidget extends StatelessWidget {
  final Lecture lecture;
  final List<Lecture> allLectures;
  final VoidCallback? onTap;

  const ConflictIndicatorWidget({
    super.key,
    required this.lecture,
    required this.allLectures,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Check if this lecture has conflicts
    final conflicts = ConflictDetectionService.detectConflicts(allLectures);
    final lectureConflicts = conflicts.where((c) => 
        c.lecture1.id == lecture.id || c.lecture2.id == lecture.id).toList();

    if (lectureConflicts.isEmpty) {
      return const SizedBox.shrink();
    }

    // Get highest severity
    final maxSeverity = lectureConflicts
        .map((c) => c.severity)
        .reduce((a, b) => a > b ? a : b);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: maxSeverity >= 4
              ? Colors.red.withValues(alpha: 0.15)
              : Colors.orange.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: maxSeverity >= 4
                ? Colors.red
                : Colors.orange,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              size: 12,
              color: maxSeverity >= 4 ? Colors.red : Colors.orange,
            ),
            const SizedBox(width: 4),
            Text(
              'Conflict',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: maxSeverity >= 4 ? Colors.red : Colors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge widget for showing conflict count
class ConflictBadge extends StatelessWidget {
  final int conflictCount;
  final VoidCallback? onTap;

  const ConflictBadge({
    super.key,
    required this.conflictCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (conflictCount == 0) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red.shade400, Colors.red.shade600],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: Colors.white,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              '$conflictCount',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
