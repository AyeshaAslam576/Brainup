import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../core/theme/app_theme.dart';

class ThemeViewModel extends ChangeNotifier {
  final LocalStorageService _storageService;
  bool _isDarkMode = false;
  bool _isInitialized = false;

  ThemeViewModel(this._storageService);

  bool get isDarkMode => _isDarkMode;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    _isDarkMode = await _storageService.isDarkMode();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await _storageService.setDarkMode(_isDarkMode);
    notifyListeners();
  }

  ThemeData get themeData {
    return _isDarkMode ? AppTheme.getDarkTheme() : AppTheme.getLightTheme();
  }
}

