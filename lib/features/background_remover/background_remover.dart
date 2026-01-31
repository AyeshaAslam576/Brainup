/// Background Remover feature module.
///
/// Flow: Home → Pick Image → Processing → Preview → Export
/// MVVM pattern, AppTheme (gradients, glassmorphism), Provider state.
library;

export 'background_remover_constants.dart';
export 'background_remover_strings.dart';
export 'viewmodel/background_remover_viewmodel.dart';
export 'presentation/screens/background_remover_home_screen.dart';
export 'presentation/screens/background_processing_screen.dart';
export 'presentation/screens/background_preview_screen.dart';
export 'routes/background_remover_routes.dart';
