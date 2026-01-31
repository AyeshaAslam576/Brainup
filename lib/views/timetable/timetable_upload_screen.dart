import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../models/timetable_file_model.dart';
import '../../viewmodels/timetable_upload_viewmodel.dart';
import 'timetable_file_preview_screen.dart';

class TimetableUploadScreen extends StatefulWidget {
  const TimetableUploadScreen({super.key});

  @override
  State<TimetableUploadScreen> createState() => _TimetableUploadScreenState();
}

class _TimetableUploadScreenState extends State<TimetableUploadScreen> {
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Load files when screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableUploadViewModel>().loadFiles();
    });
  }

  Future<void> _pickFromCamera() async {
    AppHaptics.lightImpact();
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        await _saveFile(File(image.path), image.name);
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to capture image: $e');
      }
    }
  }

  Future<void> _pickFromGallery() async {
    AppHaptics.lightImpact();
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        await _saveFile(File(image.path), image.name);
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to pick image: $e');
      }
    }
  }

  Future<void> _pickPdf() async {
    AppHaptics.lightImpact();
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null && mounted) {
        await _saveFile(
          File(result.files.single.path!),
          result.files.single.name,
        );
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to pick PDF: $e');
      }
    }
  }

  Future<void> _saveFile(File sourceFile, String originalFileName) async {
    final viewModel = context.read<TimetableUploadViewModel>();
    AppHaptics.mediumImpact();

    final fileModel = await viewModel.saveFile(
      sourceFile: sourceFile,
      originalFileName: originalFileName,
    );

    if (fileModel != null && mounted) {
      AppHaptics.selection();
      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('File uploaded successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else if (mounted) {
      _showError(viewModel.error ?? 'Failed to save file');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _showUploadOptions() async {
    AppHaptics.lightImpact();
    await showCupertinoModalPopup(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryTextColor = isDark
            ? AppTheme.darkTextPrimary
            : AppTheme.lightTextPrimary;
        final secondaryTextColor = isDark
            ? AppTheme.darkTextSecondary
            : AppTheme.lightTextSecondary;

        return CupertinoActionSheet(
          title: Text(
            'Upload Timetable',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: primaryTextColor,
              letterSpacing: -0.4,
            ),
          ),
          message: Text(
            'Choose how you want to upload your timetable',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: secondaryTextColor,
              letterSpacing: -0.2,
            ),
          ),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _pickFromCamera();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.camera_fill,
                      size: 20,
                      color: AppTheme.gradientBlue[0],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Capture from Camera',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryTextColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _pickFromGallery();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientPink[0].withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.photo_fill_on_rectangle_fill,
                      size: 20,
                      color: AppTheme.gradientPink[0],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Pick from Gallery',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryTextColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(context);
                _pickPdf();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientPurple[0].withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      CupertinoIcons.doc_text_fill,
                      size: 20,
                      color: AppTheme.gradientPurple[0],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Pick PDF File',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primaryTextColor,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        );
      },
    );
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
              // Header
              Padding(
                padding: const EdgeInsets.all(10),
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
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upload Timetable',
                            style: TextStyle(
                              fontSize: 17, // Slightly smaller for a softer look
                              fontWeight: FontWeight.bold,
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.darkTextPrimary
                                      : AppTheme.lightTextPrimary,
                              letterSpacing: -0.6,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                    // Upload Button
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _showUploadOptions,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: AppTheme.gradientBlue,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.gradientBlue[0].withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.add,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Upload',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Files List
              Expanded(
                child: Consumer<TimetableUploadViewModel>(
                  builder: (context, viewModel, _) {
                    if (viewModel.isLoading) {
                      return const Center(child: CupertinoActivityIndicator());
                    }

                    if (viewModel.uploadedFiles.isEmpty) {
                      return _buildEmptyState();
                    }

                    return RefreshIndicator(
                      onRefresh: () => viewModel.loadFiles(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: viewModel.uploadedFiles.length,
                        itemBuilder: (context, index) {
                          final file = viewModel.uploadedFiles[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildFileCard(file, viewModel),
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

  Widget _buildFileCard(
    TimetableFileModel file,
    TimetableUploadViewModel viewModel,
  ) {
    final isImage = file.fileType == 'image';

    return GlassmorphismCard(
      padding: const EdgeInsets.all(20),
      onTap: () {
        AppHaptics.lightImpact();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => TimetableFilePreviewScreen(fileModel: file),
          ),
        );
      },
      child: Row(
        children: [
          // File Icon/Thumbnail
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: isImage
                  ? LinearGradient(colors: AppTheme.gradientPink)
                  : LinearGradient(colors: AppTheme.gradientPurple),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isImage ? CupertinoIcons.photo : CupertinoIcons.doc_text,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          // File Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.fileName,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isImage
                                    ? AppTheme.gradientPink[0]
                                    : AppTheme.gradientPurple[0])
                                .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isImage ? 'Image' : 'PDF',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isImage
                              ? AppTheme.gradientPink[0]
                              : AppTheme.gradientPurple[0],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      file.formattedFileSize,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // More options (rename / delete) - popup menu at button position
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkDivider
                    : AppTheme.lightDivider,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.ellipsis_vertical,
                size: 18,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkSurface
                : Colors.white,
            elevation: 8,
            shadowColor: Colors.black.withValues(alpha: 0.15),
            offset: const Offset(0, 8),
            onOpened: () {
              AppHaptics.lightImpact();
            },
            onSelected: (action) async {
              if (!mounted) return;
              final messenger = ScaffoldMessenger.maybeOf(context);
              final dialogContext = Navigator.of(context).context;

              // Handle rename
              if (action == 'rename') {
                AppHaptics.lightImpact();
                final controller = TextEditingController(text: file.fileName);
                final newName = await showCupertinoDialog<String?>(
                  context: dialogContext,
                  builder: (context) {
                    String? errorText;
                    return StatefulBuilder(
                      builder: (context, setState) {
                        return CupertinoAlertDialog(
                          title: const Text('Rename file'),
                          content: Column(
                            children: [
                              const SizedBox(height: 12),
                              CupertinoTextField(
                                controller: controller,
                                placeholder: 'Enter file name',
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.darkDivider
                                      : AppTheme.lightDivider,
                                  borderRadius: BorderRadius.circular(10),
                                  border: errorText != null
                                      ? Border.all(
                                          color: Colors.red,
                                          width: 1.2,
                                        )
                                      : null,
                                ),
                              ),
                              if (errorText != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  errorText!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          actions: [
                            CupertinoDialogAction(
                              onPressed: () => Navigator.of(context).pop(null),
                              child: const Text('Cancel'),
                            ),
                            CupertinoDialogAction(
                              isDefaultAction: true,
                              onPressed: () {
                                final value = controller.text.trim();
                                if (value.isEmpty) {
                                  setState(() {
                                    errorText = 'Please enter a file name';
                                  });
                                  AppHaptics.mediumImpact();
                                  return;
                                }
                                Navigator.of(context).pop(value);
                              },
                              child: const Text('Save'),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );

                if (newName != null && newName.trim().isNotEmpty && mounted) {
                  final success =
                      await viewModel.renameFile(file, newName.trim());
                  if (success && mounted) {
                    AppHaptics.selection();
                    messenger?.showSnackBar(
                      SnackBar(
                        content: const Text('File renamed'),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  } else if (mounted && viewModel.error != null) {
                    messenger?.showSnackBar(
                      SnackBar(
                        content: Text(viewModel.error!),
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

              // Handle delete
              if (action == 'delete') {
                AppHaptics.mediumImpact();
                final confirmed = await showCupertinoDialog<bool>(
                  // ignore: use_build_context_synchronously - dialogContext captured at start of callback
                  context: dialogContext,
                  builder: (context) => CupertinoAlertDialog(
                    title: const Text('Delete File?'),
                    content: Text(
                      'Are you sure you want to delete "${file.fileName}"?',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        isDefaultAction: true,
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

                if (confirmed == true && mounted) {
                  final success = await viewModel.deleteFile(file);
                  if (success) {
                    AppHaptics.selection();
                  } else if (viewModel.error != null && mounted) {
                    messenger?.showSnackBar(
                      SnackBar(
                        content: Text(viewModel.error!),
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
            },
            itemBuilder: (context) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final primaryTextColor = isDark
                  ? AppTheme.darkTextPrimary
                  : AppTheme.lightTextPrimary;
              
              return [
                PopupMenuItem<String>(
                  value: 'rename',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.gradientBlue[0].withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          CupertinoIcons.pencil,
                          size: 16,
                          color: AppTheme.gradientBlue[0],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Rename',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: primaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          CupertinoIcons.trash_fill,
                          size: 16,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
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
                gradient: LinearGradient(colors: AppTheme.gradientBlue),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.cloud_upload,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No files uploaded',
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
              'Tap "Upload" to add your timetable\nas an image or PDF',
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
    );
  }
}
