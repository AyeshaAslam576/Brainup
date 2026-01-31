import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../services/timetable_parser_service.dart';
import '../../viewmodels/timetable_parser_viewmodel.dart';
import 'timetable_parse_review_screen.dart';

/// Screen for previewing and editing timetable data extracted from Gemini AI
class TimetablePreviewScreen extends StatefulWidget {
  final List<DraftLecture> draftLectures;
  final String? sourceFilePath;
  final String? sourceFileName;

  const TimetablePreviewScreen({
    super.key,
    required this.draftLectures,
    this.sourceFilePath,
    this.sourceFileName,
  });

  @override
  State<TimetablePreviewScreen> createState() => _TimetablePreviewScreenState();
}

class _TimetablePreviewScreenState extends State<TimetablePreviewScreen> {
  late List<EditableTimetableRow> _rows;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    debugPrint('=== TIMETABLE PREVIEW: INIT ===');
    debugPrint('Received ${widget.draftLectures.length} draft lectures');
    _rows = widget.draftLectures.map((draft) {
      debugPrint('Converting draft: ${draft.subjectName}, room: ${draft.room}, instructor: ${draft.instructor}');
      final row = EditableTimetableRow.fromDraftLecture(draft);
      debugPrint('Created row: ${row.subjectName}, room: ${row.room}');
      return row;
    }).toList();
    debugPrint('Total rows created: ${_rows.length}');
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _addRow() {
    setState(() {
      _rows.add(EditableTimetableRow.empty());
    });
    AppHaptics.lightImpact();
  }

  void _deleteRow(int index) {
    setState(() {
      _rows.removeAt(index);
    });
    AppHaptics.mediumImpact();
  }

