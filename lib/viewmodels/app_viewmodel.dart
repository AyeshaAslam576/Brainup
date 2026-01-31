import 'package:flutter/material.dart';
import '../services/local_storage_service.dart';
import '../models/user_model.dart';

class AppViewModel extends ChangeNotifier {
  final LocalStorageService _storageService;
  bool _isOnboardingCompleted = false;
  bool _isInitialized = false;
  UserModel? _currentUser;

  AppViewModel(this._storageService);

  bool get isOnboardingCompleted => _isOnboardingCompleted;
  bool get isInitialized => _isInitialized;
  UserModel? get currentUser => _currentUser;

  Future<void> initialize() async {
    _isOnboardingCompleted = await _storageService.isOnboardingCompleted();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _isOnboardingCompleted = true;
    await _storageService.setOnboardingCompleted(true);
    // Use a small delay to ensure smooth navigation
    await Future.delayed(const Duration(milliseconds: 100));
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    // Mock login - in real app, this would call an API
    _currentUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      name: email.split('@')[0],
      isGuest: false,
    );
    await _storageService.saveUserData(_currentUser!.toJson().toString());
    notifyListeners();
  }

  Future<void> loginAsGuest() async {
    _currentUser = UserModel.guest();
    await _storageService.saveUserData(_currentUser!.toJson().toString());
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}

