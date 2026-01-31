import 'package:flutter/material.dart';
import '../presentation/screens/background_remover_home_screen.dart';
import '../presentation/screens/background_processing_screen.dart';
import '../presentation/screens/background_preview_screen.dart';

/// Route names for Background Remover feature.
abstract final class BackgroundRemoverRoutes {
  static const String home = '/background_remover/home';
  static const String processing = '/background_remover/processing';
  static const String preview = '/background_remover/preview';
}

/// Builds routes for the Background Remover feature.
class BackgroundRemoverRouteBuilder {
  BackgroundRemoverRouteBuilder._();

  static Widget home() => const BackgroundRemoverHomeScreen();
  static Widget processing({String? imagePath}) =>
      BackgroundProcessingScreen(initialImagePath: imagePath);
  static Widget preview({String? resultPath}) =>
      BackgroundPreviewScreen(initialResultPath: resultPath);

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case BackgroundRemoverRoutes.home:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => home(),
        );
      case BackgroundRemoverRoutes.processing:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => processing(
            imagePath: args?['imagePath'] as String?,
          ),
        );
      case BackgroundRemoverRoutes.preview:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => preview(
            resultPath: args?['resultPath'] as String?,
          ),
        );
      default:
        return null;
    }
  }
}