  void _saveTimetable() async {
    // Convert editable rows to DraftLectures
    final draftLectures = _rows
        .map((row) => row.toDraftLecture())
        .where((draft) => draft.isValid)
        .toList();

    if (draftLectures.isEmpty) {
      _showErrorDialog('Please add at least one valid lecture entry.');
      return;
    }

    AppHaptics.selection();

    // Update parser ViewModel with edited lectures for synchronization
    if (!mounted) return;
    final parserViewModel = context.read<TimetableParserViewModel>();
    parserViewModel.setDraftLectures(draftLectures);
    
    // Navigate to parse review screen for final confirmation
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TimetableParseReviewScreen(
          ocrText: '', // Not used when coming from Gemini
          draftLectures: draftLectures,
          sourceFilePath: widget.sourceFilePath,
          sourceFileName: widget.sourceFileName,
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Invalid Data'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int minutes) {
    // Convert minutes since midnight to 12-hour time with AM/PM
    final totalMinutes = minutes % (24 * 60);
    final hour24 = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    final isPm = hour24 >= 12;
    final hour12 = (hour24 % 12 == 0) ? 12 : (hour24 % 12);
    final period = isPm ? 'PM' : 'AM';
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  String _getDayName(int dayOfWeek) {
    const days = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[dayOfWeek];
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
              // AppBar
              _buildAppBar(),
              
              // Instruction Card
              _buildInstructionCard(),
              
              // Table Preview
              Expanded(
                child: _buildTablePreview(),
              ),
              
              // Action Buttons
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                CupertinoIcons.back,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Review Timetable',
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
                  '${_rows.length} lecture${_rows.length == 1 ? '' : 's'} found',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: GlassmorphismCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: AppTheme.gradientBlue,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                CupertinoIcons.info,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Review and edit the extracted timetable. Tap any cell to edit.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTablePreview() {
    if (_rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.table,
              size: 64,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextTertiary
                  : AppTheme.lightTextTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No lectures found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassmorphismCard(
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.grey[900]?.withValues(alpha: 0.3)
                : Colors.grey[50]?.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
          ),
          child: SingleChildScrollView(
            // Horizontal scroll for wide tables
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              // Vertical scroll for many rows
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width,
                ),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]?.withValues(alpha: 0.5)
                        : Colors.grey[200]?.withValues(alpha: 0.5),
                  ),
                  dataRowMinHeight: 56,
                  dataRowMaxHeight: 80,
                  columnSpacing: 16,
                  columns: const [
                    DataColumn(label: Text('Day'), numeric: false),
                    DataColumn(label: Text('Start'), numeric: false),
                    DataColumn(label: Text('End'), numeric: false),
                    DataColumn(label: Text('Subject'), numeric: false),
                    DataColumn(label: Text('Room'), numeric: false),
                    DataColumn(label: Text('Actions'), numeric: false),
                  ],
                  rows: List.generate(_rows.length, (index) {
                    final row = _rows[index];
                    return DataRow(
                      cells: [
                        // Day
                        DataCell(
                          _buildEditableCell(
                            _getDayName(row.dayOfWeek),
                            (value) => _updateDay(index, value),
                          ),
                        ),
                        // Start Time
                        DataCell(
                          _buildEditableCell(
                            _formatTime(row.startTime),
                            (value) => _updateStartTime(index, value),
                          ),
                        ),
                        // End Time
                        DataCell(
                          _buildEditableCell(
                            _formatTime(row.endTime),
                            (value) => _updateEndTime(index, value),
                          ),
                        ),
                        // Subject
                        DataCell(
                          _buildEditableCell(
                            row.subjectName,
                            (value) => _updateSubject(index, value),
                            isWide: true,
                          ),
                        ),
                        // Room
                        DataCell(
                          Builder(
                            builder: (context) {
                              // Debug: Log room data for first few rows
                              if (index < 3) {
                                debugPrint('=== PREVIEW SCREEN: ROW $index ===');
                                debugPrint('Row room value: "${row.room}"');
                                debugPrint('Row room is null: ${row.room == null}');
                                debugPrint('Row room isEmpty: ${(row.room ?? '').isEmpty}');
                              }
                              return _buildEditableCell(
                                row.room ?? '',
                                (value) => _updateRoom(index, value),
                              );
                            },
                          ),
                        ),
                        // Actions
                        DataCell(
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => _deleteRow(index),
                            child: Icon(
                              CupertinoIcons.delete,
                              color: Colors.red,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditableCell(
    String value,
    Function(String) onUpdate, {
    bool isWide = false,
  }) {
    return GestureDetector(
      onTap: () => _showEditDialog(value, onUpdate, isWide),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          minWidth: isWide ? 150 : 80,
        ),
        child: Text(
          value.isEmpty ? 'Tap to edit' : value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: value.isEmpty
                ? (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextTertiary
                    : AppTheme.lightTextTertiary)
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary),
          ),
        ),
      ),
    );
  }

  void _showEditDialog(
    String currentValue,
    Function(String) onUpdate,
    bool isMultiline,
  ) {
    final controller = TextEditingController(text: currentValue);
    
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Edit'),
        content: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: SizedBox(
            height: isMultiline ? 120 : 80,
            child: CupertinoTextField(
              controller: controller,
              placeholder: 'Enter value...',
              maxLines: isMultiline ? 3 : 1,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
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
              onUpdate(controller.text.trim());
              Navigator.of(context).pop();
              AppHaptics.lightImpact();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _updateDay(int index, String value) {
    final dayMap = {
      'mon': 1, 'monday': 1,
      'tue': 2, 'tuesday': 2,
      'wed': 3, 'wednesday': 3,
      'thu': 4, 'thursday': 4,
      'fri': 5, 'friday': 5,
      'sat': 6, 'saturday': 6,
      'sun': 7, 'sunday': 7,
    };
    final day = dayMap[value.toLowerCase()];
    if (day != null) {
      setState(() {
        _rows[index].dayOfWeek = day;
      });
    }
  }

  void _updateStartTime(int index, String value) {
    final minutes = _parseTime(value);
    if (minutes != null) {
      setState(() {
        _rows[index].startTime = minutes;
      });
    }
  }

  void _updateEndTime(int index, String value) {
    final minutes = _parseTime(value);
    if (minutes != null) {
      setState(() {
        _rows[index].endTime = minutes;
      });
    }
  }

  void _updateSubject(int index, String value) {
    setState(() {
      _rows[index].subjectName = value;
    });
  }

  void _updateRoom(int index, String value) {
    setState(() {
      _rows[index].room = value.isEmpty ? null : value;
    });
  }

  int? _parseTime(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length != 2) return null;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) return null;
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
      return hour * 60 + minute;
    } catch (e) {
      return null;
    }
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Add Row Button
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                onPressed: _addRow,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.add,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextPrimary
                          : AppTheme.lightTextPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Add Row',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Save Button
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: AppTheme.gradientBlue,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(vertical: 16),
                onPressed: _saveTimetable,
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.3,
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

/// Editable row model for the table
class EditableTimetableRow {
  String subjectName;
  int dayOfWeek;
  int startTime;
  int endTime;
  String? room;
  String? instructor;

  EditableTimetableRow({
    required this.subjectName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.room,
    this.instructor,
  });

  factory EditableTimetableRow.fromDraftLecture(DraftLecture draft) {
    return EditableTimetableRow(
      subjectName: draft.subjectName,
      dayOfWeek: draft.dayOfWeek,
      startTime: draft.startTime,
      endTime: draft.endTime,
      room: draft.room,
      instructor: draft.instructor,
    );
  }

  factory EditableTimetableRow.empty() {
    return EditableTimetableRow(
      subjectName: '',
      dayOfWeek: 1,
      startTime: 480, // 8:00 AM
      endTime: 570, // 9:30 AM
    );
  }

  DraftLecture toDraftLecture() {
    return DraftLecture(
      subjectName: subjectName,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      room: room,
      instructor: instructor,
      confidence: 0.8,
    );
  }
}
