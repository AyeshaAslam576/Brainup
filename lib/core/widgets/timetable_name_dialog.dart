import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../animations/haptic_feedback.dart';

/// Dialog for entering a friendly name for a timetable
class TimetableNameDialog extends StatefulWidget {
  final String? suggestedName;
  final String? sourceFileName;

  const TimetableNameDialog({
    super.key,
    this.suggestedName,
    this.sourceFileName,
  });

  static Future<String?> show(
    BuildContext context, {
    String? suggestedName,
    String? sourceFileName,
  }) async {
    return showCupertinoDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => TimetableNameDialog(
        suggestedName: suggestedName,
        sourceFileName: sourceFileName,
      ),
    );
  }

  @override
  State<TimetableNameDialog> createState() => _TimetableNameDialogState();
}

class _TimetableNameDialogState extends State<TimetableNameDialog> {
  late TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.suggestedName ?? _generateSuggestedName(),
    );
  }

  String _generateSuggestedName() {
    final now = DateTime.now();
    final month = now.month;
    final year = now.year;
    
    // Generate semester/term name
    String term;
    if (month >= 1 && month <= 5) {
      term = 'Spring';
    } else if (month >= 6 && month <= 8) {
      term = 'Summer';
    } else {
      term = 'Fall';
    }
    
    return '$term $year';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _validateAndSubmit() {
    final name = _controller.text.trim();
    
    if (name.isEmpty) {
      setState(() {
        _error = 'Please enter a name for your timetable';
      });
      AppHaptics.mediumImpact();
      return;
    }
    
    if (name.length > 50) {
      setState(() {
        _error = 'Name must be 50 characters or less';
      });
      AppHaptics.mediumImpact();
      return;
    }
    
    AppHaptics.selection();
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Name Your Timetable'),
      content: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Give your timetable a friendly name to easily identify it later.',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CupertinoTextField(
              controller: _controller,
              placeholder: 'e.g., Fall 2024, Semester 1',
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkDivider
                    : AppTheme.lightDivider,
                borderRadius: BorderRadius.circular(12),
                border: _error != null
                    ? Border.all(color: Colors.red, width: 1.5)
                    : null,
              ),
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
              ),
              placeholderStyle: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextTertiary
                    : AppTheme.lightTextTertiary,
              ),
              autofocus: true,
              onSubmitted: (_) => _validateAndSubmit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.red,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () {
            AppHaptics.lightImpact();
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _validateAndSubmit,
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
