import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../data/models/timetable_instance.dart';
import '../../viewmodels/timetable_instance_viewmodel.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../services/notification_service.dart';

class TimetableManagementScreen extends StatefulWidget {
  const TimetableManagementScreen({super.key});

  @override
  State<TimetableManagementScreen> createState() =>
      _TimetableManagementScreenState();
}

class _TimetableManagementScreenState
    extends State<TimetableManagementScreen> {
  @override
  void initState() {
    super.initState();
    // Load timetables when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableInstanceViewModel>().loadTimetables();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),

              // Content
              Expanded(
                child: Consumer<TimetableInstanceViewModel>(
                  builder: (context, viewModel, _) {
                    if (viewModel.isLoading) {
                      return const Center(
                        child: CupertinoActivityIndicator(),
                      );
                    }

                    if (viewModel.allTimetables.isEmpty) {
                      return _buildEmptyState();
                    }

                    return RefreshIndicator(
                      onRefresh: () => viewModel.loadTimetables(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: viewModel.allTimetables.length,
                        itemBuilder: (context, index) {
                          final timetable = viewModel.allTimetables[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildTimetableCard(
                              context,
                              timetable,
                              viewModel,
                              viewModel.activeTimetable?.id == timetable.id,
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              AppHaptics.lightImpact();
              Navigator.of(context).pop();
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                CupertinoIcons.back,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manage Timetables',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Switch, rename, or delete timetables',
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimetableCard(
    BuildContext context,
    TimetableInstance timetable,
    TimetableInstanceViewModel viewModel,
    bool isActive,
  ) {
    return GlassmorphismCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with active badge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(colors: AppTheme.gradientBlue)
                  : null,
              color: isActive
                  ? null
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[800]?.withValues(alpha: 0.3)
                      : Colors.grey[200]?.withValues(alpha: 0.5)),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardBorderRadius),
                topRight: Radius.circular(AppTheme.cardBorderRadius),
              ),
            ),
            child: Row(
              children: [
                // Active badge
                if (isActive)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.check_mark_circled_solid,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Active',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (isActive) const Spacer(),

                // Timetable name
                Expanded(
                  child: Text(
                    timetable.name,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isActive
                          ? Colors.white
                          : (Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextPrimary
                              : AppTheme.lightTextPrimary),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),

                // Menu button
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => _showTimetableMenu(
                    context,
                    timetable,
                    viewModel,
                    isActive,
                  ),
                  child: Icon(
                    CupertinoIcons.ellipsis,
                    color: isActive
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary),
                    size: 22,
                  ),
                ),
              ],
            ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stats row
                Row(
                  children: [
                    _buildStatItem(
                      context,
                      CupertinoIcons.calendar,
                      '${timetable.lectureCount} lectures',
                      isActive,
                    ),
                    const SizedBox(width: 16),
                    if (timetable.sourceFileName != null)
                      _buildStatItem(
                        context,
                        CupertinoIcons.doc,
                        _truncateFileName(timetable.sourceFileName!),
                        isActive,
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                // Date info
                Text(
                  'Created ${_formatDate(timetable.createdAt)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextTertiary
                        : AppTheme.lightTextTertiary,
                  ),
                ),

                if (timetable.lastSavedAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Last saved ${_formatDate(timetable.lastSavedAt!)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextTertiary
                          : AppTheme.lightTextTertiary,
                    ),
                  ),
                ],

                // Action buttons
                if (!isActive) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      color: AppTheme.gradientBlue[0],
                      borderRadius: BorderRadius.circular(12),
                      onPressed: () => _switchToTimetable(
                        context,
                        timetable.id,
                        viewModel,
                      ),
                      child: const Text(
                        'Set as Active',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    IconData icon,
    String text,
    bool isActive,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: isActive
              ? Colors.white.withValues(alpha: 0.8)
              : (Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isActive
                ? Colors.white.withValues(alpha: 0.9)
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary),
          ),
        ),
      ],
    );
  }

  String _truncateFileName(String fileName) {
    if (fileName.length <= 20) return fileName;
    return '${fileName.substring(0, 17)}...';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return weeks == 1 ? '1 week ago' : '$weeks weeks ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  void _showTimetableMenu(
    BuildContext context,
    TimetableInstance timetable,
    TimetableInstanceViewModel viewModel,
    bool isActive,
  ) {
    AppHaptics.lightImpact();
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(timetable.name),
        actions: [
          if (!isActive)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(context).pop();
                _switchToTimetable(context, timetable.id, viewModel);
              },
              child: const Text('Set as Active'),
            ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(context).pop();
              _renameTimetable(context, timetable, viewModel);
            },
            child: const Text('Rename'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.of(context).pop();
              _deleteTimetable(context, timetable, viewModel);
            },
            child: const Text('Delete'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  Future<void> _switchToTimetable(
    BuildContext context,
    int timetableId,
    TimetableInstanceViewModel viewModel,
  ) async {
    AppHaptics.mediumImpact();

    final success = await viewModel.setActiveTimetable(timetableId);

    if (!context.mounted) return;
    
    if (success) {
      // Store context-dependent values before async operations
      final timetableViewModel = context.read<TimetableViewModel>();
      final messenger = ScaffoldMessenger.maybeOf(context);
      
      // Reload timetable data to show new active timetable
      await timetableViewModel.loadData();

      // Reschedule notifications for new active timetable
      if (context.mounted) {
        await _rescheduleNotificationsForActiveTimetable(context);
      }

      if (context.mounted) {
        messenger?.showSnackBar(
          SnackBar(
            content: const Text('Timetable set as active'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } else {
      if (context.mounted) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.showSnackBar(
          SnackBar(
            content: Text(viewModel.error ?? 'Failed to switch timetable'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Future<void> _renameTimetable(
    BuildContext context,
    TimetableInstance timetable,
    TimetableInstanceViewModel viewModel,
  ) async {
    AppHaptics.lightImpact();

    final controller = TextEditingController(text: timetable.name);

    final newName = await showCupertinoDialog<String>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Rename Timetable'),
        content: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'Enter new name',
            autofocus: true,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : AppTheme.lightDivider,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty && name.length <= 50) {
                Navigator.of(context).pop(name);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      final success = await viewModel.updateTimetableName(
        timetable.id,
        newName,
      );

      if (context.mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Timetable renamed'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(viewModel.error ?? 'Failed to rename'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteTimetable(
    BuildContext context,
    TimetableInstance timetable,
    TimetableInstanceViewModel viewModel,
  ) async {
    AppHaptics.mediumImpact();

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete Timetable'),
        content: Text(
          'Are you sure you want to delete "${timetable.name}"?\n\n'
          'This will ${timetable.lectureCount > 0 ? 'also delete all ${timetable.lectureCount} lectures in this timetable. ' : ''}'
          'This action cannot be undone.',
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final deleteLectures = timetable.lectureCount > 0;

      final success = await viewModel.deleteTimetableInstance(
        timetable.id,
        deleteLectures: deleteLectures,
      );

      if (!context.mounted) return;
      
      if (success) {
        // Store context-dependent values before async operations
        final timetableViewModel = timetable.isActive 
            ? context.read<TimetableViewModel>() 
            : null;
        final messenger = ScaffoldMessenger.maybeOf(context);
        
        // If deleted timetable was active, reload data
        if (timetable.isActive && timetableViewModel != null) {
          await timetableViewModel.loadData();
          if (context.mounted) {
            await _rescheduleNotificationsForActiveTimetable(context);
          }
        }

        if (context.mounted) {
          messenger?.showSnackBar(
            SnackBar(
              content: const Text('Timetable deleted'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      } else {
        if (context.mounted) {
          final messenger = ScaffoldMessenger.maybeOf(context);
          messenger?.showSnackBar(
            SnackBar(
              content: Text(viewModel.error ?? 'Failed to delete'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _rescheduleNotificationsForActiveTimetable(
    BuildContext context,
  ) async {
    final viewModel = context.read<TimetableInstanceViewModel>();
    final activeTimetable = viewModel.activeTimetable;

    if (activeTimetable != null) {
      final lectures = await viewModel.getLecturesForTimetable(
        activeTimetable.id,
      );

      // Reschedule notifications for active timetable only
      final notificationService = NotificationService();
      await notificationService.initialize();
      await notificationService.rescheduleForActiveTimetable(lectures);

      // Reload timetable view model
      if (context.mounted) {
        final timetableViewModel = context.read<TimetableViewModel>();
        await timetableViewModel.loadData();
      }
    }
  }

  Widget _buildEmptyState() {
    return Center(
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
                CupertinoIcons.calendar_badge_plus,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No Timetables',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Upload and convert a timetable file\nto get started',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
