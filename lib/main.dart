import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/isar/database_service.dart';
import 'data/repositories/task_repository.dart';
import 'data/repositories/subject_repository.dart';
import 'data/repositories/lecture_repository.dart';
import 'data/repositories/timetable_instance_repository.dart';
import 'services/local_storage_service.dart';
import 'services/preferences_helper.dart';
import 'services/file_storage_service.dart';
import 'services/timetable_parser_service.dart';
import 'services/notification_service.dart';
import 'services/image_to_pdf_service.dart';
import 'services/image_thumbnail_cache.dart';
import 'services/background_remover_service.dart';
import 'services/background_remover_export_service.dart';
import 'viewmodels/app_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'viewmodels/task_viewmodel.dart';
import 'viewmodels/timetable_viewmodel.dart';
import 'viewmodels/timetable_parser_viewmodel.dart';
import 'viewmodels/timetable_upload_viewmodel.dart';
import 'viewmodels/timetable_instance_viewmodel.dart';
import 'viewmodels/conflict_resolution_viewmodel.dart';
import 'features/files/pdf/pdf.dart';
import 'features/background_remover/background_remover.dart';
import 'features/background_remover/data/recent_background_image_repository.dart';
import 'views/splash/splash_screen.dart';
import 'views/onboarding/onboarding_screen.dart';
import 'views/auth/login_screen.dart';
import 'views/home/home_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize ISAR database
  try {
    await DatabaseService.instance.initialize();
  } catch (e) {
    debugPrint('Failed to initialize database: $e');
    // Continue app execution even if database initialization fails
    // The app can handle this gracefully
  }
  
  // Initialize notification service
  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('Failed to initialize notifications: $e');
    // Continue app execution even if notifications fail
  }
  
  runApp(const EduMateApp());
}

class EduMateApp extends StatelessWidget {
  const EduMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storageService = LocalStorageService();

    return MultiProvider(
      providers: [
        // Provide DatabaseService as a singleton
        Provider<DatabaseService>.value(
          value: DatabaseService.instance,
        ),
        // Provide LocalStorageService
        Provider<LocalStorageService>.value(
          value: storageService,
        ),
        // Provide Repositories
        Provider<TaskRepository>(
          create: (_) => TaskRepository(DatabaseService.instance),
        ),
        Provider<SubjectRepository>(
          create: (_) => SubjectRepository(DatabaseService.instance),
        ),
        Provider<LectureRepository>(
          create: (_) => LectureRepository(DatabaseService.instance),
        ),
        Provider<TimetableInstanceRepository>(
          create: (_) => TimetableInstanceRepository(DatabaseService.instance),
        ),
        // Provide Services
        Provider<PreferencesHelper>(
          create: (_) => PreferencesHelper(),
        ),
        Provider<FileStorageService>(
          create: (_) => FileStorageService(),
        ),
        Provider<TimetableParserService>(
          create: (_) => TimetableParserService(),
        ),
        Provider<RecentPdfRepository>(
          create: (_) => RecentPdfRepository(),
        ),
        Provider<ImageToPdfService>(
          create: (_) => ImageToPdfService(),
        ),
        Provider<ImageThumbnailCache>(
          create: (_) => ImageThumbnailCache(),
        ),
        Provider<RecentBackgroundImageRepository>(
          create: (_) => RecentBackgroundImageRepository(),
        ),
        Provider<BackgroundRemoverService>(
          create: (_) => BackgroundRemoverService(),
        ),
        Provider<BackgroundRemoverExportService>(
          create: (_) => BackgroundRemoverExportService(),
        ),
        // ViewModels - TimetableViewModel must come before TimetableParserViewModel
        ChangeNotifierProvider(
          create: (_) => ThemeViewModel(storageService)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => AppViewModel(storageService)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (context) => TaskViewModel(
            context.read<TaskRepository>(),
            context.read<SubjectRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => TimetableViewModel(
            context.read<LectureRepository>(),
            context.read<SubjectRepository>(),
            context.read<PreferencesHelper>(),
            context.read<TimetableInstanceRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => TimetableUploadViewModel(
            context.read<FileStorageService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => TimetableParserViewModel(
            context.read<TimetableParserService>(),
            context.read<TimetableViewModel>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => TimetableInstanceViewModel(
            context.read<TimetableInstanceRepository>(),
          )..loadTimetables(),
        ),
        ChangeNotifierProvider(
          create: (context) => ConflictResolutionViewModel(
            context.read<LectureRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => PdfReaderViewModel(
            context.read<RecentPdfRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => BackgroundRemoverViewModel(
            context.read<RecentBackgroundImageRepository>(),
            context.read<BackgroundRemoverService>(),
            context.read<BackgroundRemoverExportService>(),
          )..loadRecents(),
        ),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, themeViewModel, _) {
          return AnimatedTheme(
            data: themeViewModel.themeData,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            child: MaterialApp(
              title: 'EduMate',
              debugShowCheckedModeBanner: false,
              theme: themeViewModel.themeData,
              home: const AppNavigator(),
            ),
          );
        },
      ),
    );
  }
}

class AppNavigator extends StatefulWidget {
  const AppNavigator({super.key});

  @override
  State<AppNavigator> createState() => _AppNavigatorState();
}

class _AppNavigatorState extends State<AppNavigator> {
  bool _splashComplete = false;

  @override
  void initState() {
    super.initState();
    // Ensure splash screen shows for at least 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _splashComplete = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppViewModel, ThemeViewModel>(
      builder: (context, appViewModel, themeViewModel, _) {
        // Show splash screen until both initialized AND 2 seconds have passed
        if (!_splashComplete ||
            !appViewModel.isInitialized ||
            !themeViewModel.isInitialized) {
          return const SplashScreen();
        }

        // Check onboarding first
        if (!appViewModel.isOnboardingCompleted) {
          return const OnboardingScreen();
        }

        // Check if user is logged in
        if (appViewModel.currentUser != null) {
          return const HomeDashboard();
        }

        // Show login
        return const LoginScreen();
      },
    );
  }
}
